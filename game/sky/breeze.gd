extends Node3D

const Atlas=preload("res://sky/collection.gd")
const Course=preload("res://story/course.gd")
const Pilot=preload("res://actors/pilot.gd")
const RINGS:=38
var threads:Array[MeshInstance3D]=[]
var recent:Array=[]
var wash:=Atlas.pigment(preload("res://sky/slipstream.gdshader"))
var joints:=PackedInt32Array()
const ROOTS:=["upperarm_l","upperarm_r","thigh_l","thigh_r","foot_l","foot_r"]
var glint:=Atlas.pigment(preload("res://sky/silk.gdshader"))
var ember:=Atlas.pigment(preload("res://sky/sparks.gdshader"))
var drops:=Atlas.pigment(preload("res://sky/rain.gdshader"))
var sheets:=Atlas.pigment(preload("res://sky/veil.gdshader"))
var horizon:MultiMeshInstance3D
var sparks:MultiMeshInstance3D
var shower:MultiMeshInstance3D
var dew:MultiMeshInstance3D
var spray:=Atlas.pigment(preload("res://sky/spray.gdshader"))
var random:=RandomNumberGenerator.new()
var salt:=0.
var moisture:=0.
var intensity:=PackedFloat32Array()

# Value noise at two time scales. Each eddy is attached to the moment
# it left a moving joint, so a turn is visible in the air behind it.
static func fleck(t:float,k:float)->float:
    var n:=floorf(t)
    var a:=sin(n*47.71+k*31.613)*7429.69
    var b:=sin((n+1.)*47.71+k*31.613)*7429.69
    return lerpf(a-floorf(a),b-floorf(b),smoothstep(.0,1.,t-n))

func gust(j:Course,k:int)->Vector3:
    var seed:=k*1.234+salt+float(j.chapter)*3.41
    var phase:=j.t*(1.21+.34*moisture)+.178*seed
    var slow:=fleck(phase*.58+7.8,seed)
    var swirl:=fleck(phase*1.32,seed+1.7)
    var side:=1. if k%2==0 else -1.
    var turn:=side*(j.bank*.19+j.roll_side*j.flourish*.31)
    var strength:=.64*slow+.36*swirl+.115*moisture+turn+.099*j.pace+.074*absf(j.wing)
    if k<2:
        return Vector3(.68+.32*swirl,.86+.22*slow+.13*moisture,swirl)
    # Pockets of condensation, never a permanently paired set of lines.
    return Vector3(smoothstep(.514,.784,strength),.38+.56*swirl+.12*moisture,slow)

func cloud(amount:int,ink:ShaderMaterial,range_size:float)->MultiMeshInstance3D:
    var group:=MultiMeshInstance3D.new()
    var buffer:=MultiMesh.new()
    buffer.transform_format=MultiMesh.TRANSFORM_3D
    buffer.use_custom_data=true
    buffer.mesh=QuadMesh.new()
    buffer.instance_count=amount
    for k in amount:
        buffer.set_instance_transform(k,Transform3D.IDENTITY)
        buffer.set_instance_custom_data(k,Color(random.randf(),random.randf(),random.randf(),random.randf()))
    group.multimesh=buffer
    group.material_override=ink
    group.extra_cull_margin=range_size
    group.layers=2
    add_child(group)
    return group

