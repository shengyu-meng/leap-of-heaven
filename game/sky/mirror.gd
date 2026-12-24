extends SubViewport
# A second camera below the water. Reflect both the eye and its basis,
# then reverse its up vector to keep a right-handed camera. The film
# pass samples it with inverted v, including when the player is banking.
const Course=preload("res://story/course.gd")
var splashes:=preload("res://sky/splashes.gd").new()
var reflection:=Camera3D.new()
var main:Camera3D
var sky:ShaderMaterial
var street:ShaderMaterial
var flood:=0.
var active:=false

func setup(viewer:Camera3D,film:ShaderMaterial,blocks:ShaderMaterial):
    get_parent().add_child(splashes)
    main=viewer
    sky=film
    street=blocks
    size=Vector2i(768,432)
    render_target_update_mode=SubViewport.UPDATE_DISABLED
    transparent_bg=false
    use_hdr_2d=true
    world_3d=main.get_world_3d()
    add_child(reflection)
    reflection.near=.2
    reflection.far=main.far
    reflection.environment=main.environment
    # Layer 1 is shared, 2 is eye only, 3 is for reflected tree proxies.
    main.set_cull_mask_value(3,false)
    reflection.cull_mask=1|4
    reflection.make_current()
    sky.set_shader_parameter("reverse_lens",get_texture())

func prime():
    # Submit one real reflection with the opening view. First use of
    # the unmultisampled render target can synchronously compile its
    # pipelines. Let that happen at startup, before the first dive.
    if RenderingServer.get_rendering_device()==null or active or not main.current:return
    reflection.global_transform=main.global_transform
    reflection.fov=main.fov
    render_target_update_mode=SubViewport.UPDATE_ONCE

func update(j:Course):
    sky.set_shader_parameter("coast",float(j.chapter))
    flood=j.flood
    var showing:=flood>.0001 and is_inside_tree() and main.current
    if active!=showing:
        active=showing
        render_target_update_mode=SubViewport.UPDATE_ALWAYS if showing else SubViewport.UPDATE_DISABLED
    sky.set_shader_parameter("flood",flood)
    sky.set_shader_parameter("answer",j.response)
    sky.set_shader_parameter("skimmer",Vector4(j.world_x,-j.distance-Course.BOW,j.bank,float(j.wash.live)))
    if j.wash.live:sky.set_shader_parameter("pressure_track",j.wash.knots)
    splashes.visible=false
    if not showing:
        street.set_shader_parameter("soundings",-200.)
        return
    var plane:=j.surface_y
    splashes.update(j,plane)
    var tr:=main.global_transform
    tr.origin.y=2.*plane-tr.origin.y
    var flip:=Vector3(1.,-1.,1.)
    tr.basis=Basis(tr.basis.x*flip,-tr.basis.y*flip,tr.basis.z*flip)
    reflection.global_transform=tr
    reflection.fov=main.fov
    sky.set_shader_parameter("soundings",plane)
    street.set_shader_parameter("soundings",plane)
