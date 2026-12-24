extends MeshInstance3D
const Atlas=preload("res://sky/collection.gd")
var ink:=Atlas.pigment(preload("res://sky/threshold.gdshader"))

func setup(volume:Texture3D):
    var shape:=QuadMesh.new()
    shape.size=Vector2.ONE*2.
    mesh=shape
    cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    extra_cull_margin=1666.
    ignore_occlusion_culling=true
    layers=2
    ink.set_shader_parameter("eddies",volume)
    ink.render_priority=124
    material_override=ink
    visible=false

func drift(moment:float,sill:=false):
    visible=moment> -3.97 and moment<(1.18 if sill else 2.62)
    if visible:ink.set_shader_parameter("sill",sill)
    if visible:ink.set_shader_parameter("moment",moment)
