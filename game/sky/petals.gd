extends MultiMeshInstance3D
# Three-dimensional petal, slightly folded about its stem and cleft at
# the tip. A few clusters at the cave and others carried along the river.
const Course=preload("res://story/course.gd")
var pollen:=ShaderMaterial.new()

static func flower()->ArrayMesh:
    var part:=SurfaceTool.new()
    part.begin(Mesh.PRIMITIVE_TRIANGLES)
    var edge:=[Vector3(0.,-.25,-.86),Vector3(-.54,.11,-.13),
        Vector3(-.48,.16,.54),Vector3(-.21,.1,.84),Vector3(0.,.025,.59),
        Vector3(.275,.095,.88),Vector3(.483,.193,.514),Vector3(.48,.14,-.18)]
    for i in edge.size():
        for v in [Vector3(0.,-.105,.01),edge[i],edge[(i+1)%edge.size()]]:
            part.set_uv(Vector2(v.x,v.z))
            part.add_vertex(v)
    part.index()
    return part.commit()

func setup(route:Dictionary):
    var j:=Course.new(route)
    j.chapter=Course.ISLES
    var rng:=RandomNumberGenerator.new()
    rng.seed=20675195
    multimesh=MultiMesh.new()
    multimesh.transform_format=MultiMesh.TRANSFORM_3D
    multimesh.use_custom_data=true
    multimesh.mesh=flower()
    multimesh.instance_count=4420
    var groves:=[5.68,9.4,15.2,21.4,30.66,39.15,46.32,53.19,64.8,70.86,81.7]
    for i in multimesh.instance_count:
        var opening:=i<193
        var grove:=i%groves.size()
        var age:=clampf(rng.randfn(groves[grove],2.21),3.,86.7)
        var point:=j.wind_point(age)
        var wing:=1. if i%2 else -1.
        if opening:
            point=Vector3(wing*rng.randf_range(1.23,6.14),rng.randf_range(-1.46,1.5),rng.randf_range(-15.7,2.71))
        else:
            point.x+=rng.randfn(wing*4.63,5.83)
            point.y+=rng.randfn(1.76,4.62)
        var kind:=rng.randf()
        if opening:kind=.07+.17*kind if wing<0. else .82+.15*kind
        elif rng.randf()>.32:kind=(grove%4+.82*rng.randf())*.25
        multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY,point))
        multimesh.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),kind,.034+.091*pow(rng.randf(),1.7)))
    custom_aabb=AABB(Vector3(-141.,-127.,-755.),Vector3(282.,161.,790.))
    pollen.shader=preload("res://sky/petals.gdshader")
    pollen.render_priority=14
    material_override=pollen
    layers=2
    cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func drift(j:Course):
    visible=j.chapter==Course.ISLES
    if not visible:return
    pollen.set_shader_parameter("clock",j.t)
    pollen.set_shader_parameter("rider",Vector4(j.world_x,j.altitude,-j.distance,j.capture))
    pollen.set_shader_parameter("pool",j.water)
    pollen.set_shader_parameter("strength",Vector3(j.bank,j.wash.pressure,j.shelter))