func setup(field:ImageTexture3D):
    glint.render_priority=15
    salt=0. if not OS.get_cmdline_user_args().is_empty() else randf_range(1.,98.)
    intensity.resize(8)
    random.seed=910
    sparks=cloud(560,ember,92.)
    shower=cloud(4032,drops,56.)
    sheets.set_shader_parameter("field",field)
    var banks:=[
        [-41.,-87.,-347.,8.,62.,-.42],[32.,-82.,-322.,7.,73.,-.27],
        [27.,-80.,-356.,12.,69.,-.85],[-35.,-88.,-377.,18.,82.,.65],
        [6.,-87.,-353.,37.,95.,.17],[-12.,-87.,-375.,39.,84.,-.12],
        [-25.,-79.,-336.,23.,63.,.31],[26.,-68.,-401.,13.,78.,-.27]]
    horizon=cloud(banks.size(),sheets,39.)
    for i in banks.size():
        var v:Array=banks[i]
        var b:=Basis(Vector3.UP,v[5]).scaled_local(Vector3(v[3],v[4],1.))
        horizon.multimesh.set_instance_transform(i,Transform3D(b,Atlas.v(v)))
        horizon.multimesh.set_instance_custom_data(i,Color(v[4],0.,0.,0.))
    dew=cloud(312,spray,5.)
    var drop:=SphereMesh.new()
    drop.radial_segments=6
    drop.rings=3
    drop.radius=1.
    drop.height=2.
    dew.multimesh.mesh=drop
    spray.render_priority=13
    wash.render_priority=14
    for i in 2+ROOTS.size():
        recent.append([])
        var trail:=MeshInstance3D.new()
        trail.mesh=ImmediateMesh.new()
        trail.material_override=glint if i<2 else wash
        trail.layers=2
        trail.extra_cull_margin=20.
        threads.append(trail)
        add_child(trail)

# Each sample remembers whether the fingers were actually in the draft.
# Empty samples cut the strand at the hand while the older spray dissipates.
func swoop(j:Course,p:Vector3,outward:Vector3,eye:Vector3,k:int,veil:float):
    var trail:=threads[k]
    var path:Array=recent[k]
    var age:=j.t
    var span:=(.286+.031*maxf(j.pace,0.))*clampf(eye.distance_to(Vector3(j.world_x,j.altitude,-j.distance))/6.2,.43,1.)
    var wind:=gust(j,k)
    span*=wind.y*(1.+.071*absf(j.bank)+.10*j.flourish)
    intensity[k]=wind.x*j.capture
    if k>=2:span*=.95+.059*cos(k*2.)
    trail.visible=false
    if not j.flying or j.returning>0. or veil>=.998:
        path.clear()
        return
    if not path.is_empty() and (age<path[0][0] or age-path[0][0]>.14):path.clear()
    if path.is_empty() and not j.riding:return
    if path.is_empty() or age-path[0][0]>.001:
        var opacity:=j.capture*(1.-smoothstep(73.,79.,j.age))
        # Keep the crossing arcs translucent as the wrists pass the face.
        opacity*=(1.-(.41 if k<2 else .34)*j.flourish)*wind.x
        if k>=2:
            opacity*=.78+.24*moisture
            p+=outward*((wind.z-.5)*.119)
        opacity*=1.-smoothstep(0.,.88,veil)
        path.push_front([age,p,outward,opacity,j.pulse])
    while path.size()>2 and age-path[-2][0]>span:path.pop_back()
    if path.size()<2:return
    if path.all(func(sample):return sample[3]<=.001):
        path.clear()
        return
    var duration:=minf(span,age-path[-1][0])
    var line:ImmediateMesh=trail.mesh
    line.clear_surfaces()
    line.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
    var b:=0
    var last:=p
    for i in RINGS+1:
        var elapsed:=duration*i/RINGS
        var u:=elapsed/span
        var time:=age-elapsed
        while b<path.size()-2 and path[b+1][0]>time:b+=1
        var start:Array=path[b]
        var end:Array=path[b+1]
        var v:=clampf((start[0]-time)/maxf(start[0]-end[0],.00001),0.,1.)
        var q:Vector3=start[1].lerp(end[1],v)
        var side:Vector3=start[2].lerp(end[2],v)
        var caught:=lerpf(start[3],end[3],v)
        var surge:=lerpf(start[4],end[4],v)
        var phase:=age*(4.13+.064*k)-u*(5.57+wind.z*2.)+k*1.73
        if k<2:
            q+=side*u*(.38+.24*wind.z+.11*sin(phase)+.133*surge)
        else:
            # Outward flow from the moving shoulders, hem and shoes.
            q+=side*(.057+(.278+.285*wind.z+.134*cos(k)+.16*surge)*sin(u*2.2))
            q.x+=u*u*(.24*j.bank+.12*j.roll_side*j.flourish)
            q+=Vector3.UP*(.23*sin(phase)*u+.28*u*u)
        q.y+=u*(.101*sin(phase+1.)+.53*u-.23)
        var along:Vector3=q-last if i>0 else end[1]-p
        var normal:=along.cross(eye-q).normalized()
        normal*=(.038+.108*u+.052*sin(PI*u))*(1.+.39*surge)
        if k>=2:normal*=(1.39+.91*sin(PI*u))*(.83+.37*wind.z)
        line.surface_set_uv2(Vector2(caught,surge if k<2 else k))
        line.surface_set_uv(Vector2(-1.,u))
        line.surface_add_vertex(q+normal)
        line.surface_set_uv(Vector2(1.,u))
        line.surface_add_vertex(q-normal)
        last=q
    line.surface_end()
    trail.visible=true

