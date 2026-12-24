extends Node3D
# One folded-paper shape hangs by the laundry and rides thermals over the city.
const Course=preload("res://story/course.gd")
var rnd:=RandomNumberGenerator.new()
var st:=SurfaceTool.new()
var mat:=ShaderMaterial.new()
var porch:MeshInstance3D
var rushes:MeshInstance3D
var flock:Array=[]
const Air=preload("res://story/thermal.gd")
var letter:MeshInstance3D
var delivery:MeshInstance3D
var porch_eye:Camera3D
var fold:=ShaderMaterial.new()
var last_time:=-1.

func triangle(a:Vector3,b:Vector3,c:Vector3,color:Color,flex:=Vector3.ZERO):
    var k:=0
    for pt in [a,b,c]:
        st.set_color(color)
        st.set_uv(Vector2(flex[k],0.))
        st.add_vertex(pt)
        k+=1

func strip(a:Vector3,b:Vector3,wa:Vector3,wb:Vector3,col:Color,u:=0.,v:=0.):
    triangle(a-wa,a+wa,b+wb,col,Vector3(u,u,v))
    triangle(a-wa,b+wb,b-wb,col,Vector3(u,v,v))

func rod(a:Vector3,b:Vector3,r:float,col:Color):
    var axis:=(b-a).normalized()
    var x:=axis.cross(Vector3.UP if absf(axis.y)<.97 else Vector3.RIGHT).normalized()*r
    var y:=axis.cross(x)
    strip(a,b,x,x,col)
    strip(a,b,y,y,col*.72)

func finish(label:String)->MeshInstance3D:
    var node:=MeshInstance3D.new()
    node.mesh=st.commit()
    node.name=label
    node.material_override=mat
    node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    node.extra_cull_margin=4.
    add_child(node)
    st.clear()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    return node

func paper():
    var nose:=Vector3(0.,.015,-.64)
    for side in [-1.,1.]:
        var tail:=Vector3(.055*side,.023,.34)
        var tip:=Vector3(.56*side,.19,.48)
        var seam:=tip.lerp(nose,.22)
        triangle(nose,tail,tip,Color(.97,.83,.59) if side>0. else Color(.51,.64,.71))
        triangle(nose,tail,Vector3(0.,-.14,.36),Color(.37,.23,.19))
        triangle(tip,tail.lerp(tip,.55)+Vector3.UP*.004,seam+Vector3.UP*.004,Color(.91,.11,.04))

