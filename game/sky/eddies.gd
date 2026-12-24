extends Node3D
const Course=preload("res://story/course.gd")
var wind:=ShaderMaterial.new()
var fields:Array[MultiMeshInstance3D]=[]
var selected:=-1

# All seeds are in metres. A wing can pass in front of or behind an ember,
# and the same eddy is visible when turning round to look back at the town.
func setup(route:Dictionary):
    wind.shader=preload("res://sky/eddies.gdshader")
    wind.render_priority=22
    var rng:=RandomNumberGenerator.new()
    rng.seed=740829
    for chapter in range(Course.SEA,Course.HOME):
        var j:=Course.new(route)
        j.chapter=chapter
        var batch:=MultiMesh.new()
        batch.transform_format=MultiMesh.TRANSFORM_3D
        batch.use_custom_data=true
        batch.instance_count=[0,1420,2330,3720,7640][chapter]
        batch.mesh=QuadMesh.new()
        for i in batch.instance_count:
            var age:=rng.randf_range(3.,84.)
            var p:=j.wind_point(age)
            var side:=-1. if i%2 else 1.
            var radius:=rng.randf_range(.051,.233)
            var phase:=rng.randf()
            if chapter==Course.SEA:
                p.x=side*rng.randf_range(11.2,15.77)
                p.y=j.water+rng.randf_range(.13,.93)
            elif chapter==Course.ISLES:
                p.x=j.channel(-p.z)+side*rng.randf_range(6.7,26.)
                p.y+=rng.randf_range(-6.,19.)
            elif chapter==Course.MIRROR:
                p.x=side*(2.8+pow(rng.randf(),.66)*17.4)
                p.y=j.water+pow(rng.randf(),2.)*7.4+.62
                if i%6==0:
                    p.x=side*rng.randf_range(2.,15.)
                    p.y=clampf(p.y+40.*cos(age*.074),j.water+.2,7.)
                radius*=1.59
            else:
                # Separate helices wind around the actual bends. The
                # plane of a turn is a cloud of stars, never a drawn line.
                var strand:=float(i%3)*TAU/3.
                var a:=age*.263+strand+rng.randfn(0.,.181)
                var r:=absf(rng.randfn(10.6,2.23))
                if i%4==0:r=rng.randf_range(17.,73.)
                p+=Vector3(cos(a)*r,sin(a)*r*.696,0.)
                radius*=1.9+.6*float(i%4==0)
            batch.set_instance_transform(i,Transform3D(Basis.IDENTITY,p))
            batch.set_instance_custom_data(i,Color(phase,rng.randf(),rng.randf(),radius))
        var node:=MultiMeshInstance3D.new()
        node.multimesh=batch
        node.name="潮光"+str(chapter)
        node.custom_aabb=AABB(Vector3(-151.,-221.,-790.),Vector3(302.,381.,855.))
        node.layers=2
        node.material_override=wind
        node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        node.visible=false
        add_child(node)
        fields.append(node)

func drift(j:Course):
    if selected!=j.chapter:
        if selected>0:fields[selected-1].visible=false
        selected=j.chapter
        if selected>0:fields[selected-1].visible=true
    if selected==Course.CITY:return
    wind.set_shader_parameter("world",selected)
    wind.set_shader_parameter("flight",Vector4(j.world_x,j.altitude,-j.distance,j.response))
    wind.set_shader_parameter("hour",Vector4(j.t,j.wake,j.night,j.rain))
    wind.set_shader_parameter("pulse",j.shelter if selected==Course.ISLES else j.train_light)
    wind.set_shader_parameter("bank",j.train_side())