func update(j:Course,girl:Pilot,eye:Vector3):
    glint.set_shader_parameter("clock",j.t)
    glint.set_shader_parameter("night",j.night)
    var showering:=j.rain
    moisture=clampf(.14+.63*showering+.27*j.wake+.22*j.wash.pressure+.09*sin(1.76*j.t),0.,1.)
    var left:=girl.hand(girl.left)
    var right:=girl.hand(girl.right)
    var across:=(left-right).normalized()
    # Let even the last 0.32 s of trail history dissolve before the
    # view crosses to the next bank and its world origin changes.
    var veil:=j.pass_cloud
    swoop(j,left,across,eye,0,veil)
    swoop(j,right,-across,eye,1,veil)
    if joints.is_empty():
        for bone in ROOTS:
            var id:=girl.bones.find_bone(bone)
            assert(id>=0)
            joints.append(id)
    dew.visible=j.wake>.01 and j.flying
    if dew.visible:
        dew.transform=girl.transform
        spray.set_shader_parameter("clock",j.t)
        spray.set_shader_parameter("pressure",j.wake)
        spray.set_shader_parameter("wind",Vector4(j.bank,j.flourish*j.roll_side,moisture,j.pace))
        spray.set_shader_parameter("crest",j.pulse)
        spray.set_shader_parameter("night",j.night)
    wash.set_shader_parameter("clock",j.t)
    wash.set_shader_parameter("night",j.night)
    for k in joints.size():
        var axis:=girl.basis.x*signf(across.dot(girl.basis.x))*(1. if k%2==0 else -1.)
        var start:=girl.hand(joints[k])
        if k==2 or k==3:start+=girl.basis*Vector3(0.,-.28,.06)+axis*.13
        swoop(j,start,axis,eye,k+2,veil)
    sparks.visible=j.age>(4.6 if j.guided_wind else 9.2) and j.age<69.1
    if sparks.visible:
        sparks.position=girl.position
        ember.set_shader_parameter("t",j.t)
        ember.set_shader_parameter("over_sea",j.guided_wind)
        ember.set_shader_parameter("lift",j.wake)
        ember.set_shader_parameter("age",j.age)
        var wind:=PackedVector3Array()
        for sample in 17:wind.append(j.wind_point(j.age-.45+.45*sample))
        ember.set_shader_parameter("path",wind)
        ember.set_shader_parameter("target",Vector3(j.world_x,j.altitude,-j.distance))
    shower.visible=showering>.001
    horizon.visible=shower.visible
    sheets.set_shader_parameter("isles",j.chapter==Course.ISLES)
    if j.chapter==Course.ISLES:
        var crest:=j.wind_point(j.age+1.6)
        sheets.set_shader_parameter("passage",Vector2(crest.x,j.shelter))
    # The city bands sit far below sea level. Carry the rain curtain to
    # the next gap in the archipelago, then let it disperse behind us.
    horizon.position=Vector3.ZERO
    if j.chapter!=Course.CITY:
        var target:float=j.SHOWERS[-1]
        for at in j.SHOWERS:
            if j.age<at+4.:
                target=at
                break
        if j.express:target=74.
        horizon.position=Vector3(j.channel(j.leg(target).x),94.+j.water,356.-j.leg(target).x)
    if shower.visible:
        shower.position=eye
        for ink in [drops,sheets]:
            ink.set_shader_parameter("clock",j.t)
            ink.set_shader_parameter("pouring",showering)
            ink.set_shader_parameter("dusk",j.night)
