extends RefCounted
# Matched to src/drift.ts. Input moves the destination. On release the
# two remaining distances decay, keeping the current offset after coasting.
var goal:=0.
var guide:=0.
var position:=0.
var velocity:=0.

func reset(value:=0.):
    goal=value
    guide=value
    position=value
    velocity=0.

func step(dt:float,control:float,speed:float,limit:float,aim:=false,settle:=7.2)->float:
    if dt<=0.:return position
    var n:=maxi(1,ceili(dt*120.))
    var h:=dt/n
    var decay:=exp(-settle*h)
    var rate:=speed*h
    var stick:=clampf(control,-1.,1.)
    for i in n:
        var change:=clampf(stick*limit-goal,-rate,rate) if aim else rate*stick
        goal=clampf(goal+change,-limit,limit)
        var gap:=guide-goal
        position=goal+decay*(position-goal+gap*settle*h)
        guide=goal+gap*decay
    velocity=(guide-position)*settle
    return position
