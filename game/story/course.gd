extends RefCounted
# Heights and the two derivatives are shared with the web route. Only this
# controller advances the clock. The lens, actors and sounds read it.
const Drift=preload("res://afternoon/drift.gd")
const SEATED:=.137
const R:=5.8-SEATED
const ARM:=.56
const LOOSE:=.19
const END:=92.
const WIDTH:=720.
var paths:Dictionary
var t:=0.
var age:=-1.
var swing:=.035
var angular:=.077
var effort:=0.
var hold:=0.
var queue:=-1.
var start_angle:=0.
var start:=Vector4()
# Energy belongs to the pendulum. Effort is the girl's slow preparation,
# not a substitute for the actual speed and angle when her fingers open.
const GRAVITY:=9.81/5.8
const ARC:=.49
var opening:=LOOSE
var first_pull:=0.
var carry:=0.
var sail:=0.
var amplitude:float:
    get:return sqrt(angular*angular/GRAVITY+2.*(1.-cos(swing)))
var ungrip:float:
    get:return smoothstep(0.,opening,queue)
var lateral:=Drift.new()
var vertical:=Drift.new()
var steering:=false
const Pace=preload("res://story/pace.gd")
var impulse:=Pace.new()
var pace:=0.
var stroke_style:=0
var lead_hand:=1.
var stroke_rate:=1.
var journey_number:=0
# The travelling crest can get ahead, but its trail lasts long enough
# to rejoin at cruise. Neither time nor the camera pulls x toward it.
var ahead:=0.
var missed:=0.
var wing_time:=3.
var wing_sign:=0.
var held_wing:=0.
var wing:float:
    get:
        # A short preparation, a power stroke, then a much gentler recovery.
        var phase:=wing_time*stroke_rate
        return wing_sign*(.37*gate(phase,0.,.16,.16,.34)-gate(phase,.16,.46,.53,1.04)+.12*gate(phase,.59,1.,1.07,1.44))
var stroke:float:
    get:return wing_sign*gate(wing_time,.15,.73,.92,1.86)
var crest_age:float:
    get:return age+ahead*gate(age,5.,11.,65.,71.)
var grace:=0.
var off_axis:=0.
var cross_cut:=0.

func flap(direction:float):
    if flying and age>.81 and age<75. and fall==0. and wing_time>=.93:
        # Alternate the leading shoulder at rest, lead into the bank in a turn.
        stroke_style=(stroke_style+1+int(sin(t*4.17+age)>0.))%3
        lead_hand=signf(bank) if absf(bank)>.2 else -lead_hand
        stroke_rate=[1.,.93,1.08][stroke_style]
        wing_sign=signf(direction)
        wing_time=0.

func airborne(dt:float,vertical_key:float,control:float):
    var tap:=signf(vertical_key)
    if tap!=0. and tap!=held_wing:flap(tap)
    held_wing=tap
    wing_time+=dt
    # The vertical arc belongs to the cloud. Hands can trim it only a
    # little, once per tap, and cannot accumulate height by being held.
    var follow:=gate(age,2.,6.4,69.,76.)
    var gust:=current(age).y*follow*lerpf(.39,.99,wake)
    var trim:=1.53*stroke*control*(1.-.59*flourish)
    var goal:=(gust+trim)/6.4
    vertical.step(dt,goal,7.8,6.4,true,10.6)
    climb=lerpf(climb,clampf(vertical.velocity/5.5,-1.,1.),1.-exp(-6.4*dt))

var bank:=0.
var climb:=0.
var wake:=0.
static var crossings:Array=JSON.parse_string(FileAccess.get_file_as_string("res://generated/crossings.json"))
var train_times:=PackedFloat64Array()
const BOW:=2.49
var wash:=preload("res://story/water_trail.gd").new()
var sightseeing:=false # M6 web parity fixture only
var breath:=1.
var fall:=0.
var fade_span:=.62
var sink:=0.
var heave:=0.
var spin:=4.
const ROLL_TIME:=1.62
var roll_side:=1.
var roll_phase:float:
    get:return clampf(spin/ROLL_TIME,0.,1.)
var flourish:float:
    get:return gate(roll_phase,0.,.39,.61,1.)
var twist:float:
    get:
        # Wind up against the turn. Speed builds with the arm sweep, then
        # stays almost constant until the open palms brake the last quarter.
        var u:=roll_phase
        var x:=clampf((u-.104)/.78,0.,1.)
        var wave:=x-sin(TAU*x)/TAU
        var arc:=lerpf(smoothstep(0.,1.,x),wave,.32)
        var lead:=-.102*gate(u,0.,.114,.114,.272)
        var brake:=.067*gate(u,.769,.89,.89,1.)
        return roll_side*(TAU*arc+lead+brake)
