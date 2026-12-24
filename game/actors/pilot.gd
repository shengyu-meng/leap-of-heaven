extends Node3D
const Atlas=preload("res://sky/collection.gd")
const Course=preload("res://story/course.gd")
var bones:=Skeleton3D.new()
var fabrics:Array[ShaderMaterial]=[]
var skin_material:ShaderMaterial
var arms:Array[Vector3i]=[]
var knuckles:Array[int]=[]
var pins:=[]
var face:Array[MeshInstance3D]=[]
var pleats:MeshInstance3D
var locks:=preload("res://actors/locks.gd").new()
var enamel:=Atlas.pigment(preload("res://actors/ornament.gdshader"))
var actions:Dictionary
var frames:Array[Quaternion]=[]
var count:=0
var neck:=0
var fingertip:=0
var left:=0
var right:=0
var wind:=0.
var gust:=Vector2.ZERO
var ends:=Vector2.ZERO
var last_time:=-1.

func airflow(j:Course)->Vector4:
    var dt:=j.t-last_time
    var target:=Vector2(-.17*bank+.109*j.flourish*j.roll_side+.041*j.angular,
            -.062*j.climb+.018*j.heave+.029*j.wake)
    if last_time<0. or dt<0. or dt>.3:
        gust=target
        ends=target
    else:
        gust=gust.lerp(target,1.-exp(-11.*dt))
        ends=ends.lerp(gust,1.-exp(-5.4*dt))
    last_time=j.t
    return Vector4(gust.x,gust.y,ends.x,ends.y)

var free:=0.
var bank:=0.
var reach:=0.
var motion:=0.
var touch:=0.

func setup(book:Atlas,mount:Node3D):
    bones.name="Skeleton"
    add_child(bones)
    add_child(locks)
    actions=book.source.clips
    var entries:Array=book.source.bones
    count=entries.size()
    for i in count:
        var row:Array=entries[i]
        bones.add_bone(row[0])
        bones.set_bone_parent(i,int(row[1]))
        var bind:=Transform3D(Basis(Quaternion(row[5],row[6],row[7],row[8]).normalized()),Atlas.v(row,2))
        bones.set_bone_rest(i,bind)
        bones.set_bone_pose_position(i,bind.origin)
        bones.set_bone_pose_rotation(i,bind.basis.get_rotation_quaternion())
    neck=bones.find_bone("head")
    left=bones.find_bone("middle_03_l")
    right=bones.find_bone("middle_03_r")
    fingertip=bones.find_bone("middle_04_r")
    for suffix in ["_l","_r"]:
        arms.append(Vector3i(bones.find_bone("upperarm"+suffix),
            bones.find_bone("lowerarm"+suffix),bones.find_bone("hand"+suffix)))
        knuckles.append(bones.find_bone("middle_01"+suffix))
    if OS.get_cmdline_user_args().is_empty():dice.randomize()
    else:dice.seed=1995
    joints[neck]=Vector2i(0,0)
    joints[bones.find_bone("spine_03")]=Vector2i(1,0)
    joints[bones.find_bone("spine_02")]=Vector2i(7,0)
    for side in [-1,1]:
        var k:=2
        joints[bones.find_bone("thigh"+("_l" if side<0 else "_r"))]=Vector2i(8,side)
        for joint in ["upperarm","lowerarm","hand","calf","foot"]:
            joints[bones.find_bone(joint+("_l" if side<0 else "_r"))]=Vector2i(k,side)
            k+=1
    var poses:=book.raw_at(book.source.poses).to_float32_array()
    for i in range(0,poses.size(),4):
        frames.append(Quaternion(poses[i],poses[i+1],poses[i+2],poses[i+3]).normalized())
    for piece in book.source.shapes:
        if piece.type=="swing":
            Atlas.instance(mount,book.mesh(piece),enamel,Transform3D.IDENTITY,piece.name)
        if piece.type=="pilot":
            var pin:=Atlas.instance(self,book.mesh(piece),enamel,Transform3D.IDENTITY,piece.name)
            if piece.name=="Returning swallow" and piece.vertices<1000:pin.set_instance_shader_parameter("strand",1)
            pins.append([pin,piece.bone])
        if piece.type!="skin":continue
        var mat:=book.material("dye-"+piece.material)
        if piece.material=="Skin":skin_material=mat
        mat.set_shader_parameter("pigment",book.texture(piece.map,false))
        mat.set_shader_parameter("baseTone",Atlas.v(piece.color))
        mat.set_shader_parameter("cutout",float(piece.cutout))
        fabrics.append(mat)
        var unit:=Atlas.instance(bones,book.mesh(piece),mat,Transform3D.IDENTITY,piece.name)
        unit.extra_cull_margin=3.
        var skin:=Skin.new()
        var affines:=book.raw_at(piece.bind).to_float32_array()
        for b in count:
            var tr:=Atlas.matrix(Array(affines.slice(16*b,16*b+16)))
            skin.add_bind(b,tr)
        unit.skin=skin
        unit.skeleton=NodePath("..")
        if piece.morphs.size()==7:face.append(unit)
        if piece.material=="Pleats":pleats=unit
    print("Pilot ",count," bones ",fabrics.size()," surfaces ",frames.size()/count," key poses")