func yard():
    var iron:=Color(.078,.056,.041)
    for side in [-1.,1.]:
        for level in [0,1,2]:
            if level==2 and side>0.:continue
            var rail:=4.35 if side>0. else 4.07
            var line:=rail-.39 if level<2 else 4.85
            var base:=Vector3(side*line,2.272-level*3.73,-3.96)
            if side>0.:base+=Vector3(0.,-.54,-.96)
            for end in [0.,-4.6]:
                var hook:Vector3=base+Vector3.BACK*end
                rod(hook,hook+Vector3.RIGHT*side*2.7,.036,iron)
                rod(hook,hook+Vector3(side*1.9,-.71,0.),.023,iron)
            var prev:=base
            for i in range(1,25):
                var u:=i/24.
                var p:=base+Vector3(0.,-.24*sin(PI*u),-4.6*u)
                rod(prev,p,.011,iron)
                prev=p
                if i in ([2,6,14] if level==1 else [2,6,10,14,18]) and (level==1 or (level==0 and side<0.)):
                    var length:=rnd.randf_range(.45,.89) if level==1 else rnd.randf_range(.62,1.16)
                    if level==0 and i in [6,10,14]:length*=.51
                    var dye:Color=[Color(.89,.76,.53),Color(.08,.22,.29),Color(.68,.19,.09),Color(.43,.66,.63),Color(.92,.78,.55)][((i>>2)+level*2+int(side>0.))%5]
                    for fold in 6:
                        var a:=p+Vector3(.045*sin(fold*2.6),0.,-.1*fold)
                        var b:=p+Vector3(.045*sin((fold+1)*2.6),0.,-.1*(fold+1))
                        for k in 5:
                            var h:=k*.2
                            var center:=(a+b)*.5
                            var width:=(b-a)*.5
                            strip(center+Vector3.DOWN*h*length,center+Vector3.DOWN*(h+.2)*length,width,width,dye*(.62+.22*sin(fold*2.1)),h,h+.2)
                    for dz in [.03,.56]:
                        rod(p+Vector3(0.,.05,-dz),p+Vector3(0.,-.075,-dz),.024,Color(.46,.23,.08))
                elif i%5==1 and level!=1:
                    var stop:=p+Vector3.DOWN*rnd.randf_range(.23,.85)
                    rod(p,stop,.006,iron)
                    var charm:=flock[0][0].duplicate() as MeshInstance3D
                    porch_add(charm,stop,i*1.61)
            var ledge:=base+Vector3(side*.1,-2.462,0.)
            # Hand-thrown pots are now part of the woodwork mesh.
            if level<2:continue
            # Stained slats and diagonal braces anchor each ledge to the wall.
            for plank in 18:
                var a:=ledge+Vector3.FORWARD*(plank+.5)*4.6/18.
                var timber:=Color(.21,.109,.067)*rnd.randf_range(.54,1.)
                strip(a,a+Vector3.RIGHT*side*3.4,Vector3.BACK*.125,Vector3.BACK*.125,timber)
            for board in 3:
                var girder:=ledge+Vector3(0.,-.076-.076*board,-2.3)
                strip(girder,girder+Vector3.UP*.076,Vector3.BACK*2.3,Vector3.BACK*2.3,Color(.129,.064,.041))
            for dz in [.0,4.6]:
                var endpost:Vector3=ledge+Vector3.FORWARD*dz
                rod(endpost,endpost+Vector3(side*2.4,-1.14,0.),.061,iron)
                rod(endpost+Vector3.UP*.71,endpost+Vector3(side*2.4,.71,0.),.027,iron)
            for y in [0.,.71]:
                rod(ledge+Vector3.UP*y,ledge+Vector3(0.,y,-4.6),.038,iron)
            for i in 17:
                var a:=ledge+Vector3.FORWARD*i*.2875
                rod(a,a+Vector3.UP*.71,.018,iron)
                if i%4==0:rod(a,a+Vector3.RIGHT*side*2.,.04,iron)

var charms:Array=[]
func porch_add(charm:MeshInstance3D,stop:Vector3,angle:float):
    add_child(charm)
    charm.position=stop
    charm.scale=Vector3.ONE*.34
    charms.append([charm,stop,angle])

func reeds():
    # Clumps follow the turns of the current. Leave gaps to see the reflection.
    for i in 96:
        var z:=rnd.randf_range(-546.,-462.)
        var side:=1. if i%2==0 else -1.
        var x:=-7.45*smoothstep(455.,506.,-z)+side*rnd.randf_range(1.75,7.9)
        for stem in 10:
            var root:=Vector3(x+rnd.randf_range(-.81,.81),Course.LAKE_Y-.07,z+rnd.randf_range(-1.1,1.1))
            var h:=rnd.randf_range(1.15,3.32)
            var tip:=root+Vector3(rnd.randf_range(-.6,.6),h,rnd.randf_range(-.37,.37))
            var reed:=Color(.23,.42,.34)*rnd.randf_range(.45,1.05)
            strip(root,tip,Vector3.RIGHT*.017,Vector3.RIGHT*.007,reed,-.001,-1.)
            for sign_x in [-1.,1.]:
                var a:=root.lerp(tip,.27)
                var b:=a+Vector3(.21*sign_x,.41*h,.1)
                var c:=b+Vector3(.43*sign_x,-.17,.11)
                strip(a,b,Vector3.RIGHT*.012,Vector3(.054,-sign_x*.03,0.),reed,-.27,-.68)
                triangle(b+Vector3(.054,-sign_x*.03,0.),b-Vector3(.054,-sign_x*.03,0.),c,reed,Vector3(-.68,-.68,-.79))
            var plume:=Color(.97,.77,.48)*rnd.randf_range(.55,1.)
            for w in [Vector3.RIGHT,Vector3.BACK]:
                var mid:=tip+Vector3(.045,.21,.02)
                strip(tip,mid,w*.011,w*.028,plume,-1.,-1.08)
                for k in 7:
                    var f:=k/7.
                    var a:=tip+Vector3(.12*f,.39*f,.05*f)
                    var b:Vector3=a+Vector3(.069,.166,0.)+w*(.036+.058*sin(f*PI))*(-1. if k%2 else 1.)
                    strip(a,b,w*.019,w*.001,plume*(.72+.22*f),-1.-.14*f,-1.06-.14*f)
                strip(mid,tip+Vector3(.15,.54,.05),w*.027,w*.002,plume,-1.08,-1.19)

