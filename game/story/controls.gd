extends RefCounted
# Mouse owns the camera. Only the keyboard moves the pilot.
const Course=preload("res://story/course.gd")
const Lens=preload("res://story/lens.gd")
var down:Dictionary={}
var origin:=Vector2.ZERO
var last:=Vector2.ZERO
var pressed:=false
var dragging:=false
var held:bool:
    get:return down.has(KEY_SPACE) or (pressed and not dragging)

func clear():
    down.clear()
    lift()

func lift():
    pressed=false
    dragging=false

func release(j:Course):
    if not held and not j.busy:j.release()

func accept(e:InputEvent,j:Course,lens:Lens,size:Vector2):
    if e is InputEventKey:
        if e.pressed:
            if not e.echo:
                if e.keycode==KEY_SPACE:j.turn(key(KEY_D,KEY_RIGHT)-key(KEY_A,KEY_LEFT))
                if e.keycode in [KEY_Q,KEY_E] and not down.has(e.keycode):
                    j.flap(1. if e.keycode==KEY_Q else -1.)
                down[e.keycode]=true
        elif down.erase(e.keycode) and e.keycode==KEY_SPACE:release(j)
    if e is InputEventMouseButton:
        if e.button_index==MOUSE_BUTTON_LEFT:
            if e.pressed:
                if j.queue>=0.:return
                pressed=true
                origin=e.position
                last=origin
            elif pressed:
                var can_release:bool=not (dragging or e.canceled)
                lift()
                if can_release:release(j)
                elif not down.has(KEY_SPACE):j.cancel()
        if e.pressed:
            if e.button_index==MOUSE_BUTTON_RIGHT:lens.reset_look()
            if e.button_index==MOUSE_BUTTON_WHEEL_DOWN:lens.zoom(1.12,j.flying)
            if e.button_index==MOUSE_BUTTON_WHEEL_UP:lens.zoom(1./1.12,j.flying)
    if e is InputEventMouseMotion and pressed:
        if e.position.distance_to(origin)>8.:dragging=true
        if dragging:lens.orbit((e.position-last)/size)
        last=e.position

func key(a:int,b:int)->float:
    return float(down.has(a) or down.has(b))

func step(dt:float,j:Course,lens:Lens)->bool:
    var stick:=Vector2(key(KEY_D,KEY_RIGHT)-key(KEY_A,KEY_LEFT),0.)
    var pace:=key(KEY_W,KEY_UP)-key(KEY_S,KEY_DOWN)
    var arrived:=j.step(dt,held and not j.busy,stick,pace,dragging or lens.near_view)
    lens.step(j,dt)
    return arrived