func hand(index:int)->Vector3:
    return transform*bones.get_bone_global_pose(index).origin

func moment(key:String,weight:float)->Vector3:
    var span:Array=actions[key]
    var phase:=clampf(weight,0.,1.)*(float(span[1])-1.)
    var start:=int(span[0])+floori(phase)
    var end:=mini(start+1,int(span[0]+span[1])-1)
    return Vector3(start*count,end*count,phase-floorf(phase))

func sample(pair:Vector3,i:int)->Quaternion:
    return frames[int(pair.x)+i].slerp(frames[int(pair.y)+i],pair.z)

# A beat is chosen once, never per frame. Replays use a repeatable sequence.
var dice:=RandomNumberGenerator.new()
var joints:Dictionary={}
var beat:=-1
var start_beat:=-1.
var duration:=0.
var next_beat:=4.
var last_age:=-1.
var direction:=1.
var gain:=0.

func drift(j:Course,company:float)->float:
    var s:=j.age
    if s<last_age:
        next_beat=dice.randf_range(3.6,5.8)
        start_beat=-1.
    last_age=s
    if s>=next_beat:
        beat=(beat+dice.randi_range(1,4))%5
        direction=-1. if dice.randf()<.5 else 1.
        duration=dice.randf_range(2.65,4.4)
        start_beat=s
        next_beat=s+duration+dice.randf_range(1.2,3.25)
    if start_beat<0.:return 0.
    var u:=(s-start_beat)/duration
    var ease:=j.gate(s,3.,5.,79.,84.)*(1.-smoothstep(.0,.5,j.fall))
    ease*=(1.-.94*j.flourish)*(1.-.8*absf(company))*(1.-.55*absf(j.bank))
    return ease*j.gate(u,0.,.37,.56,.96)

func gesture(i:int,q:Quaternion,t:float)->Quaternion:
    var joint:Vector2i=joints[i]
    var sign_x:=float(joint.y)
    var near:=sign_x==direction
    var a:=Vector3.ZERO
    match joint.x:
        0: # Look first, then follow through the chest.
            a=Vector3(.14 if beat==1 else -.09,direction*(.37 if beat==0 else .17),-.11*direction)
        1:a=Vector3(.055,.105*direction,-.065*direction)
        2: # Test the updraft with one palm, or open both arms.
            var lift:=.22 if beat==1 else (.32 if near and beat==2 else -.075)
            a=Vector3(0.,sign_x*(.19 if beat==3 else -.11),sign_x*lift)
        3:
            if near and beat in [0,2,3]:a.y=-sign_x*(.48 if beat==3 else .23)
        4:
            if near or beat==1:a=Vector3(.38*sign_x,.11*sign_x,.19*sign_x*sin(4.*t))
        5:
            if near and beat in [1,4]:a.x=-.51-.12*sin(t*3.)
        6:
            if near and beat in [1,4]:a.x=.18
    return q*Quaternion.from_euler(a*gain)

