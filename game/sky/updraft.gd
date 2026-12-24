extends Node3D
# Swifts bank just ahead of the leading edge of the rising air. The seeds
# occupy the actual airstream and rotate independently in world space.
const Air=preload("res://story/thermal.gd")
const Atlas=preload("res://sky/collection.gd")
var seed_ink:=Atlas.pigment(preload("res://sky/tuft.gdshader"))
var birds:Array[Node3D]=[]
var glide:MeshInstance3D
var flight

func setup(pilot,tern:Node3D):
    glide=pilot.plane
    flight=pilot
    var wings:=Atlas.pigment(preload("res://sky/wing.gdshader"))
    for i in 3:
        var swift:Node3D=tern.duplicate()
        swift.name="燕"+str(i)
        for part in swift.get_children():part.material_override=wings
        birds.append(swift)
        add_child(swift)
    var st:=SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    for i in 5:
        var angle:=i*2.39
        var front:=Vector3(cos(angle),0.,sin(angle))
        var across:=Vector3(-front.z,0.,front.x)
        st.add_vertex(Vector3(0.,-.044,0.))
        st.add_vertex(front*.023+Vector3.UP*.029-across*.005)
        st.add_vertex(front*.017+Vector3.UP*.036+across*.004)
    var shell:=MultiMeshInstance3D.new()
    var m:=MultiMesh.new()
    m.mesh=st.commit()
    m.transform_format=MultiMesh.TRANSFORM_3D
    m.use_custom_data=true
    m.instance_count=881
    var randf_seed:=RandomNumberGenerator.new()
    randf_seed.seed=4215
    for i in m.instance_count:
        var s:=14.47+i*.02931
        var path:=Air.basin(s)
        if s<20.:
            var row:Array=pilot.pose(s)
            path=Vector3(row[7],row[8],row[9])
        var aim:=Air.centre(s)
        path+=Vector3(Air.breadth(s)*aim.x,aim.y*1.9,0.)
        m.set_instance_transform(i,Transform3D(Basis.IDENTITY,path))
        m.set_instance_custom_data(i,Color(s,randf_seed.randf(),randf_seed.randf(),randf_seed.randf()))
    shell.multimesh=m
    shell.custom_aabb=AABB(Vector3(-34.,3.,-384.),Vector3(68.,158.,341.))
    shell.material_override=seed_ink
    shell.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(shell)
    visible=false

func carry(age:float):
    visible=age>11.8 and age<41.
    if not visible:return
    var current:Air=flight.current
    var power:=current.flair
    seed_ink.set_shader_parameter("paper",glide.position)
    seed_ink.set_shader_parameter("cloud",Vector4(age,current.rise,power,flight.elapsed))
    var camera:Camera3D=flight.eye
    var heading:=camera.basis
    var level:=heading.x
    var ahead:=-heading.z
    # A scout tacks first. The two smaller birds bank into the same spot
    # in succession and spread out as they catch a rising bubble.
    for i in 3:
        var bird:=birds[i]
        var delay:=i*.321
        var phase:=age-delay
        var x:=Air.centre(phase+.891)
        var miss:Vector2=x-flight.trim
        var turn:=Air.centre(phase+1.42).x-x.x
        var arc:=1.81*phase+2.57*i
        var feather:=exp(-pow((age-26.8)*.72,2.))+exp(-pow((age-32.44)*.74,2.))
        var height:=.73+.649*sin(arc)+.56*x.y+.717*power+.44*(1.-feather)
        var offset:float=[0.,-1.74,1.56][i]
        var up:Vector3=heading.y*(height-.531*flight.trim.y)
        var side:=Air.breadth(age)*miss.x
        var distance:=9.34+1.41*sin(.882*phase+i*3.)-i*1.87
        # Bank in from the edge of the field of view if the pilot is far
        # below the thermal. The physical seeds and updraft stay in place.
        var bound:=minf(1.,.85*get_viewport().get_visible_rect().size.aspect())*(distance+2.)*.592
        side=bound*tanh((side+offset*(.67+.34*power)+.513*cos(arc))/bound)
        bird.position=glide.position+ahead*distance+level*side+up
        var bank:=.58*sin(arc-.46)+.61*turn
        var face:=Basis.looking_at((ahead+level*(.68*turn+.129*sin(arc))+.235*heading.y*cos(arc)).normalized())
        var size:float=[1.16,.798,.736][i]
        var strength:=smoothstep(12.26+delay,14.84+delay,age)*(1.-smoothstep(38.4+delay,40.31+delay,age))
        bird.transform=Transform3D((face*Basis(Vector3.BACK,bank)).scaled(Vector3.ONE*size*maxf(.001,strength)),bird.position)
        bird.visible=strength>.01
        var beat:=.135+.06*sin(9.12*phase)+.67*sin(24.8*phase)*smoothstep(.17,.78,sin(2.36*phase+1.))* (.96-.47*power)
        bird.get_child(0).rotation.z=-beat
        bird.get_child(1).rotation.z=beat