var riding:=false
var pulse:=0.
# The pair finishes its arc even if the player immediately finds the wind.
# The positions are derived from this clock so pausing or browsing is safe.
var tern_time:=-1.
var tern_side:=1.
var bird_draft:=0.
var coasting:=0.
var adrift:=0.
var gap:=Vector2.ZERO
var guided_wind:bool:
    get:return chapter>CITY and chapter<HOME
static var banks:=FileAccess.get_file_as_bytes("res://generated/banks.bytes").to_float32_array()
static var shore:=FileAccess.get_file_as_bytes("res://generated/estuary.bytes").to_float32_array()

func channel(d:float)->float:
    if chapter!=ISLES:return 0.
    var i:=clampi(floori(d),0,shore.size()-2)
    return lerpf(shore[i],shore[i+1],clampf(d-i,0.,1.))

var world_x:float:
    get:return x+channel(distance)
var heading:float:
    get:
        # Sight the bend over the same reach as the front of the mist.
        # A tangent just ahead of the girl points into the inside wall.
        var look:=lerpf(11.,32.,gate(age,7.,15.,64.,73.))
        return atan2(channel(distance-2.)-channel(distance+look),look+2.)
var returning:float:
    get:return smoothstep(0.,fade_span,fall)
var capture:=0.

func turn(direction:=0.):
    if flying and age>1.45 and age<84. and spin>=ROLL_TIME+.07 and fall==0.:
        roll_side=signf(direction) if direction!=0. else (-1. if bank<-.15 else 1.)
        spin=0.

# Each departure uses the same pendulum, then takes its own course.
# Heights are measured from the seat. The last world has no sea plane.
const CITY:=0
const SEA:=1
const ISLES:=2
const MIRROR:=3
const STARS:=4
const HOME:=5
const TITLES:=preload("res://story/language.gd").TITLES[0]
const SEA_LEVEL:=-82.
const LAKE_Y:=-98.2
const DEPTHS:=[LAKE_Y,SEA_LEVEL,-92.,-88.,-164.]
const TRAINS:=[Vector2(18.,28.5),Vector2(30.5,41.),Vector2(43.,53.5),Vector2(55.5,66.5)]
const SHOWERS:=[17.,32.,48.,63.]
const TIDES:=[22.,35.,49.,62.]
const STATIONS:=[12.,25.,37.,49.,61.]
# The route counts the completed flight only at touchdown. From the
# cloud saddle onward, the destination is already under the same camera.
const SADDLE:=77.2
var docking:bool:
    get:return chapter<STARS and age>=SADDLE and not sightseeing and fall==0.
var district:int:
    get:return chapter+1 if docking else chapter
var far_bank:bool:
    get:return distance>WIDTH*.5 and not sightseeing
var pass_cloud:float:
    get:return gate(age,72.83,SADDLE-.28,SADDLE+.28,81.43) if chapter<STARS and not sightseeing else 0.
var shade_override:=-1.
var showers_override:=-1.
var chapter:=CITY
var sunrise:=false
const LETTER_TIME:=6.48
var letter_time:=-1.
var letter_side:=-1.
var express:bool:
    get:return chapter==SEA
var water:float:
    get:return DEPTHS[chapter]
# One height for the reflected camera, wake, flight and loss of lift.
# The cloud deck below it has a separate, much deeper fade (waterline).
var flood:float:
    get:
        if chapter==STARS:return 0.
        return gate(age,43.18,55.3,66.78,75.1) if chapter==CITY else 1.
var surface_y:float:
    get:return water-16.8*(1.-flood)
# Cull the volume under the same plane used for the reflection. While
# the first lake appears, raise the clipping plane from below the clouds.
var waterline:float:
    get:
        if chapter==STARS:return -2000.
        if chapter!=CITY:return water
        var amount:=flood
        return LAKE_Y-112.*(1.-amount) if amount>.001 else -2000.
var shelter:=0.
var cleared:=0
var response:=0.
var echoes:=0
# Keep the time in the flight, including while browsing a different scene.
# The renderer may skip frames or show a preview without resetting the echo.
var strike_times:Array[float]=[-5.,-5.,-5.,-5.,-5.]
var moments:Array:
    get:return STATIONS if chapter==STARS else TIDES

# Reflections bloom under low passes. In the observatory, passing in
# the wind sets the next set of stars in motion. Neither is a gate.
func listen(dt:float):
    if chapter!=MIRROR and chapter!=STARS:return
    var resonance:=0.
    if riding and fall==0.:
        var near:=1.-smoothstep(3.3,7.,altitude-water) if chapter==MIRROR else 1.-smoothstep(3.6,8.,gap.length())
        for i in moments.size():
            var glow:float=near*(1.-smoothstep(.48,2.64,absf(age-moments[i])))
            if glow>.52 and strike_times[i]<0.:
                strike_times[i]=age
                echoes|=1<<i
            resonance=maxf(resonance,glow)
    response=lerpf(response,resonance,1.-exp(-dt*(4.8 if resonance>response else 1.68)))