# Lead with the eyes and the inside shoulder. The outside palm takes a
# later, wider path, then both hands open to catch the air. The legs trail
# the chest by a few frames. This is additive to the current bank and dive.
func turn_pose(j:Course,joint:Vector2i,q:Quaternion)->Quaternion:
    var u:=j.roll_phase
    var side:=float(joint.y)
    var inside:=side==j.roll_side
    var lead:=j.gate(u,.012,.237,.29,.61)
    var settle:=j.gate(u,.53,.756,.797,.989)
    var close:=j.gate(u,.08 if inside else .20,.36 if inside else .501,.513 if inside else .595,.81 if inside else .93)
    var follow:=j.gate(u,.234,.54,.574,.892)
    var torque:=j.roll_side*(lead-.61*settle)
    var a:=Vector3.ZERO
    match joint.x:
        0:a=Vector3(-.14*lead+.1*settle,.32*torque,-.067*torque)
        1:a=Vector3(-.042*close,.135*torque,0.)
        2:
            # In the shoulder frame the left and right arms extend along ±X.
            var sweep:=.15*close if inside else -.10*lead+.064*close
            return Quaternion.from_euler(Vector3(.094*torque,side*sweep,side*(-.238*close+.122*settle)))*q
        3:a=Vector3(.084*close,-side*(.34 if inside else .19)*close,side*.05*settle)
        4:a=Vector3(.223*side*follow,.108*side*close,.088*torque)
        5:a=Vector3(-(.36 if inside else .14)*follow,0.,0.)
        6:a=Vector3(.153*follow,0.,0.)
        7:a=Vector3(.03*settle,.106*torque,0.)
        8:a=Vector3((.158 if inside else .055)*follow,-.113*torque,-.04*side*close)
    return q*Quaternion.from_euler(a)

# Lift and thrust are independent. Turn in the glider's frame (local Y
# points towards the crown, Z towards the sky), then back into the parent
# frame. Bone lengths stay unchanged through a bank and a full rotation.
func air_gesture(j:Course,i:int,q:Quaternion,weight:float)->Quaternion:
    var part:Vector2i=joints[i]
    var side:=float(part.y)
    var lead:=side*j.lead_hand
    var curl:=j.stroke*j.gate(j.wing_time,.1,.41,.69,1.24)
    var arc:=j.wing
    var twist:=.0
    if j.stroke_style==1:
        # Catch the air with one shoulder before the other follows.
        var time:=j.wing_time-.123*(1.-lead)*.5
        arc=j.wing_sign*(.28*j.gate(time,0.,.19,.19,.34)-j.gate(time,.16,.44,.59,1.03))
        twist=.14*lead*curl
    elif j.stroke_style==2:
        # Short scoop with flexed elbows and an outward wrist release.
        arc*=.73
        twist=-.19*curl
    if part.x==1:
        return Quaternion.from_euler(Vector3(-.065*curl,.06*curl*j.lead_hand,.04*arc*j.lead_hand)*weight)*q
    if part.x==8:
        return Quaternion.from_euler(Vector3(.079*curl*(1.+lead*.54),0.,0.)*weight)*q
    if part.x not in [2,3,4]:return q
    var drive:=maxf(0.,j.pace)
    var brake:=maxf(0.,-j.pace)
    var stroke:=arc
    var forward:=.0
    var up:=.0
    match part.x:
        2:
            forward=.389*drive-.156*brake+.075*absf(stroke)+twist
            up=.50*stroke+.22*brake-.056*drive
        3:
            forward=.10*drive-.046*brake-.91*twist
            up=.122*stroke+.066*brake
        4:
            forward=-.134*drive+.65*twist
            up=.234*stroke+.134*brake
    var turn:=Quaternion.from_euler(Vector3(0.,-side*up,side*forward)*weight)
    var parent:=bones.get_bone_global_pose(bones.get_bone_parent(i)).basis.get_rotation_quaternion()
    return (parent.inverse()*turn*parent)*q

# The captured fold, bank and idle clips each have their own elbow
# pole. Relax the *combined* bend about the shoulder-to-wrist line.
# Swing without twist so the cuff, thumb and fingertips keep their roll.
func extend_arm(i:int,amount:float,palm:float):
    if amount<=.0001 and palm<=.0001:return
    var arm:=arms[i]
    var upper:=bones.get_bone_global_pose(arm.x)
    var lower:=bones.get_bone_global_pose(arm.y)
    var hand_pose:=bones.get_bone_global_pose(arm.z)
    var axis:=upper.origin.direction_to(hand_pose.origin)
    var u:=upper.origin.direction_to(lower.origin)
    var v:=lower.origin.direction_to(hand_pose.origin)
    var fingers:=hand_pose.origin.direction_to(bones.get_bone_global_pose(knuckles[i]).origin)
    var a:=Quaternion.IDENTITY.slerp(Quaternion(u,axis),amount)
    var b:=Quaternion.IDENTITY.slerp(Quaternion(v,axis),amount)
    var wrist:=Quaternion.IDENTITY.slerp(Quaternion(fingers,b*v),palm)
    var q1:=a*upper.basis.get_rotation_quaternion()
    var q2:=b*lower.basis.get_rotation_quaternion()
    var q3:=wrist*hand_pose.basis.get_rotation_quaternion()
    var parent:=bones.get_bone_global_pose(bones.get_bone_parent(arm.x)).basis.get_rotation_quaternion()
    bones.set_bone_pose_rotation(arm.x,(parent.inverse()*q1).normalized())
    bones.set_bone_pose_rotation(arm.y,(q1.inverse()*q2).normalized())
    bones.set_bone_pose_rotation(arm.z,(q2.inverse()*q3).normalized())

