extends CompositorEffect
# Full-size colour, depth, MSAA and post processing stay on the main
# viewport. Only the volumetric integrals are shared by adjacent rays.
# Real depth comes from this very frame, after opaque geometry. A camera
# turn, a chapter cut and a change in render size need no history reset.
const Atlas=preload("res://sky/collection.gd")
const VECTORS:=53
const BYTES:=VECTORS*16
var rd:RenderingDevice
var shader:RID
var pipeline:RID
var storage:RID
var repeat:RID
var clamp_edge:RID
var nearest:RID
var inputs:Array[RID]=[]
var maps:Array[RID]=[]
var active_size:=Vector2i.ZERO
var uniforms:=PackedByteArray()
var spacing:=.5
var failed:=false
var first_dispatch:=true
var film:ShaderMaterial
var gleam:ShaderMaterial
var textures:Array[Texture2DRD]=[]
var drawing:MeshInstance3D
var full:Array[MeshInstance3D]=[]

func precision(per_pixel:bool):
    if drawing:RenderingServer.call_on_render_thread(set_spacing.bind(1. if per_pixel else .5))

func set_spacing(value:float):
    spacing=value

func install(lens:Camera3D,town,vapour):
    if RenderingServer.get_rendering_device()==null:return
    effect_callback_type=EFFECT_CALLBACK_TYPE_PRE_TRANSPARENT
    access_resolved_depth=true
    film=town.scene_film
    gleam=Atlas.pigment(preload("res://sky/gleam.gdshader"))
    var plane:=QuadMesh.new()
    plane.size=Vector2(2.,2.)
    drawing=Atlas.instance(lens,plane,gleam,Transform3D.IDENTITY,"Scattered light")
    drawing.extra_cull_margin=1800.
    drawing.layers=2
    gleam.render_priority=2
    drawing.visible=false
    full.append(vapour.volume)
    for i in range(6,11):full.append(vapour.get_child(i))
    var compositor:=Compositor.new()
    compositor.compositor_effects=[self]
    lens.compositor=compositor
    var noise:ImageTexture3D=film.get_shader_parameter("baseField")
    inputs=[noise.get_rid(),vapour.field.get_rid(),vapour.shape.get_rid()]
    var source:=FileAccess.get_file_as_string("res://generated/chambers.txt")
    RenderingServer.call_on_render_thread(make_pipeline.bind(source))

func make_sampler(filter:int,wrap:int)->RID:
    var state:=RDSamplerState.new()
    state.mag_filter=filter
    state.min_filter=filter
    state.repeat_u=wrap
    state.repeat_v=wrap
    state.repeat_w=wrap
    return rd.sampler_create(state)

func make_pipeline(code:String):
    rd=RenderingServer.get_rendering_device()
    var glsl:=RDShaderSource.new()
    glsl.source_compute=code
    var binary:=rd.shader_compile_spirv_from_source(glsl)
    if not binary.compile_error_compute.is_empty():
        push_warning("Cloud integrator unavailable. Using direct rays. ",binary.compile_error_compute)
        failed=true
        return
    shader=rd.shader_create_from_spirv(binary,"Light in flight")
    if not shader.is_valid():
        failed=true
        return
    pipeline=rd.compute_pipeline_create(shader)
    if not rd.compute_pipeline_is_valid(pipeline):
        failed=true
        return
    storage=rd.storage_buffer_create(BYTES)
    repeat=make_sampler(RenderingDevice.SAMPLER_FILTER_LINEAR,RenderingDevice.SAMPLER_REPEAT_MODE_REPEAT)
    clamp_edge=make_sampler(RenderingDevice.SAMPLER_FILTER_LINEAR,RenderingDevice.SAMPLER_REPEAT_MODE_CLAMP_TO_EDGE)
    nearest=make_sampler(RenderingDevice.SAMPLER_FILTER_NEAREST,RenderingDevice.SAMPLER_REPEAT_MODE_CLAMP_TO_EDGE)

static func four(v:Vector3,w:=0.)->Vector4:
    return Vector4(v.x,v.y,v.z,w)

static func put(a:PackedVector4Array,i:int,tr:Transform3D):
    a[i]=four(tr.basis.x)
    a[i+1]=four(tr.basis.y)
    a[i+2]=four(tr.basis.z)
    a[i+3]=four(tr.origin,1.)

# Snapshot matrices in the same command queue as the transforms of
# opaque geometry. Never fetch scene nodes from the render callback.
func weather(lens:Camera3D,town,vapour,j,skip_decks:=false):
    if not drawing or failed:return
    var p:=PackedVector4Array()
    p.resize(VECTORS)
    var tangent:=tan(deg_to_rad(lens.fov*.5))
    put(p,0,lens.transform)
    # The photo unit can turn the film back by 90 degrees. Project the
    # rays through the same gate as the geometry, even on a tall canvas.
    var aspect:=lens.get_viewport().get_visible_rect().size.aspect()
    p[4]=Vector4(lens.near,lens.far,tangent*aspect,tangent)
    p[5]=Vector4(j.t,j.night,0. if skip_decks else film.get_shader_parameter("fogScale"),j.waterline)
    p[6]=four(film.get_shader_parameter("solar"),town.lake.flood)
    p[7]=Vector4(j.surface_y,0.,float(vapour.visible),0.)
    if vapour.visible:
        var sky:ShaderMaterial=vapour.sky
        p[7].y=sky.get_shader_parameter("starlight")
        p[7].w=sky.get_shader_parameter("shed")
        p[8]=sky.get_shader_parameter("stream")
        var joints:PackedVector4Array=sky.get_shader_parameter("joints")
        for i in 6:p[9+i]=joints[i]
        put(p,15,vapour.crest.transform.affine_inverse())
        var touch:Vector2=sky.get_shader_parameter("greeting")
        if touch.y>0.:p[19]=four(sky.get_shader_parameter("fingertip"))
        p[20]=Vector4(touch.x,touch.y,0.,0.)
        p[21]=Vector4(j.world_x,j.altitude,-j.distance,0.)
        var flow:Vector2=sky.get_shader_parameter("voyage")
        p[22]=Vector4(flow.x,flow.y,j.wake,j.pulse)
        for i in 6:
            var box:=full[i]
            if not box.visible:continue
            put(p,23+i*4,box.transform.affine_inverse())
            p[47+i]=box.material_override.get_shader_parameter("air")
    RenderingServer.call_on_render_thread(send.bind(p.to_byte_array()))

