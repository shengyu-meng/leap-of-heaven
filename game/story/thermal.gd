extends RefCounted
# Flight time along the town's northbound axis. Every bird, drifting seed,
# camera and lift sample refers to this same curve, in metres. Height won
# on one slope carries into the next valley. The last anabatic flow fills
# the pass, so a low, quiet flight can still get home.
const SUMMIT:=43.32
const EASE:=40.72
const ESCARPMENTS:=[17.2,23.02,28.68,34.12,38.97]
const BREEZES:=[.52,-.618,.664,-.696,.482]
const CLIMB:=[1.82,2.28,2.75,2.63,1.43]
var contact:=0.
var rise:=0.
var wind:=0.
var speed:=0.
var caught:=0
var held:=0.
var flair:=0.
var earned:=[0.,0.,0.,0.,0.]
var side:=-1.

static func ramp(t:float,duration:float)->float:
    # Integral of smoothstep, with a continuous derivative at both ends.
    if t<=0.:return 0.
    if t>=duration:return t-.5*duration
    var a:=t/duration
    return a*a*t*(1.-a*.5)

static func basin(s:float)->Vector3:
    var u:=s-20.
    var distance:=103.7+5.45*u+7.13*ramp(u,6.72)
    var x:=.41+5.36*sin(u*.562)*smoothstep(-.7,4.68,u)+1.46*sin(u*.989)
    var y:=27.58+2.56*u-1.81*ramp(u-.25,3.57)
    y+=6.52*smoothstep(22.43,26.29,s)+11.67*smoothstep(27.55,31.86,s)
    y+=13.69*smoothstep(32.97,37.27,s)+34.68*smoothstep(37.6,44.6,s)
    return Vector3(x,y,-distance)

static func breadth(s:float)->float:
    return lerpf(5.86,8.53,smoothstep(20.,28.,s))

static func centre(s:float)->Vector2:
    var x:float=BREEZES[0]
    for i in range(1,5):
        var start:float=ESCARPMENTS[i-1]+.76
        x=lerpf(x,BREEZES[i],smoothstep(start,ESCARPMENTS[i]-.68,s))
    return Vector2(x+.052*sin(.91*s),.21+.244*sin(1.145*s-1.56))

static func band(s:float)->int:
    var index:=0
    while index<4 and s>.5*(ESCARPMENTS[index]+ESCARPMENTS[index+1]):index+=1
    return index

func reset():
    contact=0.
    wind=0.
    speed=0.
    rise=0.
    flair=0.
    caught=0
    held=0.
    earned.fill(0.)
    side=-1.

func sample(s:float,trim:Vector2,dt:float):
    if s<13. or dt<=0.:return
    var index:=band(s)
    var phase:=absf(s-ESCARPMENTS[index])
    var aim:=centre(s)
    var delta:=(aim-trim)*Vector2(1.,.416)
    var envelope:=1.-smoothstep(.641,2.383,phase)
    var core:=1.-smoothstep(.162,.596,delta.length())
    var contact_now:=envelope*core
    wind=lerpf(wind,envelope,1.-exp(-dt*3.1))
    contact=lerpf(contact,contact_now,1.-exp(-dt*4.72))
    speed=lerpf(speed,CLIMB[index]*contact,1.-exp(-dt*3.04))
    flair=lerpf(flair,contact,1.-exp(-dt*(6.3 if contact>flair else 1.07)))
    rise+=dt*speed
    earned[index]+=dt*speed
    if contact>.448:
        held+=dt
        caught|=1<<index
    # A final hand on the rudder decides which rope receives the letter.
    if s<39.18 and absf(trim.x)>.067:side=signf(trim.x)

func flight_point(s:float,trim:Vector2)->Vector3:
    var p:=basin(s)
    p.x+=breadth(s)*trim.x
    p.y+=rise+2.108*trim.y+.242*sin(s*2.17)+.126*sin(s*.917)
    return p

static func alight(t:float,fov:float)->Transform3D:
    # The last glint from the observatory turns into the plane on the
    # windowsill. The terminal arc straddles the change of camera.
    var f:=tan(deg_to_rad(fov*.5))/tan(deg_to_rad(25.5))
    var p:=Vector3((.041-.21*sin(.836*t))*f,(.031-.103*t)*f,-1.175+.157*t-.153*t*t)
    var angles:=Vector3(.258+.106*sin(t*1.4),.202*cos(t*1.29),.076-.297*sin(1.46*t))
    return Transform3D(Basis.from_euler(angles).scaled(Vector3.ONE*f),p)

# The fold keeps the same angular size, screen position and orientation
# across the two camera projections. No screen copy or whiteout is needed.
static func through(side_x:float,after:float,fov:float)->Transform3D:
    var k:=side_x
    var f:=tan(deg_to_rad(fov*.5))/tan(deg_to_rad(27.))
    var p:=Vector3(k*(.174+.335*after)*f,(-.153+.036*after)*f,-2.14-.561*after)
    var angles:=Vector3(.312-.067*after,-k*(.124+.329*after),k*(.155+.349*after))
    return Transform3D(Basis.from_euler(angles).scaled(Vector3.ONE*f),p)