# Positions are in the same skeleton space as the skinned shader input.
func elbow(i:int)->Projection:
    var indices:=arms[i]
    var upper:=bones.get_bone_global_pose(indices.x).origin
    var pivot:=bones.get_bone_global_pose(indices.y).origin
    var wrist:=bones.get_bone_global_pose(indices.z).origin
    var knuckle:=bones.get_bone_global_pose(knuckles[i]).origin
    var basis:=Basis(upper.direction_to(pivot),pivot.direction_to(wrist),wrist.direction_to(knuckle))
    return Projection(Transform3D(basis,pivot))

func animate(j:Course,glance:float,company:float):
    var t:=j.t
    var s:=minf(84.,j.age) if j.chapter==Course.STARS else j.age
    var away:=j.gate(s,.06,1.53,87.8,90.67)
    # The knees have to clear the lip before the pelvis starts its descent.
    # Reversing the whole launch clip leaves the ankles behind the plank.
    var legs:=j.gate(s,.06,.91,88.34,90.19)
    var loose:=(1.-smoothstep(91.43,91.87,s)) if j.flying else j.ungrip
    var preparation:=j.effort*(1.-smoothstep(0.,.45,s))*(1.-j.hello)
    var pump:=clampf(j.angular/.56,-1.,1.)
    # The baked perch clips include the two-hand rope constraints. Sample
    # them together, so leaning back does not slide a hand off its cord.
    var angular:=j.swing*(1.-away)-preparation*(.105+.22*pump)
    var dive:=maxf(j.pace,0.)
    var slope:=j.gate(s,.83,3.86,13.2,19.65)
    free=j.gate(s,.065,.797,90.08,91.62)
    bank=j.bank*.53+.049*sin(s*1.61)*away
    reach=company
    var rolling:=j.spin<j.ROLL_TIME
    motion=clampf(.067*slope+.074*dive-.064*j.climb,0.,1.)
    touch=smoothstep(.78,.975,j.hello)
    wind=lerpf(.406+.143*sin(t*.77)+.091*sin(t*1.73)+absf(j.angular)*.81,.78+.19*dive+.22*j.wake,away)
    var trim:=away*(1.-.93*j.flourish)*(1.-.72*absf(company))
    var active:=absf(j.pace)>.002 or j.wing_time<1.45
    gain=drift(j,company)*(1.-.69*maxf(absf(j.pace),absf(j.wing)))
    var seated:=moment("perch",angular/.68+.5)
    var opened:=moment("open",angular/.68+.5)
    var leaving:=moment("leave",s if s<3. else clampf((91.83-s)*.65,0.,1.))
    var glide:=moment("glide",.5-.5*cos(t*.447))
    var idle:=moment("idle",.5-.5*cos(t*.449))
    var steering:=moment("bank",.5+bank/1.2)
    var fold:=moment("fold",motion)
    var tuck:=moment("fold",lerpf(motion,.77,j.gate(j.roll_phase,.037,.324,.532,.823)))
    var sweep:=moment("fold",lerpf(motion,.57,j.gate(j.roll_phase,.202,.443,.60,.919)))
    var companion:=moment("catch",.5+.5*company)
    var bow:=moment("bow",touch)
    var gaze:=moment("look",.5+.5*glance)
    var seat_zero:=int(actions.idle[0])*count
    var free_zero:=int(actions.glide[0])*count
    var in_motion:=j.gate(s,.005,.35,91.35,91.91)
    var in_air:=j.gate(s,.78,1.4,88.79,90.36)
    for i in count:
        # Blend local rotations to keep bone lengths and finger arcs intact.
        var q:=sample(seated,i)
        if loose>0.:q=q.slerp(sample(opened,i),loose)
        if in_motion<1.:
            var still:=frames[seat_zero+i].inverse()
            q=q*(still*sample(idle,i))
            if touch>0.:q=q*(still*sample(bow,i))
            if absf(glance)>.005:q=q*(still*sample(gaze,i))
        if in_motion>0.:
            var jump:=sample(leaving,i)
            if in_air>0.:
                var neutral:=frames[free_zero+i].inverse()
                var pose:=sample(glide,i)*(neutral*sample(steering,i))
                if rolling and joints.has(i) and joints[i].x in [2,3,4]:
                    pose=pose*(neutral*sample(tuck if joints[i].y==j.roll_side else sweep,i))
                elif motion>.001:pose=pose*(neutral*sample(fold,i))
                if absf(company)>.001:pose=pose*(neutral*sample(companion,i))
                jump=jump.slerp(pose.normalized(),in_air)
            var mix_pose:=in_motion
            if s>88. and joints.has(i) and joints[i].x in [5,6,8]:mix_pose*=legs
            q=q.slerp(jump.normalized(),mix_pose)
        if i==neck:
            q=Quaternion.from_euler(Vector3(.103+.043*sin(t*.52),.042*cos(t*.49),0.)*(1.-away)*(1.-touch))*q
        if preparation>.001 and joints.has(i):
            var limb:Vector2i=joints[i]
            if limb.x==5:
                # Fold on the way back and lead with the toes going out.
                var extend:=.42*maxf(pump,0.)+.169*minf(pump,0.)
                q=q*Quaternion(Vector3.RIGHT,preparation*(extend+.018+.032*limb.y))
            elif limb.x==6:
                q=q*Quaternion(Vector3.RIGHT,preparation*(.094-.196*pump))
        if gain>.001 and joints.has(i):q=gesture(i,q,t)
        if active and joints.has(i):q=air_gesture(j,i,q,trim)
        if rolling and joints.has(i):q=turn_pose(j,joints[i],q)
        bones.set_bone_pose_rotation(i,q.normalized())
    var action:=maxf(j.flourish,maxf(absf(company),maxf(absf(j.wing),gain)))
    var release:=smoothstep(.24,.96,free)*in_motion
    for h in 2:
        var lift:=smoothstep(.56,.98,touch) if h==1 else 0.
        var reach_out:=.641+.041*sin(1.37*t+PI*h)-.427*action-.084*dive
        extend_arm(h,release*reach_out+.247*lift,release*(.317-.17*action)+.544*lift)
    for pin in pins:pin[0].transform=bones.get_bone_global_pose(pin[1])
    var head:=bones.get_bone_global_pose(neck)
    var draft:=airflow(j)
    locks.transform=head
    locks.material_override.set_shader_parameter("draft",draft)
    locks.material_override.set_shader_parameter("clock",t)
    locks.material_override.set_shader_parameter("air",free)
    locks.material_override.set_shader_parameter("dusk",j.night)
    # Skinning has already moved the body into hip space in native shaders.
    var nape:=Transform3D(head.basis,head.origin+Vector3(0.,0.,-.00681))
    var night:=j.night
    skin_material.set_shader_parameter("left_arm",elbow(0))
    skin_material.set_shader_parameter("right_arm",elbow(1))
    for mat in fabrics:
        mat.set_shader_parameter("meeting",touch)
        mat.set_shader_parameter("weather",Vector4(t,wind,free,1080.))
        mat.set_shader_parameter("draft",draft)
        mat.set_shader_parameter("turning",.22*j.flourish*j.roll_side)
        mat.set_shader_parameter("evening",night)
        mat.set_shader_parameter("nape",Projection(nape))
    var beat:=fmod(t+.14*sin(t*.65),10.7)
    var shut:=minf(absf(beat-3.68),minf(absf(beat-9.3),absf(beat-9.71)))
    var blink:=maxf(.06+.94*(1.-smoothstep(.032,.132,shut)),touch*j.gate(j.still,18.38,19.16,20.5,21.3))
    blink=maxf(blink,j.gate(j.roll_phase,.235,.389,.497,.69))
    var weights:=[blink,(.069+.046*cos(.6*t)+touch*.36+.26*absf(company))*(1.-blink)*(1.-.59*free),(.005+.04*free)*(1.-blink),.11*(1.-blink),.005+.019*free,.063+.051*cos(.83*t)+.22*touch+.09*j.flourish,.07+.07*free]
    for part in face:
        for i in weights.size():part.set_blend_shape_value(i,weights[i])
    pleats.set_blend_shape_value(0,1.-smoothstep(0.,.95,legs))
    enamel.set_shader_parameter("draft",draft)
    enamel.set_shader_parameter("clock",t)
    enamel.set_shader_parameter("air",free)
    enamel.set_shader_parameter("signal_light",float(j.bonds>0))
    enamel.set_shader_parameter("dusk",night)