func setup(j:Course):
    rnd.seed=1994
    mat.shader=preload("res://sky/letters.gdshader")
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    paper()
    var first:=finish("Paper wings")
    for start in [10.,22.,34.,43.,62.]:
        for i in 13:
            var unit:=first if flock.is_empty() else first.duplicate() as MeshInstance3D
            if unit!=first:add_child(unit)
            var p:=j.wind_point(start+.25*i)
            p.x*=j.side
            p+=Vector3(rnd.randf_range(-4.,4.),rnd.randf_range(.58,3.84),0.)
            unit.scale=Vector3.ONE*rnd.randf_range(.54,1.04)
            flock.append([unit,p,rnd.randf_range(.0,TAU),0.,start+.25*i,p.y-j.wind_point(start+.25*i).y])
    letter=first.duplicate() as MeshInstance3D
    letter.name="午后的信"
    fold.shader=preload("res://sky/fold.gdshader")
    letter.material_override=fold
    letter.visible=false
    add_child(letter)
    yard()
    rnd.seed=1995
    porch=finish("Drying linen")
    reeds()
    rushes=finish("Silver grass")
    company()
    for i in 2:make_tern()

# The original folded paper has a red corner on each wing. It leaves the
# window, turns beside the chosen rope and points into the opening sky. Read
# the tangent on the same curve so a frame stall cannot reverse its bank.
const AIRMAIL:=[
    Vector3(-.14,1.79,4.1),Vector3(-.41,1.437,3.64),Vector3(-.878,1.428,2.81),
    Vector3(-1.162,1.02,1.786),Vector3(-1.037,.79,.324),Vector3(-1.31,1.12,-1.47),
    Vector3(-.33,1.708,-3.72),Vector3(1.74,1.61,-6.83),Vector3(2.81,1.27,-11.71),
    Vector3(1.14,.67,-19.67),Vector3(-1.72,.19,-38.24),Vector3(-4.,1.6,-72.)]

func borrow(plane:MeshInstance3D,camera:Camera3D):
    delivery=plane
    porch_eye=camera
    letter.mesh=plane.mesh

func airpath(seconds:float)->Vector3:
    var u:=clampf(1.+seconds/.72,1.,AIRMAIL.size()-2.01)
    var i:=floori(u)
    var p:Vector3=AIRMAIL[i]
    return p.cubic_interpolate(AIRMAIL[i+1],AIRMAIL[i-1],AIRMAIL[i+2],u-i)

func doorstep(j:Course):
    var s:=j.letter_time
    var p:=airpath(s)
    var aim:=(airpath(s+.043)-airpath(s-.043)).normalized()
    var bank:=.48*sin(2.62*s+.69)+.17*sin(s*1.27)
    p.x*=-j.letter_side
    aim.x*=-j.letter_side
    var angle:=Basis.looking_at(aim,Vector3.UP)*Basis(Vector3.BACK,-j.letter_side*bank)
    letter.material_override=delivery.material_override
    var size:=1.069*(1.-smoothstep(5.23,Course.LETTER_TIME,s))
    if j.flying:size*=1.-smoothstep(0.,.86,j.age)
    letter.visible=size>.001
    var free:=Transform3D(angle.scaled(Vector3.ONE*maxf(.0001,size)),p)
    if s<1.47:
        var near:=porch_eye.transform*Air.through(j.letter_side,s,porch_eye.fov)
        free=near.interpolate_with(free,smoothstep(.41,1.47,s))
    letter.transform=free