# Each gap in the squall lies on the visible current. Following it lets
# the player bring sunlight back early without a failure or score screen.
func squall(dt:float):
    if chapter!=ISLES:return
    var open:=false
    for i in SHOWERS.size():
        if absf(age-SHOWERS[i])<3.1 and (gap/Vector2(7.75,9.)).length()<1. and riding:
            cleared|=1<<i
            open=true
    shelter=move_toward(shelter,1. if open else 0.,dt*(1.65 if open else .34))

var train_leg:=-1
var train_phase:=0.
var train_light:=0.
var lit_trains:=0

func train_side()->float:
    return float(side)*(1. if train_leg%2==0 else -1.)

func greeting()->float:
    if not express or train_leg<0:return 0.
    return gate(train_phase,.238,.356,.647,.79)*smoothstep(.09,.59,train_light)

# Integral of a smooth velocity ramp. No change of acceleration at
# either join, and no late burst of speed to meet a camera cue.
static func rail_run(u:float)->float:
    if u<=0.:return 0.
    return u*u*u*(2.-u) if u<1. else 2.*u-1.

static func alongside_z(u:float)->float:
    return 25.*rail_run((.405-u)/.405)-31.*rail_run((u-.57)/.46)

func crossing_x(i:int)->float:
    var r:Dictionary=crossings[i]
    var s:float=r.speed*train_times[i]-107.
    if absf(s)<71.:return r.dir*s
    return r.dir*signf(s)*(89.-18.*rail_run((107.-absf(s))/36.))

func alongside(dt:float):
    var k:=-1
    if express:
        # A signal clears when the rider enters the approach. From that
        # point on the carriage moves by its own clock in either direction.
        for i in crossings.size():
            if distance>=crossings[i].d-119.2:train_times[i]+=dt*Pace.CRUISE
        for i in TRAINS.size():
            var span:Vector2=TRAINS[i]
            if age>=span.x and age<span.y:
                k=i
                train_phase=inverse_lerp(span.x,span.y,age)
                break
    if k!=train_leg:
        train_light=0.
        train_leg=k
    if k<0 or fall>0. or not riding:return
    var beside:=smoothstep(2.,6.5,x*train_side())*(1.-smoothstep(3.,7.,absf(gap.y)))
    train_light=minf(1.,train_light+dt*beside*gate(train_phase,.05,.22,.77,.95)*.43)
    if train_light>=1.:lit_trains|=1<<k

# Air currents are fixed in the valley. The rider never shifts the stream.
func current(s:float)->Vector2:
    var a:=smoothstep(4.,12.,s)
    var b:=smoothstep(21.,32.,s)
    var c:=smoothstep(36.,46.,s)
    var d:=smoothstep(50.,61.,s)
    var e:=smoothstep(63.,72.,s)
    if chapter==ISLES:
        # A long first bank gives time to read the wind through the rain.
        # The first change in direction comes *after* the first rain bell.
        var envelope:=gate(s,4.1,11.6,66.,74.)
        var bend:=8.98*cos(maxf(0.,s-25.7)*.175)
        return Vector2(side*bend,2.65*sin(s*.275))*envelope
    if express:
        return Vector2(side*(8.7*a-17.4*smoothstep(25.,34.,s)+17.4*smoothstep(38.,46.,s)-17.4*smoothstep(50.,59.,s)+8.7*e),
            2.9*sin(.38*s)*gate(s,5.,12.,63.,72.))
    if chapter==MIRROR:
        # Give the first reflection time to open before the next bank.
        var flow:=gate(s,4.2,11.72,63.,73.)
        var bend:=9.05*cos(.158*maxf(0.,s-26.7))
        return Vector2(side*bend,3.2*cos(.29*s-.97))*flow
    if chapter==STARS:
        var flow:=gate(s,4.1,11.65,64.,73.)
        var bend:=9.05*cos(.184*maxf(0.,s-26.6))
        return Vector2(side*bend,4.3*sin(.25*s-1.24))*flow
    return Vector2(side*(7.7*a-15.*b+14.7*c-14.9*d+7.5*e),
        3.5*a-6.4*smoothstep(17.,27.,s)+6.7*smoothstep(32.,40.,s)-7.*smoothstep(44.,53.,s)+3.2*e)

func swell(s:float)->float:
    return gate(s,6.25,17.,76.,85.)*(1.48*sin(s*.65)+1.12*cos(s*.39))

func skim(s:float)->float:
    if chapter!=CITY:return 0.
    return 0. if sightseeing else gate(s,46.,55.6,63.2,72.)