func send(payload:PackedByteArray):
    uniforms=payload

# Resuming at the window can leave the sky camera idle until the very
# first frame of the homecoming. Reserve its targets while it is idle.
# The first dispatch fills all three images before the sky samples them.
func prepare_return(size:Vector2i):
    if drawing:RenderingServer.call_on_render_thread(reserve.bind(size))

func reserve(size:Vector2i):
    if failed or not pipeline.is_valid() or size.x<2 or size.y<2:return
    var tiles:=Vector2i((Vector2(size)*spacing).ceil())
    if tiles!=active_size:allocate(tiles)

func allocate(size:Vector2i):
    var fmt:=RDTextureFormat.new()
    fmt.width=size.x
    fmt.height=size.y
    fmt.usage_bits=RenderingDevice.TEXTURE_USAGE_STORAGE_BIT|RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT
    var previous:=maps
    maps=[]
    for i in 3:
        fmt.format=RenderingDevice.DATA_FORMAT_R16_SFLOAT if i==2 else RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT
        maps.append(rd.texture_create(fmt,RDTextureView.new()))
    active_size=size
    bind_fields.call_deferred(maps,previous)

func bind_fields(fresh:Array[RID],previous:Array[RID]):
    if drawing and not failed:
        if textures.is_empty():
            for i in 3:textures.append(Texture2DRD.new())
        for i in 3:textures[i].texture_rd_rid=fresh[i]
        film.set_shader_parameter("pencil",textures[0])
        gleam.set_shader_parameter("pencil",textures[1])
        for mat in [film,gleam]:mat.set_shader_parameter("ranges",textures[2])
        film.set_shader_parameter("integrated",true)
        print("Current-frame cloud integration ",active_size)
    if not previous.is_empty():RenderingServer.call_on_render_thread(release.bind(previous))

# The sky can use its targets right away. Only change the geometry after
# the first draw so that transparent particles keep their original order.
func show_sky():
    if not drawing or failed:return
    drawing.visible=true
    # Keep the boxes as moving parents of peeling particles.
    for proxy in full:proxy.layers=0

static func binding(index:int,kind:int,item:RID,extra:=RID())->RDUniform:
    var u:=RDUniform.new()
    u.binding=index
    u.uniform_type=kind
    u.add_id(item)
    if extra.is_valid():u.add_id(extra)
    return u

func _render_callback(_stage:int,data:RenderData):
    if failed or uniforms.size()!=BYTES or not pipeline.is_valid():return
    var buffers:=data.get_render_scene_buffers() as RenderSceneBuffersRD
    if not buffers:return
    var size:=buffers.get_internal_size()
    if size.x<2 or size.y<2:return
    var sources:Array[RID]=[]
    for src in inputs:
        var texture:=RenderingServer.texture_get_rd_texture(src)
        if not texture.is_valid():return
        sources.append(texture)
    var depth:=buffers.get_depth_layer(0)
    if not depth.is_valid():return
    reserve(size)
    var tiles:=active_size
    var descriptor:Array[RDUniform]=[
        binding(0,RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER,storage),
        binding(1,RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE,nearest,depth),
        binding(2,RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE,repeat,sources[0]),
        binding(3,RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE,repeat,sources[1]),
        binding(4,RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE,clamp_edge,sources[2])]
    for i in 3:descriptor.append(binding(5+i,RenderingDevice.UNIFORM_TYPE_IMAGE,maps[i]))
    var entries:=UniformSetCacheRD.get_cache(shader,0,descriptor)
    rd.buffer_update(storage,0,BYTES,uniforms)
    var list:=rd.compute_list_begin()
    rd.compute_list_bind_compute_pipeline(list,pipeline)
    rd.compute_list_bind_uniform_set(list,entries,0)
    rd.compute_list_dispatch(list,ceili(tiles.x/8.),ceili(tiles.y/8.),1)
    rd.compute_list_end()
    if first_dispatch:
        first_dispatch=false
        show_sky.call_deferred()

func close(lens:Camera3D):
    if not drawing:return
    lens.compositor=null
    drawing.visible=false
    drawing=null
    film.set_shader_parameter("integrated",false)
    for mat in [film,gleam]:
        mat.set_shader_parameter("pencil",null)
        mat.set_shader_parameter("ranges",null)
    for image in textures:image.texture_rd_rid=RID()
    textures.clear()
    RenderingServer.call_on_render_thread(dispose)

func release(resources:Array):
    for id in resources:
        if id.is_valid():rd.free_rid(id)

func dispose():
    release(maps)
    maps.clear()
    release([storage,repeat,nearest,clamp_edge,shader])
    pipeline=RID()