func homeward(j:Course,girl:Vector3):
    if j.chapter==Course.CITY and j.letter_time>=0.:
        doorstep(j)
        return
    var s:=j.age
    letter.visible=j.chapter==Course.STARS and s>57.
    if not letter.visible:return
    letter.material_override=fold
    # An air mail flight from beyond the edge. Start far enough out for
    # wide lenses; the plane is already unfolded by the time it enters.
    var turn:=smoothstep(57.,66.4,s)
    var leave:=smoothstep(77.6,85.3,s)
    var k:=float(j.side)
    var drift:=.48*sin(.94*s)
    var offset:=Vector3(k*(1.87+drift),.76+.38*sin(1.13*s),-1.22-.47*cos(s*.71))
    offset+=Vector3(-2.54*k,.54,-4.13)*leave
    var approach:=Vector3(k*(29.+1.4*sin(s)),2.85+.83*cos(s),-4.6)
    # Spend the longer, slower part of the glide inside the frame.
    var p:=girl+approach.lerp(offset,1.-(1.-turn)*(1.-turn))
    p.y+=sin(turn*PI)*.77
    var flying:=Quaternion.from_euler(Vector3(.15+.171*sin(s*.76)+.52*leave,
        .361*k*cos(s*.693)+.61*leave*k+.88*k*(1.-turn),-.413*k*sin(s*1.26)-.29*k*sin(turn*PI)))
    var r:=2.304*lerpf(.58,1.,turn)*smoothstep(57.,58.3,s)
    var flight:=Transform3D(Basis(flying).scaled(Vector3.ONE*maxf(.0001,r)),p)
    if s>83.:
        var near:=porch_eye.transform*Air.alight(s-Course.END,porch_eye.fov)
        flight=flight.interpolate_with(near,smoothstep(83.,89.47,s))
    letter.transform=flight
    fold.set_shader_parameter("gold",1.-smoothstep(60.,65.,s))
    var arrival:=smoothstep(82.,89.,s)
    fold.set_shader_parameter("dawn",lerpf(1.-j.night,1.,arrival))
    fold.set_shader_parameter("arrival",arrival)

func update(j:Course,girl:Vector3):
    homeward(j,girl)
    returning_birds(j)
    var t:=j.t
    var dt:=clampf(t-last_time,0.,.2)
    last_time=t
    mat.set_shader_parameter("clock",t)
    mat.set_shader_parameter("night",j.night)
    mat.set_shader_parameter("rider",girl)
    mat.set_shader_parameter("side",float(j.side))
    rushes.visible=j.chapter==Course.CITY and j.age>44. and j.age<74.
    porch.position.z=-720. if j.distance>360. else 0.
    porch.visible=j.chapter==Course.CITY and not j.far_bank and absf(girl.z-porch.position.z)<89.
    visit(j,girl)
    for row in charms:
        var bird:MeshInstance3D=row[0]
        bird.visible=porch.visible
        bird.position=row[1]+porch.position
        bird.rotation=Vector3(.13*sin(t+row[2]),row[2]+.53*sin(t*.83+row[2]),.22*sin(t*1.43))
    for row in flock:
        var unit:MeshInstance3D=row[0]
        var p:Vector3=row[1]
        p.x*=j.side
        var papers:bool=j.chapter==Course.CITY or (j.express and (row[4]<14. or row[4]>61.))
        unit.visible=papers and absf(girl.z-p.z)<87.
        if not unit.visible:
            row[3]=0.
            continue
        if j.express:p.y=j.wind_point(row[4]).y+row[5]
        var phase:float=row[2]+t*.86
        p+=Vector3(.92*sin(phase),.68*cos(phase*1.26),1.4*cos(phase))
        var lift:=1.-smoothstep(.66,5.8,p.distance_to(girl))
        var response:=lerpf(row[3],lift,1.-exp(-dt*(8. if lift>row[3] else 1.32)))
        row[3]=response
        var outward:=tanh((p.x-girl.x)*1.6)
        unit.position=p+Vector3(outward*2.42,1.58,-3.76)*response
        unit.rotation=Vector3(.12+.22*sin(phase)+.48*response,.39*cos(phase)-.74*response*outward,.32*sin(phase*1.57)-.77*response*outward)

