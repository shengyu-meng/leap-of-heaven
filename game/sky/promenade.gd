extends Node3D
# Every path is measured along a deck, level with the tops of the boards.
# The train shelters, inn balconies and bridge inherit the actual transforms
# used by the district builder, including the offsets of the winding river.
const Atlas=preload("res://sky/collection.gd")
const Course=preload("res://story/course.gd")
const Neighbour=preload("res://actors/neighbour.gd")
var material:=Atlas.pigment(preload("res://actors/footfall.gdshader"))
var paths:=[[],[],[],[],[]]
var berths:Array
var shade:=MultiMeshInstance3D.new()
var wardrobe:Array[MultiMeshInstance3D]=[]
var total:=0
var visible_count:=0
var active:=-1
var counts:=PackedInt32Array()

func path(ch:int,a:Vector3,b:Vector3,suit:int,tempo:float=1.,height:=1.,frame:=Transform3D.IDENTITY):
    var start:=frame*a
    var finish:=frame*b
    var heading:=Basis.looking_at(finish-start)
    var offset:=fposmod(4.572*total+2.176,19.157)
    var pause:=1.96+fposmod(total*1.623,2.89)
    var span:=start.distance_to(finish)
    var seconds:=span/(tempo*height)+.67
    paths[ch].append([start,finish,heading,suit,seconds,pause,offset,span,height])
    total+=1

func setup(street:ShaderMaterial,scenes:Dictionary,city:Array,moorings:Array):
    berths=moorings
    # Keep the two launch galleries clear. Their occupants live behind
    # the paper glazing, away from the hanging mobiles and washing line.
    path(0,Vector3(6.914,-.0585,12.51),Vector3(6.914,-.0585,21.06),6,.81)
    path(0,Vector3(-6.823,-3.4685,20.49),Vector3(-6.823,-3.4685,12.79),1,.94)
    # Rain post, on two opposite banks. The dry side is a porter with a
    # suitcase. The near side stays open to let an umbrella pass.
    for post in city:
        if post.type!="block" or not post.name.begins_with("Rain post "):continue
        var deck:=Atlas.matrix(post.matrix)
        var side:=signf(deck.origin.x)
        path(0,Vector3(side*19.59,0.,9.74*side),Vector3(side*19.59,0.,-9.82*side),2 if side>0. else 0,1.18,1.046,deck)
        path(0,Vector3(side*20.716,0.,-8.42),Vector3(side*20.716,0.,7.39),4,.95,.965,deck)
    path(1,Vector3(-5.088,3.347,-7.86),Vector3(-5.088,3.347,-.718),4,1.132)
    path(1,Vector3(5.088,3.347,-.661),Vector3(5.088,3.347,-7.88),1,.98,.924)
    for item in scenes["1"].objects:
        if not item.name.begins_with("站台"):continue
        var frame:=Atlas.matrix(item.frame)
        var index:=int(item.name.right(1))
        path(1,Vector3(1.806,.027,11.47),Vector3(1.806,.027,-11.49),[1,3,5,4,6][index],1.023+.08*index,1.,frame)
        path(1,Vector3(-1.713,.027,-9.327),Vector3(-1.713,.027,-2.829),4 if index%2==0 else 6,.819,.963,frame)
        path(1,Vector3(-1.754,.027,11.34),Vector3(-1.754,.027,3.151),5 if index%2==0 else 1,.944,1.041,frame)
    for item in scenes["2"].objects:
        var frame:=Atlas.matrix(item.frame)
        if item.name=="风雨桥":
            path(2,Vector3(-15.56,6.358,1.024),Vector3(15.77,6.358,1.024),0,1.117,1.074,frame)
            path(2,Vector3(15.41,6.358,-.874),Vector3(-15.544,6.358,-.874),1,.907,.988,frame)
        elif item.name.begins_with("渡口"):
            path(2,Vector3(-2.795,1.018,.961),Vector3(.019,1.018,.961),5 if total%2 else 3,.717,.915,frame)
        elif item.name.begins_with("吊脚楼") and total%3!=0:
            path(2,Vector3(-3.427,3.889,3.915),Vector3(3.52,3.889,3.915),3 if total%2 else 6,.861,.965,frame)
    path(3,Vector3(5.426,-7.602,-3.487),Vector3(5.426,-7.602,-.554),6,.674,.97)
    path(3,Vector3(-5.373,-7.602,-7.85),Vector3(-5.373,-7.602,-5.796),3,.715,.937)
    for item in scenes["3"].objects:
        if not item.name.begins_with("归舟") or absf(item.frame[12])>41.:continue
        var frame:=Atlas.matrix(item.frame)
        if frame.origin.z< -601. or absf(frame.origin.z+274.)<11.:continue
        if item.name=="归舟0":continue
        var level:=7.486 if item.name.ends_with('2') else 3.743
        var start:=.91 if item.name=="归舟1" else -2.67
        path(3,Vector3(start,.197+level,4.722),Vector3(3.091,.197+level,4.722),3 if total%2 else 6,.751,.952,frame)
    path(4,Vector3(4.988,-7.699,-6.233),Vector3(4.988,-7.699,1.56),4,.961,.977)
    path(4,Vector3(-4.987,-14.029,.664),Vector3(-4.987,-14.029,-6.28),3,.788,.984)
    path(4,Vector3(-4.99,-7.699,-6.87),Vector3(-4.99,-7.699,1.48),1,1.184)
    var capacity:=0
    for chapter in paths.size():
        capacity=maxi(capacity,paths[chapter].size()+berths[chapter].size())
    var bounds:=AABB(Vector3(-138.,-148.,-786.),Vector3(276.,209.,862.))
    var ground:=PlaneMesh.new()
    ground.size=Vector2(1.42,1.76)
    shade.multimesh=MultiMesh.new()
    shade.multimesh.transform_format=MultiMesh.TRANSFORM_3D
    shade.multimesh.use_custom_data=true
    shade.multimesh.mesh=ground
    shade.multimesh.instance_count=capacity
    shade.multimesh.visible_instance_count=0
    shade.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    shade.custom_aabb=bounds
    shade.material_override=Atlas.pigment(preload("res://actors/contact.gdshader"))
    add_child(shade)
    for style in 8:
        var batch:=MultiMeshInstance3D.new()
        batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        var members:=MultiMesh.new()
        members.transform_format=MultiMesh.TRANSFORM_3D
        members.use_custom_data=true
        members.mesh=Neighbour.new().sew(style)
        members.instance_count=capacity
        members.visible_instance_count=0
        batch.multimesh=members
        batch.custom_aabb=bounds
        batch.material_override=material
        wardrobe.append(batch)
        add_child(batch)
    counts.resize(wardrobe.size())
    material.set_shader_parameter("sun_print",street.get_shader_parameter("sun_print"))

