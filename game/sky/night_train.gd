extends Node3D
const Course=preload("res://story/course.gd")
var train:MeshInstance3D
var glass:=ShaderMaterial.new()
var windows:=MultiMeshInstance3D.new()
var guest:=preload("res://actors/passenger.gd").new()

var other:MeshInstance3D
var compartment:=Node3D.new()

func setup(unit:MeshInstance3D):
    train=MeshInstance3D.new()
    train.mesh=unit.mesh
    train.material_override=unit.material_override
    train.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(train)
    glass.shader=preload("res://sky/carriage.gdshader")
    var panes:=MultiMesh.new()
    panes.transform_format=MultiMesh.TRANSFORM_3D
    panes.instance_count=54
    var panel:=BoxMesh.new()
    panel.size=Vector3(1.023,1.273,.016)
    panes.mesh=panel
    var i:=0
    for x in [-13.4,0.,13.4]:
        for k in 9:
            for side in [-1.,1.]:
                panes.set_instance_transform(i,Transform3D(Basis.IDENTITY,Vector3(x+1.14*(k-4),2.72,1.443*side)))
                i+=1
    windows.multimesh=panes
    windows.material_override=glass
    windows.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    train.add_child(windows)
    add_child(compartment)
    compartment.add_child(guest)
    visible=false

# Use one mesh per track so the outgoing train can continue beyond its
# greeting, including when the player is looking back over her shoulder.
func second_track():
    other=train.duplicate() as MeshInstance3D
    var panes:=other.get_child(0) as MultiMeshInstance3D
    panes.material_override=glass.duplicate()
    add_child(other)

func run(j:Course,eye:Vector3):
    visible=j.express and j.age>=13. and j.age<73.
    if not visible:return
    train.visible=false
    other.visible=false
    compartment.visible=false
    visible=false
    for i in Course.TRAINS.size():
        var span:Vector2=Course.TRAINS[i]
        var u:=inverse_lerp(span.x,span.y,j.age)
        if u<=-.34 or u>=1.45:continue
        var x:=float(j.side)*(14.5 if i%2==0 else -14.5)
        if absf(x-eye.x)<=1.69:continue
        var along:=Course.alongside_z(u)
        var haze:=smoothstep(35.,66.,along)+smoothstep(54.,85.,-along)
        if haze>=1.:continue
        var car:=train if i%2==0 else other
        var panes:=car.get_child(0) as MultiMeshInstance3D
        var film:=panes.material_override as ShaderMaterial
        visible=true
        car.visible=true
        car.position=Vector3(x,Course.SEA_LEVEL+1.12,-j.distance-3.59+along)
        car.rotation=Vector3(0.,PI*.5,0.)
        car.transparency=haze
        panes.transparency=haze
        var active:=i==j.train_leg
        var open:=j.greeting() if active else 0.
        var side:=-signf(x)
        var light:=j.train_light if active else float((j.lit_trains>>i)&1)
        film.set_shader_parameter("lit",light)
        film.set_shader_parameter("route",float(i)*2.711)
        film.set_shader_parameter("near_side",side)
        film.set_shader_parameter("open_window",open)
        if open>0.:
            compartment.transform=car.transform
            compartment.visible=true
            guest.wave(side,open,j.t,posmod(j.journey_number-1+i,4))