var visitors:Array=[]

func company():
    var ink:=Color(.025,.05,.093)
    var cream:=Color(.98,.79,.46)
    for i in 5:
        var root:=Node3D.new()
        add_child(root)
        var wings:Array=[]
        for side in [-1.,1.]:
            var a:=Vector3(0.,0.,-.19)
            var b:=Vector3(0.,0.,.14)
            var elbow:=Vector3(.34*side,.073,-.14)
            var tip:=Vector3(.78*side,.02,.22)
            triangle(a,elbow,b,ink)
            triangle(elbow,tip,b,Color(.051,.09,.16))
            triangle(b,elbow.lerp(tip,.65),Vector3(.33*side,.014,.16),ink)
            var wing:=finish("Wing")
            wing.reparent(root,false)
            wings.append(wing)
        rod(Vector3(0.,0.,-.25),Vector3(0.,0.,.21),.066,ink)
        for side in [-1.,1.]:
            triangle(Vector3(.08*side,0.,.06),Vector3(.172*side,0.,.47),Vector3.ZERO,ink)
        rod(Vector3(0.,0.,-.28),Vector3(0.,0.,-.195),.054,Color(.71,.12,.036))
        finish("Body").reparent(root,false)
        visitors.append([root,wings])
    for side in [-1.,1.]:
        var tip:=Vector3(side*.93,0.,0.)
        var top:=Vector3(0.,1.09,0.)
        var belly:=Vector3(0.,0.,.18)
        var end:=Vector3(0.,-1.25,0.)
        triangle(top,tip,belly,Color(.95,.11,.04))
        triangle(tip,belly,end,cream)
        rod(tip,belly,.014,ink)
        rod(top,end,.014,ink)
        var prev:=end
        for k in range(1,17):
            var p:=end+Vector3(.21*sin(.56*k)+side*.026*k,-k*.222,.018*k*k)
            strip(prev,p,Vector3.RIGHT*.045,Vector3.RIGHT*.042,Color(.93,.09,.025) if k%4 else cream,(k-1)*.088,k*.088)
            prev=p
    var kite:=finish("Red kite")
    visitors.append([kite,[]])

func visit(j:Course,girl:Vector3):
    for i in visitors.size():
        var node:Node3D=visitors[i][0]
        var kite:=i==5
        var s:=j.age
        var start:=26. if kite else (49. if i>=3 else 12.)+i*.62
        var u:=(s-start)/(10. if kite else 13.)
        var welcome:=j.chapter==Course.CITY or j.express or (j.chapter==Course.ISLES and not kite)
        node.visible=welcome and u>0. and u<1.
        if not node.visible:continue
        var t:=j.t+i*2.39
        var side:=float(j.side)*(1. if i%2 else -1.)
        var arrive:=1.-smoothstep(0.,.33,u)
        var leave:=smoothstep(.65,1.,u)
        var spread:=arrive+leave
        var p:=j.wind_point(s)
        # The dark swifts stay on the wind when the rider drifts away.
        # This keeps a second flock from misleading her in the opposite direction.
        var share:=smoothstep(.02,.69,j.wake) if j.guided_wind else 1.
        var gap:=p.lerp(girl,.78*share)
        if kite:
            node.position=j.wind_point(s+1.6)+Vector3(side*(3.8+1.2*sin(.89*t)),2.7+.83*sin(t),-21.*arrive+24.*leave)
            node.rotation=Vector3(-.38,.36*cos(t*.7),.4*sin(.83*t))
        else:
            var radius:=(2.13+i*.31)*(.48+.52*share)
            node.position=gap+Vector3(side*(radius+.45*sin(t)+spread*9.),.56+.47*sin(t*1.67)+spread*4.,-1.6-.64*cos(t)-arrive*12.-leave*23.)
            node.rotation=Vector3(.12*cos(t),side*(.59*arrive-.52*leave),.23*sin(t))
            var flap:=.09+.68*sin(13.*t)*smoothstep(-.55,.49,sin(t*2.2))
            visitors[i][1][0].rotation.z=-flap
            visitors[i][1][1].rotation.z=flap
        node.scale=Vector3.ONE*j.gate(u,0.,.15,.85,1.)*(.72 if not kite else 1.)