func river_pressure(px:float,d:float)->float:
    if chapter!=ISLES:return 1.
    var local:=px-channel(d)
    var i:=clampi(floori(d),0,719)
    var n:=2*i+(1 if local>0. else 0)
    var shore_x:=lerpf(banks[n],banks[n+2],clampf(d-i,0.,1.))
    return smoothstep(-.21,1.302,shore_x-absf(local))

func wind_point(s:float)->Vector3:
    var p:=leg(s)
    var w:=current(s)
    return Vector3(w.x+channel(p.x),p.y+w.y+swell(s),-p.x)

func ride(dt:float,base_height:float)->float:
    spin+=dt
    coasting=coasting+dt if not steering else 0.
    var ridge:=current(age)
    var height:=vertical.position-clampf(sink,-.4,1.25)
    # Downward input cannot bury the rider metres beneath a solid waterline.
    if chapter!=STARS and (chapter!=CITY or skim(age)>.0):
        height=maxf(height,water+1.18-base_height)
    gap=ridge-Vector2(x,height)
    # The first bank allows time to watch the guide. Later the ribbon
    # remains narrower than the distance from its crest to mid-channel.
    # Opening both shoulders on every bend made the centre a permanent lift.
    var archipelago:=chapter==ISLES
    var moonlight:=chapter==MIRROR or chapter==STARS
    var learn:=smoothstep(17.,24.6,age)
    var width:float=[3.58,3.76,4.33,4.29,4.36][chapter]
    var edge_width:=lerpf(5.38 if chapter==CITY else 6.25,width,learn)
    var reach:=Vector2(edge_width,8.25 if moonlight else 7.7)
    var offset:=gap/reach
    var radius:=offset.length()
    # Sweep the *past* and the approaching part of the bend separately.
    # Time along the stream has a broad tolerance, cross-stream distance
    # has a narrow one. The tail is longest with the train and over the city.
    var tail:float=([2.32,2.52,2.03,2.08,2.02][chapter]+.71*ahead+.33)*smoothstep(5.,11.,age)
    var nose:=1.74 if express else 1.58
    for lead in [-tail,nose]:
        var edge:Vector2=(current(age+lead)-ridge)/reach
        var a:=clampf(-offset.dot(edge)/maxf(.00001,edge.length_squared()),0.,1.)
        var r:=(offset+edge*a).length()
        radius=minf(radius,r+.105*a*a)
    off_axis=radius
    cross_cut=gap.x/edge_width
    pulse=maxf(0.,pulse-dt*1.16)
    if age>=68. and fall==0.:
        # The final updraft carries the rider over the city and dissolves.
        riding=age<79.
        radius=0.
    elif riding:
        if radius>1.067 or fall>0.:riding=false
    elif radius<lerpf(1.028 if archipelago or moonlight else .96,.97,learn) and age>=4. and age<68. and fall==0.:
        riding=true
        pulse=1.
    # Hands, buoyancy, sound and loss of lift share a soft edge. Momentum
    # buys a few seconds outside the wind. Only the core replenishes it fast.
    # A short return tap can stop at the outer shoulder (especially at
    # 120 Hz). Soften only the first night bend, within the existing rim.
    var edge_loss:=lerpf(.278 if moonlight else .31,.63,learn)
    capture=1.-edge_loss*smoothstep(.38,1.07,radius) if riding else 0.
    if age>=7. and age<68. and fall==0.:
        var first_drain:=.072 if moonlight else .075 if archipelago or express else .097
        var drain:=lerpf(first_drain,lerpf(.072,.15,smoothstep(1.08,2.76,radius)),learn)
        # Abruptly cutting away from the stream costs lift. Simply
        # trailing the guide or watching the view does not.
        drain*=1.+.52*smoothstep(2.1,6.7,-lateral.velocity*signf(gap.x))*learn
        # Reward turning back into the current without moving the rider.
        # Only velocity towards the visible cloud buys recovery time.
        var inward:=lateral.velocity*signf(gap.x)
        grace=move_toward(grace,1. if inward>1. and not riding else 0.,dt*(5. if inward>1. else 1.7))
        drain*=lerpf(1.,.61,grace)
        drain*=1.-learn*.65*smoothstep(.63,4.2,inward)
        var refill:=lerpf(.51,.193,learn)*smoothstep(.27,1.,capture)
        # A stream crossing under an unmoving rider is brief contact.
        # Refill fully when following its tangent, less on a crosswind.
        var current_speed:=(current(age+.25).x-current(age-.25).x)*2.
        var crosswind:=minf(absf(current_speed),absf(current_speed-lateral.velocity))
        var traversing:=smoothstep(.61,1.86,crosswind)
        refill*=1.-.83*learn*traversing*(1.-.45*smoothstep(.31,2.2,absf(lateral.velocity)))
        # Bank into a side gust to arrest a sink. A full turn gives some
        # time back, an outward or parallel glide still loses lift.
        if not riding:drain-=learn*.185*smoothstep(1.39,6.91,inward)*(1.-smoothstep(2.68,4.3,radius))
        # Turning into the draft of a passing tern buys a little time to
        # cross open water. One finite impulse per flock, earned in metres,
        # not by holding a key or by the wind sweeping past an idle rider.
        if guided_wind and tern_time>.08 and tern_time<3.22 and bird_draft>0. and inward>1.2 and tern_side*gap.x>1.7:
            var air:=minf(bird_draft,dt*inward*.076)
            bird_draft-=air
            breath+=air
        breath=clampf(breath+dt*(refill if riding else -drain*Pace.CRUISE),0.,1.)
        if breath<=0.:
            fall=dt
            fade_span=.62
    elif fall>0.:
        fall+=dt
    missed=missed+dt if not riding and 7.<age and age<67. and fall==0. else 0.
    if guided_wind:
        adrift=adrift+dt if not riding and 7.0<age and age<66. and fall==0. else 0.
        if tern_time>=0.:
            tern_time+=dt
            if tern_time>4.49:tern_time=-1.
        if tern_time<0. and adrift>.83:
            tern_side=signf(gap.x) if absf(gap.x)>.5 else float(side)
            tern_time=0.
            # A quiet glide before the call is a slower, more buoyant
            # eddy. Repeated changes of bank break the bird's trail.
            bird_draft=.31*smoothstep(.65,1.68,coasting)
    if fall>0.:
        riding=false
        sink+=dt*minf(12.,fall*6.)
        return 0.
    var active:=gate(age,4.,6.,68.,73.)
    var depth:=1.-breath
    var target_sink:=active*(-1.44*capture-.89*pulse if riding else .85+2.75*depth)
    if (archipelago or moonlight) and not riding:target_sink*=.62
    if age>=68.:target_sink=-1.44*(1.-smoothstep(72.,79.,age))
    # Critically damped spring, continuous velocity across both edges.
    var rate:=4.35 if target_sink<sink else 2.15
    var delta:=sink-target_sink
    var impulse:=heave+rate*delta
    heave=(heave-rate*impulse*dt)*exp(-rate*dt)
    sink=target_sink+(delta+impulse*dt)*exp(-rate*dt)
    return gate(age,3.,7.,73.,79.)*capture

