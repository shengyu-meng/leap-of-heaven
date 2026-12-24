extends RefCounted
# Store pressure on a stationary, one metre lattice along the water.
# Older crests remain where she flew when she turns, dives or pulls away.
# Index zero is the live footprint. The other knots are fixed in the world.
const COUNT:=24
var knots:=PackedVector4Array()
var wet_until:=-1.
var pressure:=0.
var speed:=0.
var last:=Vector4.ZERO
var live:=false

func _init():
    knots.resize(COUNT)

func reset():
    pressure=0.
    speed=0.
    wet_until=-1.
    live=false
    last=Vector4.ZERO
    knots.fill(Vector4.ZERO)

func record(x:float,d:float,height:float,now:float,dt:float,immersion:=1.):
    var v:=clampf((d+last.y)/dt,0.,19.) if last.z>0. and dt>.00001 else 0.
    speed=lerpf(speed,v,1.-exp(-5.1*dt))
    var force:=immersion*(1.-smoothstep(2.13,7.54,height))*(.67+.33*smoothstep(3.,11.,speed))
    var hit:=Vector4(x,-d,now,force)
    pressure=lerpf(pressure,force,1.-exp(-dt*(11. if force>pressure else 4.6)))
    if force>.0005:wet_until=now+3.43
    if now>wet_until:
        live=false
        pressure=0.
        last=hit
        return
    if not live or d< -last.y or d+last.y>3.:
        live=true
        # A flat, dry patch behind the first point. A teleport, rewind or
        # chapter switch must never draw a cut across the entire water.
        for i in range(1,COUNT):
            knots[i]=Vector4(x,-floorf(d)+i-1,now-(i-1)*.119,0.)
    else:
        for k in range(floori(-last.y)+1,floori(d)+1):
            for i in range(COUNT-1,1,-1):knots[i]=knots[i-1]
            knots[1]=last.lerp(hit,clampf((k+last.y)/maxf(.00001,d+last.y),0.,1.))
    knots[0]=hit
    last=hit
