extends Node3D
# Two curling sheets at the live edges and a cloud of ballistic, tapered
# drops. All samples use the same timestamps and footprint as the mirror.
const Course=preload("res://story/course.gd")
const SPRAY=preload("res://sky/splashes.gdshader")
var sheet:=ShaderMaterial.new()
var beads:=ShaderMaterial.new()

func setup(unit:GeometryInstance3D,mat:ShaderMaterial):
    unit.layers=2
    unit.material_override=mat
    unit.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    unit.custom_aabb=AABB(Vector3(-58.,-102.,-740.),Vector3(116.,109.,775.))
    mat.shader=SPRAY
    mat.render_priority=10
    add_child(unit)

func _ready():
    visible=false
    var foam:=SurfaceTool.new()
    foam.begin(Mesh.PRIMITIVE_TRIANGLES)
    for side in [-1.,1.]:
        for i in 144:
            for k in 8:
                for offset in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
                    var uv:Vector2=(Vector2(i,k)+offset)/Vector2(144.,8.)
                    foam.set_uv(uv)
                    foam.add_vertex(Vector3(side,uv.x,uv.y))
    foam.index()
    var breaker:=MeshInstance3D.new()
    breaker.mesh=foam.commit()
    setup(breaker,sheet)
    var droplets:=MultiMeshInstance3D.new()
    var points:=MultiMesh.new()
    var bead:=SphereMesh.new()
    bead.radius=.5
    bead.height=1.
    bead.radial_segments=5
    bead.rings=2
    points.transform_format=MultiMesh.TRANSFORM_3D
    points.use_custom_data=true
    points.mesh=bead
    points.instance_count=1218
    var rng:=RandomNumberGenerator.new()
    rng.seed=202538
    for i in points.instance_count:
        points.set_instance_transform(i,Transform3D.IDENTITY)
        points.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
    droplets.multimesh=points
    setup(droplets,beads)
    beads.set_shader_parameter("spray",true)

func update(j:Course,plane:float):
    visible=j.wash.live and j.chapter!=Course.STARS and j.flying
    if not visible:return
    for mat in [sheet,beads]:
        mat.set_shader_parameter("pressure_track",j.wash.knots)
        mat.set_shader_parameter("clock",j.t)
        mat.set_shader_parameter("plane_height",plane)
        mat.set_shader_parameter("dusk",j.night)