var together:=0.
var side:=1
var turns:=0
var bonds:=0
var distance:=0.
var altitude:=0.
var x:=0.
var still:=0.
var guest:=0.
var ready:bool:
    get:return hold>=ARM
var flying:bool:
    get:return age>=0.
var busy:bool:
    get:return flying or queue>=0.
var hello:float:
    get:return smoothstep(0.,1.,guest)
var target:float:
    get:return current(age).x if not sightseeing else side*8.15*cos(PI*smoothstep(33.,42.,age))
var rain:float:
    get:
        if showers_override>=0.:return showers_override
        if chapter==SEA and age>72.:
            return lerpf(.52*smoothstep(56.,76.,age),.29,smoothstep(72.,81.,age))
        if chapter==ISLES:
            var band:=.29
            for moment in SHOWERS:band+=.71*(1.-smoothstep(1.,7.,absf(age-moment+1.6)))
            return band*(1.-.96*shelter)*(1.-smoothstep(65.,77.,age))
        if express:return .52*smoothstep(56.,76.,age)
        if chapter>=MIRROR:return 0.
        return gate(age,30.6,36.18,44.7,51.8)*(.846+.153*sin(.598*age))
# The lee of a headland shelters the girl much sooner than it dries
# the stones beneath the outer edge of the shower.
var precipitation:Vector2:
    get:
        var falling:=rain
        if chapter==ISLES:
            var outside:=falling/maxf(.04,1.-.96*shelter)
            return Vector2(outside,maxf(outside,.72*(1.-smoothstep(64.,75.,age))))
        if chapter==CITY:
            return Vector2(falling,maxf(falling,gate(age,31.,37.2,45.6,60.)))
        return Vector2(falling,falling)
var night:float:
    get:
        if shade_override>=0.:return shade_override
        if age>70. and chapter<STARS and not sightseeing:
            var light:float=[.06,.3621,.8,.98][chapter]
            return lerpf(sky_time(),light,smoothstep(70.,82.,age))
        return sky_time()