# Walk with a small acceleration ramp, wait, and turn through the pause.
# The foot clock advances by metres actually walked, even at a low FPS.
static func location(row:Array,t:float)->Vector4:
    var span:float=row[4]
    var half_cycle:float=span+row[5]
    var clock:=fposmod(t+row[6],2.*half_cycle)
    var reverse:=clock>=half_cycle
    var phase:=fposmod(clock,half_cycle)
    var s:=minf(span,phase)
    const RAMP:=.67
    var left:=maxf(RAMP-s,0.)
    var right:=maxf(RAMP+s-span,0.)
    var f:=(s-.5*RAMP+.5*(left*left-right*right)/RAMP)/(span-RAMP)
    var strength:=1.-(left+right)/RAMP
    var turn:=smoothstep(span+.27*row[5],span+.78*row[5],phase)
    var spin:=PI*(1.+turn if reverse else turn)
    return Vector4(1.-f if reverse else f,strength,spin,(1. if reverse else 0.)+f)

func place(suit:int,tr:Transform3D,gait:float,motion:float,glance:float,phase:float):
    var index:=counts[suit]
    var batch:=wardrobe[suit].multimesh
    batch.set_instance_transform(index,tr)
    batch.set_instance_custom_data(index,Color(gait,motion,glance,phase))
    tr.origin+=tr.basis.y*.015
    shade.multimesh.set_instance_transform(visible_count,tr)
    shade.multimesh.set_instance_custom_data(visible_count,Color(gait,motion,float(suit in [0,2]),0.))
    counts[suit]+=1
    visible_count+=1

func update(j:Course,eye:Vector3,street:ShaderMaterial):
    if j.chapter!=active:
        active=j.chapter
        for key in ["sun_print","sun_lens"]:material.set_shader_parameter(key,street.get_shader_parameter(key))
    material.set_shader_parameter("hours",Vector4(j.t,j.night,j.rain,0.))
    counts.fill(0)
    visible_count=0
    for item in paths[active]:
        var a:Vector3=item[0]
        var b:Vector3=item[1]
        if j.far_bank and absf(a.z)<35.:continue
        if absf(a.z-eye.z)>122. or eye.distance_squared_to(a.lerp(b,.5))>108.*108.:continue
        var walk:=location(item,j.t)
        var size:float=item[8]
        var model:Basis=item[2]*Basis(Vector3.UP,walk.z)
        var tr:=Transform3D(model.scaled(Vector3.ONE*size),a.lerp(b,walk.x))
        var gait:float=walk.w*item[7]/(1.16*size)
        var glance:=sin(j.t*.74+float(item[6]))*(.087+.39*(1.-walk.y))
        place(item[3],tr,gait,walk.y,glance,item[6])
    # Borrow the exact deck transform. A tilted sampan, its two hands
    # and its scull must all be on the same side of the reflection.
    for i in berths[active].size():
        var berth:Array=berths[active][i]
        var ship:MeshInstance3D=berth[0]
        if not ship.visible or eye.distance_squared_to(ship.position)>10000.:continue
        var tr:Transform3D=ship.transform*berth[1]
        var dist:=eye.distance_squared_to(tr.origin)
        if dist>80.*80.:continue
        var phase:=float(i)*2.471
        var glance:=.272*sin(j.t*.516+phase)+.061*cos(j.t*1.41+phase)
        place(berth[2],tr,0.,0.,glance,phase)
    if shade.multimesh.visible_instance_count!=visible_count:shade.multimesh.visible_instance_count=visible_count
    for i in counts.size():
        var members:=wardrobe[i].multimesh
        if members.visible_instance_count!=counts[i]:members.visible_instance_count=counts[i]