# White terns share the current with the rider. The dark primaries,
# forked tails and red bills distinguish them from the resident swifts.
var terns:Array[Node3D]=[]

func make_tern():
    var root:=Node3D.new()
    add_child(root)
    root.name="Tern"+str(terns.size())
    root.visible=false
    terns.append(root)
    var pearl:=Color(1.58,1.66,1.68)
    var silver:=Color(.69,.84,.93)
    var ink:=Color(.023,.055,.118)
    for side in [-1.,1.]:
        var chest:=Vector3(0.,.016,-.117)
        var hip:=Vector3(0.,0.,.108)
        var tip:=Vector3(side*.723,.05,.155)
        var wrist:=Vector3(side*.349,.123,-.183)
        var elbow:=Vector3(side*.306,.068,.053)
        var pin:=wrist.lerp(tip,.79)
        triangle(chest,hip,wrist,pearl)
        triangle(hip,elbow,wrist,silver)
        triangle(wrist,elbow,pin,pearl)
        triangle(elbow,tip,pin,ink)
        for i in 4:
            var a:=elbow.lerp(tip,.15*i)
            var b:=elbow.lerp(tip,.15*i+.14)
            triangle(a,b,b+Vector3(.096*side,-.018,.076),silver if i<2 else ink)
        finish("Pinion").reparent(root,false)
    for side in [-1.,1.]:
        var spine:=Vector3(0.,.069,-.045)
        var keel:=Vector3(0.,-.06,-.039)
        var flank:=Vector3(.082*side,0.,-.06)
        for end in [Vector3(0.,.039,-.264),Vector3(0.,0.,.218)]:
            triangle(flank,spine,end,pearl)
            triangle(keel,flank,end,silver)
        triangle(Vector3.ZERO,Vector3(.077*side,.026,.106),Vector3(.146*side,.042,.383),pearl)
    rod(Vector3(0.,.054,-.236),Vector3(0.,.047,-.132),.043,ink)
    rod(Vector3(0.,.04,-.316),Vector3(0.,.048,-.236),.018,Color(1.,.154,.04))
    finish("Forked tail").reparent(root,false)

func returning_birds(j:Course):
    for i in terns.size():
        var bird:=terns[i]
        var s:=j.tern_time-i*.56
        bird.visible=j.guided_wind and j.flying and j.tern_time>=0. and s>0. and s<3.84
        if not bird.visible:continue
        var side:=j.tern_side
        var arc:=smoothstep(.31,2.69,s)
        var ahead:=smoothstep(.01,3.84,s)
        # Position relative to the shore rather than the camera. A close
        # follower sees the birds bank back into the *physical* lift path.
        var from:=Vector3(j.world_x+side*(1.64+.41*i),j.altitude+.23+.28*i,-j.distance+.65)
        var at:=j.age+.43+2.62*ahead
        var path:=j.wind_point(at)
        var here:=from.lerp(path,arc)
        here.z=lerpf(from.z,path.z,smoothstep(0.,1.64,s))
        here.y+=sin(PI*arc)*1.08+.23*sin(s*3.6+i)+.63*arc
        here.y=maxf(here.y,j.water+.89)
        var bank:=.37*sin(PI*2.*arc)*side
        var heading:=j.heading-atan2(path.x-from.x,8.)*j.gate(s,.09,.83,1.78,2.74)
        bird.position=here
        bird.rotation=Vector3(.117*sin(s*3.91+i),heading,-bank)
        bird.scale=Vector3.ONE*(.99-.15*i)*j.gate(s,0.,.38,2.91,3.84)
        var lift:=.134+.147*sin(4.13*s)+.814*sin(s*16.83+i)*j.gate(s,0.,.31,.91,1.48)
        lift+=.49*sin(s*14.2)*j.gate(s,2.07,2.45,2.71,3.27)
        bird.get_child(0).rotation.z=-lift
        bird.get_child(1).rotation.z=lift