func sky_time()->float:
    if chapter==SEA:return .06+.21*smoothstep(53.,73.,age)
    if chapter==ISLES:return .22+.49*rain+.56*smoothstep(69.,88.,age)
    if chapter==MIRROR:return .8+.18*smoothstep(5.,58.,age)
    if chapter==STARS:
        var morning:=1.-smoothstep(.2,14.,age) if sunrise else 0.
        return .98-.9*maxf(morning,smoothstep(66.,91.,age))
    var sky:=[0.,.18,.46,.94,.29]
    var base:=lerpf(sky[turns%5],sky[(turns+1)%5],smoothstep(69.,84.,age))
    return maxf(base,.963*gate(age,42.,56.87,66.9,81.03))

func _init(route:Dictionary):
    train_times.resize(crossings.size())
    paths=route

static func gate(s:float,a:float,b:float,c:float,d:float)->float:
    return smoothstep(a,b,s)*(1.-smoothstep(c,d,s))

func cancel():
    hold=0.
    queue=-1.

func release():
    if ready and not busy:
        queue=0.
        # A fast pass through the bottom wants an earlier release. At the
        # crest time stretches just a little as the fingers uncurl.
        opening=LOOSE if sightseeing else lerpf(.176,.094,smoothstep(.02,.58,absf(angular)))
    hold=0.

func reset():
    tern_time=-1.
    ahead=0.
    bird_draft=0.
    coasting=0.
    missed=0.
    off_axis=0.
    cross_cut=0.
    grace=0.
    wing_time=3.
    wing_sign=0.
    held_wing=0.
    adrift=0.
    letter_time=-1.
    sunrise=false
    response=0.
    shelter=0.
    cleared=0
    train_leg=-1
    train_light=0.
    breath=1.
    spin=4.
    fall=0.
    fade_span=.62
    sink=0.
    heave=0.
    capture=0.
    gap=Vector2.ZERO
    pulse=0.
    riding=false
    age=-1.
    still=0.
    guest=0.
    steering=false
    pace=0.
    impulse.reset()
    bank=0.
    wake=0.
    wash.reset()
    train_times.fill(0.)
    together=0.
    x=0.
    climb=0.
    distance=0.
    altitude=0.
    carry=0.
    sail=0.
    lateral.reset()
    vertical.reset()
    cancel()

func launch():
    journey_number+=1
    echoes=0
    strike_times.fill(-5.)
    lit_trains=0
    var speed:=R*angular
    var rise:=R*(1.-cos(swing))
    # Sample the velocity of the actual hip pivot, including its sign.
    # No impulse in either axis at the hand-off.
    start=Vector4(R*sin(swing),SEATED+rise,speed*cos(swing),speed*sin(swing))
    if sightseeing:
        var energy:=sqrt(speed*speed+2.*9.81*rise)
        start.z+=3.47+.63*energy
        start.w+=1.66+.15*energy
    carry=clampf(amplitude/ARC,0.,1.)*(.46+.54*effort)
    sail=smoothstep(.02,.48,swing)
    start_angle=swing
    age=0.
    cancel()

func swing_step(dt:float,held:bool):
    var n:=maxi(1,ceili(dt*120))
    var h:=dt/n
    if held and hold==0.:
        first_pull=1.-smoothstep(.085,.245,amplitude)
    for i in n:
        var torque:=0.
        if sightseeing or (not held and queue<0.):
            var rate:=1.7 if held else (.86 if sightseeing else 1.95)
            effort=lerpf(effort,float(held),1.-exp(-h*rate))
            var desired:=.063+effort*(.235 if sightseeing else .14)
            torque=(desired-amplitude)*1.32*tanh(angular*16.)
        elif held:
            var phase:=hold+i*h
            effort=lerpf(effort,1.,1.-exp(-.89*h))
            # Draw back, then press forward. A swing already underway
            # keeps its own phase even if the button was briefly released.
            var pull:=gate(phase,0.,.19,.24,.69)
            var kick:=gate(phase,.4,.79,.9,1.38)
            var gather:=(-.81-.86*angular-1.24*swing)*pull+.389*kick
            var target:=.073+(ARC-.073)*pow(effort,1.55)
            var push:=(target-amplitude)*2.1*tanh(angular*15.)
            push*=.2+.8*smoothstep(.045,.345,absf(angular))
            torque=first_pull*gather+push*(1.-first_pull*(1.-smoothstep(.62,1.34,phase)))
        angular+=h*(-GRAVITY*sin(swing)+torque)
        swing+=h*angular

