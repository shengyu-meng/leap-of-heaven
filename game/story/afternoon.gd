extends "res://afternoon/window.gd"

const Air=preload("res://story/thermal.gd")
var current:=Air.new()
const Pace=preload("res://story/pace.gd")
var breeze:=Pace.new()

func _ready():
    flight_end=Air.SUMMIT
    super._ready()
    # The native view looks over these crests. Supersede the old vertical
    # backdrop, which is only visible from one side in the window study.
    for piece in ["Hills","Distant"]:
        var backdrop:=find_child(piece,true,false)
        if backdrop:backdrop.visible=false

func launch():
    breeze.reset()
    current.reset()
    super.launch()

func rewind():
    breeze.reset()
    current.reset()
    super.rewind()

func advance(dt):
    var from:=s
    super.advance(dt)
    if from<0. or s<=from:return
    var push:=breeze.step(dt,key(KEY_UP,KEY_W)-key(KEY_DOWN,KEY_S))
    pace=lerpf(Pace.CRUISE*(1.+Pace.RANGE*push),1.,smoothstep(37.,41.,from))
    s=minf(flight_end,from+pace*dt)
    current.sample((from+s)*.5,trim,s-from)
    return_side=current.side

func into_the_hills(age:float,loc:Vector3,spin:Vector3)->Transform3D:
    var glide:=smoothstep(18.64,21.87,age)
    var climb:=current.contact
    loc.y+=current.rise
    eye.position.y+=current.rise
    spin.x+=.093*climb
    spin.z+=climb*.044*sin(3.3*age)
    var paper:=Transform3D(Basis.from_euler(spin),loc)
    if glide<=0.:return paper
    var p:=current.flight_point(age,trim)
    var centre:=Air.basin(age)
    var front:=Air.basin(age+.42)-Air.basin(age-.42)
    var angle:=atan2(-front.x,-front.z)
    var slope:=atan2(front.y+current.speed*.84,-front.z)
    var fall:=Air.basin(age+1.7)-centre
    var curve:=atan2(-fall.x,-fall.z)-angle
    var lean:=clampf(curve*1.04-.415*bank.x+.069*sin(age*2.69)+.109*sin(age*1.29),-.754,.754)
    var pitch:=.049+.89*slope+.136*bank.y+.057*climb+.047*sin(2.18*age)
    var rotation:=Basis.from_euler(Vector3(pitch,angle-.307*bank.x,lean))
    # The camera looks down past the trailing edge as a ridge drops
    # away. On the last climb it slips under the plane and looks up.
    var high:=smoothstep(36.84,40.92,age)
    var overlook:=exp(-pow((age-26.8)*.694,2.))+1.07*exp(-pow((age-32.44)*.684,2.))
    var yaw:=angle*.63-.125*bank.x+.124*sin(.571*age)+.13*overlook
    var spring:=.213+.814*overlook-.136*slope-.466*high
    var arm:=Vector3(sin(yaw)*cos(spring),sin(spring),cos(yaw)*cos(spring))*(2.975+.397*overlook)
    arm+=Vector3(-.54*trim.x,-.177*trim.y,0.)
    var focus:=p+Vector3(-.34*trim.x,.326-.061*overlook-.043*trim.y,0.)
    var horizon:=Transform3D(Basis.looking_at(focus-p-arm)*Basis(Vector3.BACK,.058*lean),p+arm)
    eye.transform=eye.transform.interpolate_with(horizon,glide)
    eye.fov=lerpf(eye.fov,52.4+.875*climb+2.52*overlook+1.6*high,glide)
    paper=paper.interpolate_with(Transform3D(rotation,p),glide)
    var portal:=smoothstep(40.16,Air.SUMMIT,age)
    if portal>0.:
        var after:=maxf(-.63,age-Air.SUMMIT)
        var carried:=eye.transform*Air.through(current.side,after,eye.fov)
        paper=paper.interpolate_with(carried,portal)
    return paper
