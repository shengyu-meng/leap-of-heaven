extends RefCounted
# The world is serialized once as indexed surfaces. Keep GPU attributes
# typed, including the signed bone transforms and relative facial shapes.
const ROOT := "res://generated/"
var source:Dictionary
var data:PackedByteArray
var textures:Dictionary={}
var shaders:Dictionary={}
var triangles:=0

func _init():
    source=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"scene.json"))
    data=unpack("scene")

func unpack(key:String)->PackedByteArray:
    var filename:=key+".bin"
    var blob:=FileAccess.get_file_as_bytes(ROOT+filename+".gz")
    var raw:=blob.decompress(int(source.files[filename]),FileAccess.COMPRESSION_GZIP)
    assert(raw.size()==int(source.files[filename]))
    return raw

func raw_at(spec:Array)->PackedByteArray:
    return data.slice(int(spec[0]),int(spec[0]+spec[1]))

func vectors(spec:Array,kind:=TYPE_PACKED_VECTOR3_ARRAY)->Variant:
    var block:=PackedByteArray()
    block.resize(8)
    block.encode_u32(0,kind)
    var stride:=12 if kind==TYPE_PACKED_VECTOR3_ARRAY else (8 if kind==TYPE_PACKED_VECTOR2_ARRAY else 16)
    block.encode_u32(4,int(spec[1])/stride)
    block.append_array(raw_at(spec))
    return bytes_to_var(block)

static func v(a:Array,k:=0)->Vector3:
    return Vector3(a[k],a[k+1],a[k+2])

static func matrix(a:Array)->Transform3D:
    return Transform3D(Basis(v(a),v(a,4),v(a,8)),v(a,12))

static func projection(a:Array)->Projection:
    var p:=Projection()
    for i in 4:p[i]=Vector4(a[4*i],a[4*i+1],a[4*i+2],a[4*i+3])
    return p

func texture(file:String,flip:=true)->ImageTexture:
    if file in textures:return textures[file]
    var buf:=FileAccess.get_file_as_bytes(ROOT+file+".bytes")
    var im:=Image.new()
    var err:=im.load_png_from_buffer(buf) if file.ends_with(".png") else im.load_webp_from_buffer(buf)
    if err!=OK:push_error("Bad plate "+file)
    if flip:im.flip_y()
    im.generate_mipmaps()
    textures[file]=ImageTexture.create_from_image(im)
    return textures[file]

func material(key:String)->ShaderMaterial:
    if not key in shaders:
        var shader:=Shader.new()
        shader.code=FileAccess.get_file_as_string(ROOT+key+".txt")
        shaders[key]=shader
    var mat:=ShaderMaterial.new()
    mat.shader=shaders[key]
    return mat

static func pigment(src:Shader)->ShaderMaterial:
    var m:=ShaderMaterial.new()
    m.shader=src
    return m

static func instance(parent:Node,geo:Mesh,paint:Material,local:Transform3D,title:String)->MeshInstance3D:
    var obj:=MeshInstance3D.new()
    obj.mesh=geo
    obj.material_override=paint
    obj.transform=local
    obj.name=title
    obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    parent.add_child(obj)
    return obj

func mesh(piece:Dictionary)->ArrayMesh:
    var surface:=ArrayMesh.new()
    var a:Dictionary=piece.attributes
    var attrs:=[]
    attrs.resize(Mesh.ARRAY_MAX)
    attrs[Mesh.ARRAY_VERTEX]=vectors(a.position)
    attrs[Mesh.ARRAY_INDEX]=raw_at(piece.index).to_int32_array()
    var flags:=0
    if a.has("uv"):attrs[Mesh.ARRAY_TEX_UV]=vectors(a.uv,TYPE_PACKED_VECTOR2_ARRAY)
    if a.has("normal"):attrs[Mesh.ARRAY_NORMAL]=vectors(a.normal)
    if a.has("paint"):attrs[Mesh.ARRAY_COLOR]=vectors(a.paint,TYPE_PACKED_COLOR_ARRAY)
    if a.has("shade"):
        attrs[Mesh.ARRAY_CUSTOM0]=raw_at(a.shade).to_float32_array()
        flags|=Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
    if a.has("flow"):
        attrs[Mesh.ARRAY_CUSTOM1]=raw_at(a.flow).to_float32_array()
        flags|=Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT
    var morphs:=[]
    if piece.type=="skin":
        attrs[Mesh.ARRAY_BONES]=raw_at(a.indices).to_int32_array()
        attrs[Mesh.ARRAY_WEIGHTS]=raw_at(a.weights).to_float32_array()
        # Relative offsets live in each quantised bind frame. Godot applies
        # them before the Skeleton3D pass.
        surface.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_RELATIVE
        for target in piece.morphs:
            surface.add_blend_shape("Expression%d"%morphs.size())
            var shape:=[]
            shape.resize(Mesh.ARRAY_MAX)
            shape[Mesh.ARRAY_VERTEX]=vectors(target)
            var baseline:=PackedVector3Array()
            baseline.resize(piece.vertices)
            shape[Mesh.ARRAY_NORMAL]=baseline
            morphs.append(shape)
    surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,attrs,morphs,{},flags)
    triangles+=int(piece.indices/3)
    return surface

func release():
    data.clear()
    textures.clear()
    shaders.clear()