func leg(s:float)->Vector2:
    # The guide may sample behind us as the swing lets go. The tangent
    # only belongs to the free flight, never extrapolate it into the seat.
    if not sightseeing:s=maxf(0.,s)
    var a:Array=paths.neutral
    var b:Array=paths.keys[0]
    for key in paths.keys:
        b=key
        if s<=b[0]:break
        a=b
    var h:=maxf(.00001,b[0]-a[0])
    var u:=clampf((s-a[0])/h,0.,1.)
    var w:=u*u*(3.-2.*u)
    var d:float=lerpf(a[1],b[1],w)+h*u*(1.-u)*(a[3]*(1.-u)-b[3]*u)
    var y:float=lerpf(a[2],b[2],w)+h*u*(1.-u)*(a[4]*(1.-u)-b[4]*u)
    if s<8. and sightseeing:
        var arrival:=1.-smoothstep(0.,8.,s)
        var inertia:=s*exp(-s/3.42)
        d+=arrival*(start.x+inertia*(start.z-paths.neutral[3]))
        y+=arrival*(start.y-paths.neutral[2]+inertia*(start.w-paths.neutral[4]))
    elif s<8.:
        # Match both derivatives at release. A return stroke may briefly
        # travel backwards, then the wind opens the arms and catches it.
        # By eight seconds the route and its tangent are exactly shared.
        var blend:=1.-smoothstep(1.1,8.,s)
        var time_x:=lerpf(.96,.32,smoothstep(0.,3.6,-start.z))
        var time_y:=.83
        var vx:=time_x*(1.-exp(-s/time_x))
        var vy:=time_y*(1.-exp(-s/time_y))
        var opening_wind:=1.-exp(-.54*s*s)
        var lift_wind:=1.-exp(-1.34*s*s)
        d+=blend*(start.x+vx*(start.z-paths.neutral[3])+opening_wind*(3.68*carry-.82))
        y+=blend*(start.y-paths.neutral[2]+vy*(start.w-paths.neutral[4])+lift_wind*(.37+1.24*carry+.53*sail))
    # Descend with the current. At the lake the centre of lift is
    # one metre above the surface before buoyancy is applied.
    if chapter!=CITY:
        # Blend on the tangent of the dive, well after the ballistic arc.
        # Heights describe the crest itself, independent of player input.
        var height:=water+2.1+.48*sin(.47*s)
        var fly:=gate(s,13.,20.2,66.,78.4)
        if chapter==ISLES:
            # Skim the millpond, crest the first wooded shoulder, duck
            # under the natural arch, then ride the long thermal out of it.
            var basin:=1.-smoothstep(17.,22.,s)
            height=water+6.+10.*basin+1.67*sin(.53*s-1.)
            # Dip into the still pools between the two thermals.
            height-=4.1*gate(s,17.36,21.6,22.,26.)+6.75*gate(s,35.,39.,40.5,44.)+6.41*gate(s,59.,63.7,66.,70.)
            height+=36.*gate(s,21.2,29.9,30.36,39.83)
            height+=59.*gate(s,39.9,51.7,52.7,65.)
            fly=gate(s,10.,18.,64.,76.)
        elif chapter==MIRROR:
            height=water+1.23+.39*sin(.78*s)+6.4*pow(sin(.237*(s-22.)),4.)
            fly=gate(s,13.,21.,65.,78.)
        elif chapter==STARS:
            height=-91.+19.*cos(.16*(s-34.))+7.*sin(.345*s)
            fly=gate(s,13.,24.,63.,80.)
        if chapter==STARS:
            # The last ascent stays airborne, following the folded starlight.
            # It never aims for the empty seat of the observatory.
            d+=19.*smoothstep(81.,95.,s)
            y+=29.*smoothstep(73.,96.,s)
        return Vector2(d,lerpf(y,height-current(s).y-swell(s),fly))
    var low:=LAKE_Y+.96-current(s).y-swell(s)+.28*sin(s*.86)
    return Vector2(d,lerpf(y,low,skim(s)))

