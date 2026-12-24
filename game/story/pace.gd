extends RefCounted
# A single breath for both directions. Holding a key past the end cannot
# start another stroke, and reversing direction spends the same reserve.
const CRUISE:=.90
const RANGE:=.155
var reserve:=1.
var pressed:=0.
var value:=0.
var direction:=0.

func reset():
    reserve=1.
    pressed=0.
    value=0.
    direction=0.

func step(dt:float,input:float)->float:
    var aim:=0.
    if absf(input)<.01:
        reserve=minf(1.,reserve+dt/2.8)
        pressed=0.
        direction=0.
    else:
        if direction!=signf(input):pressed=0.
        direction=signf(input)
        pressed+=dt
        reserve=maxf(0.,reserve-dt/3.85)
        aim=input*smoothstep(0.,1.22,pressed)*smoothstep(0.,.57,reserve)
    value=lerpf(value,aim,1.-exp(-dt*(3.4 if aim==0. else 4.2)))
    if aim==0. and absf(value)<.001:value=0.
    return value
