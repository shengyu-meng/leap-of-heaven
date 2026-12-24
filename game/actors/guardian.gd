extends Node3D
# Pose controls for the quiet encounter. In ordinary flight vapor.gd drives
# the whole creature from the same path as the stream.
const Course=preload("res://story/course.gd")
var forehead:=Vector3.ZERO
var orientation:=Vector3.ZERO
var size:=1.
var invitation:=0.
var veil:=0.
var contact:=Vector3.ZERO
var tail:=Vector3.ZERO

func animate(j:Course,tip:Vector3,invited:float):
    invitation=invited
    veil=j.gate(j.age,72.94,75.016,82.56,85.28)
    if j.chapter==Course.STARS and j.age>=76.:veil=1.
    visible=veil<1.
    if invitation<=0.:return
    var t:=j.t
    forehead=Vector3(3.,-4.,-37.)
    orientation=Vector3(-.09,-.5,.03)
    size=4.74
    tail=Vector3(18.,-12.,-55.)
    var u:=invitation
    var turn:=smoothstep(.07,.67,u)
    var bow:=turn*(1.-smoothstep(.72,.94,u))
    orientation=orientation.lerp(Vector3(-.077+.028*cos(t*1.34)+.1*bow,-.185+.03*sin(t*.82),.018*sin(t*1.39)),turn)
    # Keep the distant plume full size. Only a small crest of vapour reaches
    # the swing, with its final pose anchored to the moving hand.
    size=lerpf(size,.338,smoothstep(.02,.986,u))
    var nose:=Basis.from_euler(orientation)*Vector3(.012,.035,1.655)*size
    contact=Vector3(.2,.69,-.45).lerp(tip,smoothstep(.8,.964,u))
    forehead=forehead.lerp(contact-nose,1.-pow(1.-u,1.55))-Vector3(.51,1.83,0.)*bow
    tail=tail.lerp(Vector3(4.+.29*cos(t),-2.,-13.),u)