func step(dt:float,held:=false,steer:=Vector2.ZERO,power:=0.,observing:=false,aim:=false)->bool:
    t+=dt
    if letter_time>=0.:
        letter_time+=dt
        if letter_time>LETTER_TIME:letter_time=-1.
    still=still+dt if turns>=4 and bonds>=2 and not held and not busy and not observing else 0.
    var listening:=still>=8. and still<24.5
    guest=clampf(guest+dt*(1./9.5 if listening else (-.1 if still>0. else -1./1.63)),0.,1.)
    if queue>=0. and not sightseeing:
        # Split a frame at the instant of release so the hand-off cannot
        # skip a frame of travel or depend on 30 vs 120 Hz.
        var waiting:=minf(dt,opening-queue)
        swing_step(waiting,false)
        queue+=waiting
        if queue<opening-.000001:return false
        launch()
        dt=maxf(0.,dt-waiting)
        if dt>0.:swing_step(dt,false)
    else:
        swing_step(dt,not busy and held)
        if not busy:hold=hold+dt if held else 0.
        if queue>=0.:
            queue+=dt
            if queue>=LOOSE:launch()
    if not flying:return false
    var control:=gate(age,.27,1.47,76.,85.)
    var pursuit:=gate(age,13.,19.,62.,67.)
    var acceleration:=-1. if power<0. else (1. if held and sightseeing else clampf(power,0.,1.))
    if sightseeing:
        pace=lerpf(pace,acceleration*control,1.-exp(-2.68*dt))
    else:
        pace=impulse.step(dt,acceleration if control>.01 else 0.)*control
    var cruise:=.092*wake
    if not sightseeing:
        # Braking opens a finite gap. The dragon waits at the end of the
        # ribbon. At neutral speed a tailwind closes it without any input.
        var deficit:=clampf(-pace*.83+.28*(1.-wake)*smoothstep(.3,1.5,missed),0.,1.)
        var rate:=.68 if deficit>ahead else .58+1.02*maxf(0.,pace)
        ahead=lerpf(ahead,1.42*deficit,1.-exp(-dt*rate))
        cruise=(.077 if express else .092)*wake+.073*ahead*(1.-absf(pace))

    if not sightseeing:cruise*=1.-smoothstep(67.,72.,age)
    # A long leg over still water and a quickening through the star field.
    var beat:=1.
    if chapter==MIRROR:beat-=.115*gate(age,15.,23.,62.,72.)
    if chapter==STARS:beat+=.077*gate(age,31.,43.,58.,66.)-.14*gate(age,67.,76.,84.,89.)
    # Preserve the swing tangent and match the portal clock at each cut.
    var travel:=1. if sightseeing else lerpf(1.,Pace.CRUISE,gate(age,0.,1.6,89.,92.))
    age+=dt*travel*beat*(1.+(.16 if sightseeing else Pace.RANGE)*pace+cruise)
    var route:=leg(age)
    var width:=lerpf(2.55,11.2,smoothstep(3.32,6.58,age))-4.86*smoothstep(67.43,72.04,age)
    # Let the player lean during launch, with room for both arms
    # between the clock bracket and the bell. The lane then opens.
    if chapter!=CITY:width-=1.49*(1.-smoothstep(2.55,3.89,age))
    width*=1.-smoothstep(76.,85.,age)
    steering=control>0. and (absf(steer.y)>.02 or (absf(steer.x*width-lateral.goal)>.05 if aim else absf(steer.x)>.02))
    x=lateral.step(dt,steer.x,8.4*control,width,aim)
    bank=lerpf(bank,lateral.velocity/8.4,1.-exp(-6.1*dt))
    var lift:=pursuit*(1.-smoothstep(1.71,4.38,absf(x-target)))*(1.-.79*maxf(0.,pace))
    if not sightseeing:
        airborne(dt,steer.y,control)
        lift=ride(dt,route.y+swell(age))
    wake=lerpf(wake,lift,1.-exp(-2.46*dt))
    together+=wake*dt
    if sightseeing:
        vertical.step(dt,steer.y,5.8*control,7.2*gate(age,.7,5.58,73.78,83.66),false,6.65)
        climb=lerpf(climb,vertical.velocity/5.8,1.-exp(-6.7*dt))
    altitude=route.y+vertical.position+gate(age,6.25,17.,76.,85.)*(1.48*sin(age*.65)+1.12*cos(age*.39)+3.6*wake)
    if not sightseeing:altitude=route.y+vertical.position+swell(age)-sink
    if not sightseeing and (skim(age)>0. or chapter!=CITY):
        # Smoothly flatten downward input within a metre of the water.
        var h:=altitude-water-1.18
        altitude=water+1.18+.5*(h+sqrt(h*h+.36))
    if not sightseeing and fall>0. and flood>.0001:
        # The surface can still be rising during the city's rainy passage.
        # A faster fade near water is monotonic even above a falling tide.
        var floor_y:=surface_y
        fade_span=minf(fade_span,lerpf(.32,.62,smoothstep(1.8,7.,altitude-floor_y)))
        altitude=maxf(altitude,floor_y+1.18)
    # Arrive just below the seat, then lift into it. Approaching above
    # the lintel pinched the rear camera against the rider's shoulders.
    # The lintel is behind the approaching flyer before the toes have to
    # clear the plank. Give back the vertical clearance during the glide.
    if docking:altitude-=1.89*gate(age,82.,86.73,87.29,89.47)
    distance=route.x
    if chapter<STARS and not sightseeing:
        var pool:=surface_y
        # The bow wave begins beneath the leading edge of the wing, a
        # little ahead of the hip. It stays on this line after a bank.
        wash.record(world_x,distance+BOW,altitude-pool,t,dt,river_pressure(world_x,distance+BOW))
    alongside(dt)
    squall(dt)
    listen(dt)
    if fall>0.:return false
    if age<END:return false
    turns+=1
    if together>=3.2:
        bonds+=1
        side=-side
    reset()
    sunrise=chapter==STARS
    return true
