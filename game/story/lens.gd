extends Camera3D
const Course=preload("res://story/course.gd")
const Pilot=preload("res://actors/pilot.gd")
const Guardian=preload("res://actors/guardian.gd")
var yaw:=0.
var pitch:=0.
var radius:=5.72
var close:=false
var pan:=0.
var tilt:=0.
var zoomed:=5.72
var dolly:=0.
var quiet:=10.
var aside:=0.
var pairing:=0.
var shoulder:=1.
var room:=1.
var profile:=0.
var view:=Vector2.ZERO
var intended:=Vector2.ZERO
var near_view:bool:
    get:return radius<4.85 or cos(yaw)<.91 or absf(pitch)>.2

func zoom(factor:float,air:bool):
    radius=clampf(radius*factor,2.1 if air else 1.04,9.3 if air else 6.62)

func reset_look():
    close=false
    yaw=0.
    pitch=0.
    radius=5.72
    intended=Vector2.ZERO

func recenter():
    reset_look()
    quiet=10.
    aside=0.
    pairing=0.
    room=1.
    dolly=0.
    pan=0.
    tilt=0.
    view=Vector2.ZERO
    zoomed=radius
    profile=0.

func toggle(j:Course):
    if j.flying:
        if j.age>=8.4 and j.age<67.:close=not close
    elif not j.busy:
        if near_view:reset_look()
        else:
            radius=1.17
            yaw=2.55
            pitch=-.085

func orbit(motion:Vector2):
    yaw=wrapf(yaw-TAU*motion.x,-PI,PI)
    pitch=clampf(pitch+motion.y*2.7,-.26,.61)

func encounter(j:Course)->float:
    var s:=j.age
    return j.gate(s,21.8,28.2,31.2,35.7)+j.gate(s,48.,53.,57.,62.)

func lamps(j:Course)->float:
    var s:=j.age
    var flank:=float(j.side)*(1. if s<38. else -1.)
    return smoothstep(1.3,7.2,-flank*j.x)*j.gate(s,11.2,15.6,67.,71.)*(1.-j.gate(s,32.7,37.,39.5,43.))

func step(j:Course,dt:float):
    var rate:=6.58 if j.busy or j.hold>.22 else (4.8 if absf(radius-zoomed)>.15 else 10.4)
    var a:=1.-exp(-10.4*dt)
    pan=wrapf(lerp_angle(pan,yaw,a),-PI,PI)
    tilt=lerpf(tilt,pitch,a)
    zoomed=lerpf(zoomed,radius,1.-exp(-rate*dt))
    view=view.lerp(intended,1.-exp(-3.21*dt))
    profile=lerpf(profile,smoothstep(.89,1.,j.hello),1.-exp(-.92*dt))
    if not j.flying or j.age>67.:close=false
    dolly=lerpf(dolly,float(close)*smoothstep(14.,19.,j.age),1.-exp(-3.06*dt))
    # Prevent a dragon reveal from undoing a player's turn on screen.
    if not j.flying:
        quiet=10.
        shoulder=float(j.side)
        aside=0.
        pairing=0.
        room=1.
        return
    quiet=0. if j.steering else quiet+dt
    var allow:=smoothstep(2.35,5.25,quiet)
    room=lerpf(room,allow,1.-exp(-2.72*dt))
    var flank:=float(j.side)*(1. if j.age<38. else -1.)
    var desired:=flank*encounter(j)*(1.-.87*lamps(j)) if j.sightseeing else 0.
    var pair:=desired*smoothstep(1.17,6.93,flank*j.x)
    var speed:=.34*allow*dt
    var blend:=1.-exp(-4.6*dt)
    aside+=clampf((desired-aside)*blend,-speed,speed)
    pairing+=clampf((pair-pairing)*blend,-speed,speed)
    shoulder+=clampf((j.target/8.15-shoulder)*blend,-1.8*speed,1.8*speed)

# Restrict the camera arm, never the saved orbit or the steering.
# The gate has a crossbeam at 6.6 and balconies on both sides.
static func clear_gate(eye:Vector3,body:Vector3,chapter:=Course.CITY)->Vector3:
    var z:=absf(wrapf(body.z,-360.,360.))
    if z>=49. and chapter==Course.CITY:return eye
    var margin:=smoothstep(9.,30.,z)
    var span:=3.58+2.24*margin
    var ceiling:=5.12
    var loosen:=smoothstep(31.,49.,z)
    if chapter!=Course.CITY:
        # The reach is measured from the rider. Let the arm slide in
        # past hanging signs, eaves and the side of the passing train.
        var hall:float=[3.58,2.09,2.28,3.09,2.28][chapter]
        var valley:float=[5.82,12.54,12.93,12.68,16.03][chapter]
        var headroom:float=[5.12,3.07,3.26,3.69,4.37][chapter]
        var lane:=smoothstep(22.,39.,z) if chapter==Course.ISLES else smoothstep(16.,34.,z)
        span=lerpf(hall,valley,lane)
        ceiling=lerpf(headroom,11.,lane)
        loosen=0.
    var arm:=eye-body
    var reach:=1.
    for axis in [Vector3.RIGHT,Vector3.LEFT,Vector3.UP]:
        var outward:=arm.dot(axis)
        if outward<=.001:continue
        var bound:=ceiling if axis==Vector3.UP else span
        var limit:=maxf(.1,bound-body.dot(axis))
        if outward>limit*.82:
            var excess:=outward-limit*.82
            reach=minf(reach,(limit*.82+limit*.18*tanh(excess/(limit*.18)))/outward)
    return body+arm*lerpf(reach,1.,loosen)

func frame(j:Course,board:Node3D,girl:Pilot,keeper:Guardian,preview:=false):
    var t:=j.t
    var s:=j.age
    var roll:=j.bank
    var wake:=j.wake
    var home:=-Course.WIDTH if j.distance>360. and not j.docking else 0.
    board.visible=not j.far_bank or j.docking
    var rising:=j.chapter==Course.STARS and s>=77.
    var travel:=5.8*sin(j.swing)
    var lift:=5.8*(1.-cos(j.swing))
    board.position=Vector3(0.,5.8,home)
    board.rotation.x=j.swing
    girl.position=board.transform*Vector3(0.,-Course.R,0.)
    # Push off during the opening of the fingers. Give the bent rear hem
    # room to unfold even near the highest forward angle.
    var push:=.024*(1.-smoothstep(.025,.44,s)) if j.flying else .024*j.ungrip
    if not j.sightseeing:
        # Knees rise as the fingers open. Keep the hip just clear until
        # both the shoe and the trailing pleats have passed the plank.
        push+=.031*(1.-smoothstep(.22,.69,s) if j.flying else j.ungrip)
        push+=.107*j.gate(s,.0,.29,.29,.89)
    girl.position+=board.basis.y*push
    girl.rotation=Vector3(j.swing,0.,0.)
    var glimpse:=0. if preview else 1.-smoothstep(1.18,5.72,zoomed)
    var x:=view.x+.093*sin(.34*t)
    var y:=view.y+.09*sin(.43*t)
    var hello:=j.hello*smoothstep(3.4,5.1,zoomed)*smoothstep(.42,.94,cos(pan))
    var approach:=smoothstep(.42,1.,hello)
    var profile_weight:=profile*approach
    var gather:=j.effort*(1.-approach)*(1.-glimpse)
    var r:=lerpf(zoomed*(1.-.104*j.effort),2.16,approach)-.51*profile_weight
    var elevation:=.154+tilt+.018*y-.093*approach
    var swivel:=pan+.088*x*(1.-approach)+approach*(1.02+.034*sin(t*.63))+.841*profile_weight
    if preview:
        r=5.91
        elevation=.169+.013*sin(.413*t)
        swivel=.049*sin(t*.25)
    var focus:=Vector3(0.,lerpf(1.36,.606,glimpse)+lift*.82,home-travel)
    var eye:=focus+Vector3(sin(swivel)*cos(elevation),sin(elevation),cos(swivel)*cos(elevation))*r
    eye.z+=(.153+.211*gather)*travel*(1.-glimpse)
    eye.y-=.32*lift*gather
    focus=focus.lerp(Vector3(.27,.88+lift,-travel-.47),approach)
    focus=focus.lerp(Vector3(.101,.69+lift,-travel-.63),profile_weight)
    eye.y-=.436*approach+.195*profile_weight
    var field:=50.-glimpse*13.-6.*profile_weight-2.35*gather
    var away:=1. if rising else j.gate(s,.06,1.53,87.8,90.67)
    var slope:=j.gate(s,.83,3.86,13.2,19.65)
    var coast:=j.gate(s,1.5,5.4,66.,75.)
    var hills:=j.gate(s,9.,17.3,72.,81.) if j.chapter==Course.ISLES else 0.
    var incline:=0.
    if hills>0.:
        var vector:Vector3=j.wind_point(s+2.1)-j.wind_point(s-.9)
        incline=clampf(vector.y/maxf(3.,-vector.z),-.85,.86)*hills
    var rise:=j.gate(s,66.,74.,81.8,86.6)
    var flank:=float(j.side)*(1. if s<38. else -1.)
    var company:=0.
    if j.flying:
        var turn:=j.gate(s,8.3,14.1,67.,81.)
        var over:=j.gate(s,31.9,36.25,38.37,43.7)*(.67+.33*room)
        var lights:=lamps(j)
        var release:=1.-smoothstep(62.6,70.8,s)
        var seeing:=aside*release
        company=flank*wake*(j.gate(s,22.9,26.4,30.2,34.1)+j.gate(s,49.1,52.5,56.2,60.6))*(1.-maxf(0.,j.pace))
        var reply:=j.greeting()
        if reply>0.:
            company=lerpf(company,j.train_side()*(.69+.13*sin(j.t*8.52)),reply)
        company*=1.-j.flourish
        var p:=Vector3(j.world_x,j.altitude,-j.distance)
        if j.docking:p.z+=Course.WIDTH
        if not rising:p.z=lerpf(p.z,girl.position.z,smoothstep(88.1,90.38,s))
        var sit:=0. if rising else j.gate(s,89.1,90.45,90.75,91.87)
        p+=board.basis*Vector3(0.,.143,-.147)*sit+board.basis.y*push
        girl.position=p if rising else girl.position.lerp(p,1.-smoothstep(89.9,91.88,s))
        var bank:=roll*.53+.049*sin(s*1.61)*away
        if rising:rise=maxf(rise,smoothstep(77.,82.,s))
        var lean:=-1.16-.277*slope-.109*maxf(0.,j.pace)+.45*rise+.263*j.climb
        if not j.sightseeing:
            lean+=.13*j.wake-.095*clampf(j.heave,-1.4,1.5)
            lean+=incline*.286
            lean+=(.21*j.sail-.14*j.carry)*j.gate(s,0.,.9,1.24,2.88)
        var q:=Basis.from_euler(Vector3(lean,-roll*.34,-bank),EULER_ORDER_YZX).get_rotation_quaternion()
        if s<2.:
            # Let the back continue the arc before levelling into the wind.
            var arc_speed:=(j.start.z*cos(j.start_angle)+j.start.w*sin(j.start_angle))/Course.R
            girl.quaternion=Quaternion(Vector3.RIGHT,j.start_angle+(.26*s*exp(-2.*s))*arc_speed)
        girl.quaternion=girl.quaternion.slerp(q,away)
        var arc:=Vector3.ZERO
        if j.spin<j.ROLL_TIME:
            # Her local Y axis runs along the spine. Re-aiming a world-space
            # axis at every frame made her legs orbit her hips through turns.
            var u:=j.roll_phase
            var rise_in_turn:=j.gate(u,0.,.415,.49,.991)
            var travel_side:=j.gate(u,.057,.61,.61,1.)
            var nod:=j.gate(u,.015,.235,.284,.53)-.63*j.gate(u,.53,.76,.793,1.)
            var room_x:=1.-.78*smoothstep(8.9,11.2,j.roll_side*j.x)
            arc=Vector3(j.roll_side*(.62*room_x*travel_side-.077*j.gate(u,0.,.13,.13,.34)),.387*rise_in_turn,0.)
            girl.position+=arc
            girl.basis=girl.basis*Basis(Vector3.FORWARD,.193*j.roll_side*nod)*Basis(Vector3.RIGHT,-.197*j.flourish+.107*nod)*Basis(Vector3.UP,j.twist)
        var up:=1.67+1.03*slope-.596*rise+.36*wake+.122*sin(1.8*s)-.34*j.climb
        var behind:=5.3+.19*slope+.51*j.pace-1.05*absf(seeing)
        var offset:=Vector3(-roll*.54+turn*(.054+.366*room)*sin(s*.41)-seeing*3.52,up,behind)
        var aim:=Vector3(.44*roll+seeing*1.67,.31-.24*slope+1.19*rise+.186*absf(seeing)+.36*j.climb,-.86-2.4*coast)
        offset*=1.-.453*dolly
        offset.x-=.41*dolly*shoulder
        offset.y+=.207*dolly
        aim*=1.-.727*dolly
        aim.y-=(.351-.171*absf(seeing))*dolly
        offset.y-=.64*over*(1.-.42*dolly)
        aim.y+=1.67*over*(1.-.52*dolly)+.22*absf(seeing)
        aim.x+=shoulder*.529*turn*(1.-absf(seeing))*(1.-lights)*(.34+.66*room)
        var pair:=dolly*absf(pairing)*release
        var bearing:=signf(pairing)
        offset.x+=bearing*pair*2.81
        offset.z+=.593*pair
        offset.y-=.223*pair
        aim.x+=.866*pair*bearing
        aim.y+=.687*pair
        if not j.sightseeing:
            # Stay over the shoulders even during ascent, zoom and banking.
            offset.y=maxf(offset.y,offset.z*(.66-.129*hills)+.32)+.52*slope
            var ahead:=j.wind_point(s+1.8)-girl.position
            aim.y=lerpf(aim.y,clampf(ahead.y*.44,-5.2,2.2)+.65,.87*j.gate(s,1.,5.,71.,80.)*(1.-.61*dolly))
            var pivot:=Vector3(0.,.12,0.)
            var scale_cam:=maxf(.37,zoomed/5.72)
            var orbit_basis:=Basis(Vector3.UP,pan)*Basis(Vector3.LEFT,tilt)
            var arm:=offset-pivot
            var reach:=clampf(arm.length()*scale_cam,1.85,9.5)
            offset=pivot+orbit_basis*arm.normalized()*reach
            var rear:=smoothstep(-.35,.78,cos(pan))
            var floor_angle:=lerpf(.10,.49,rear)+.074*j.flourish
            var view_dir:Vector3=(offset-pivot).normalized()
            if view_dir.y<floor_angle:
                var level:=Vector3(view_dir.x,0.,view_dir.z).normalized()
                offset=pivot+(level*sqrt(1.-floor_angle*floor_angle)+Vector3.UP*floor_angle)*offset.distance_to(pivot)
            var centering:=maxf(smoothstep(.0,.74,absf(pan)+absf(tilt)),1.-smoothstep(2.,5.6,zoomed))
            aim=aim.lerp(pivot,centering)
            aim.y+=clampf(j.heave*.35,-.58,.64)*(1.-centering)
            aim.y=minf(aim.y,.82+1.45*rise)
            aim.y+=(1.-centering)*(.95*j.gate(s,1.,1.9,4.3,6.)+.5*coast)
            # Keep the feet inside the frame as the route rises to the moon.
            var slope_to_girl:=atan2(offset.y,Vector2(offset.x,offset.z).length())
            var span:=Vector2(offset.x-aim.x,offset.z-aim.z).length()
            # Keep the bridge roofs, moon or observatory in sight above
            # the low flight. This only reframes the normal chase camera.
            var vista:=0.
            if j.chapter!=Course.CITY:
                vista=j.gate(s,12.,19.,66.,77.)*(1.-centering)
                aim.y+=.83*vista*(1.-.58*dolly)
            var open_water:=hills*(1.-centering)*(1.-dolly)
            if open_water>0.:
                # Look beyond the pool, toward the shoulders of the next
                # island. Leave the player's orbit and field zoom alone.
                var estuary:=offset.y-span*(.195-.416*minf(.08,incline))
                aim.y=lerpf(aim.y,estuary,open_water)
                var hillside:float=open_water*smoothstep(.1,.59,incline)
                aim.y+=hillside*.52
                field+=8.1*open_water+3.48*hillside
            # Hold the arm over the shoulders. When the stellar wind
            # climbs, make headroom in the chase view for the next bend.
            var climb_view:=0.
            if j.chapter==Course.STARS and vista>0.:
                var roll_in:=j.wind_point(s+2.32)-j.wind_point(s-.35)
                climb_view=vista*(1.-dolly)*smoothstep(.035,.476,roll_in.y/maxf(3.,-roll_in.z))
                aim.y+=1.173*climb_view
                field+=5.41*climb_view
            var highest:=offset.y-span*tan(slope_to_girl-deg_to_rad(12.+vista*1.26+6.94*open_water+6.14*climb_view))
            aim.y=lerpf(aim.y,minf(aim.y,highest),rear*(smoothstep(31.,35.,s) if j.chapter==Course.CITY else smoothstep(10.,16.,s)))
            # Leave a strip of real water below the rider on a low pass.
            # This opens only the chase view. It never changes the orbit.
            var surface:=j.wash.pressure*(1.-centering)*(1.-dolly)
            field+=surface*7.8
            if j.chapter==Course.CITY:
                var lift_view:=j.gate(s,16.,22.,39.,46.)*(1.-centering)*(1.-dolly)
                # Allow the cloud to lead the eye up from the first canal.
                # Widen the lens slightly without moving the shoulder pivot.
                var clearing:float=(1.-centering)*(1.-dolly)
                var skylight:float=j.gate(s,20.,24.,38.,43.)*clearing
                var rising_wind:float=j.gate(s,47.,53.,69.5,74.)*clearing
                var climbout:float=j.gate(s,59.,65.,68.,73.)*clearing
                aim.y+=.42*lift_view+.257*skylight+.47*rising_wind+.693*climbout
                field+=4.8*lift_view+4.02*skylight+3.47*rising_wind+2.59*climbout
            if j.chapter==Course.MIRROR:
                # Keep the last rise over the moonlit pool in frame. Only
                # the default view opens out, never the chosen orbit.
                var moonrise:float=j.gate(s,58.,62.9,65.,69.)*(1.-centering)*(1.-dolly)
                aim.y+=.648*moonrise
                field+=4.1*moonrise
            if j.express:
                # Let the horizontal span and the crossing train enter in
                # the top third. Ease back down into the arch ahead.
                var bridge_view:=0.
                for rail_gate in Course.crossings:
                    var here:float=j.distance-rail_gate.d-tan(rail_gate.yaw)*j.world_x
                    bridge_view=maxf(bridge_view,j.gate(here,-111.,-76.,-28.,5.))
                bridge_view*=(1.-centering)*(1.-dolly)
                offset.z+=.95*bridge_view
                offset.y=lerpf(offset.y,maxf(offset.z*.577+.1,offset.y-.57),bridge_view)
                aim.y=lerpf(aim.y,offset.y-(span+.95)*.19,bridge_view)
                field+=12.2*bridge_view
                surface*=1.-.23*bridge_view
                # Make room for the window without taking control of an
                # orbit chosen by the player or pitching under the hem.
                var greeting:=j.greeting()*(1.-smoothstep(.008,.23,absf(pan)+absf(tilt)+absf(zoomed-5.72)))*(1.-dolly)
                offset.y=lerpf(offset.y,minf(offset.y,offset.z*.596+.21),greeting)
                aim.x+=j.train_side()*1.31*greeting
                aim.y+=.23*greeting
                field-=1.9*greeting
            # Even under a bridge let the bow wave open to both sides.
            # Lengthen the arm before tilting to keep the horizon in shot.
            offset.z+=.67*surface
            offset.y+=.46*surface
            aim.y-=1.01*surface
            if j.docking:
                # Enter under the lintel early so the horizontal arm has
                # enough room for a full silhouette all the way to the ropes.
                var through:=j.gate(s,82.,86.,90.,91.8)*(1.-centering)
                offset.y=lerpf(offset.y,minf(offset.y,maxf(1.43,2.84-girl.position.y)),through)
                aim.y=lerpf(aim.y,.37,through*.6)
        if j.chapter==Course.ISLES:
            var channel:=Basis(Vector3.UP,j.heading)
            girl.basis=channel*girl.basis
            offset=channel*offset
            aim=channel*aim
        var delay:=j.gate(s,0.,1.05,1.24,2.73)
        if s<2.73 and not j.sightseeing:
            var throw_speed:=smoothstep(.2,3.7,j.start.z)
            # As she leaves, let the camera travel part of the same arc.
            # Otherwise the empty seat going back takes the lens with it.
            var separation:=Vector3(0.,girl.position.y-Course.SEATED-lift,-j.distance+travel)
            focus+=.83*separation
            eye+=.62*separation
            delay*=.62+.46*throw_speed+.26*j.carry
            field+=j.gate(s,.0,1.12,1.31,2.73)*(2.21*throw_speed+1.07*j.carry)
        # Only part of the lift reaches the camera. Keep the horizon still.
        var chase:=girl.position+offset+Vector3(0.,.46,1.24)*delay-.82*arc
        eye=chase if rising else eye.lerp(chase,j.gate(s,.03,1.43,88.7,91.95))
        focus=aim+girl.position-.61*arc if rising else focus.lerp(aim+girl.position-.61*arc,j.gate(s,.02,.96,88.7,91.95))
        field+=away*5.2+slope*2.38+j.pace*3.4+wake*3.6+over*3.92+2.35*pair
    position=eye
    look_at(focus)
    rotate_object_local(Vector3.BACK,-.058*roll*away+.008*sin(t*.67)*away)
    fov=field
    var frame_guard:=j.gate(s,4.,10.,89.9,91.74) if j.chapter!=Course.CITY else smoothstep(77.2,80.,s)*(1.-smoothstep(89.9,91.74,s))
    if j.chapter==Course.CITY:
        # A little room for the feet when we lift the gaze to the cloud.
        # Recede along the optical axis only for the default rear view.
        var rear_default:=1.-smoothstep(.01,.33,absf(pan)+absf(tilt)+absf(zoomed-5.72))
        frame_guard=maxf(frame_guard,rear_default*j.gate(s,10.,15.,66.,72.))
    if dolly>.001 or frame_guard>.001:
        var retreat:=0.
        var half_frame:=tan(deg_to_rad(fov*.5))
        var relative:=transform.affine_inverse()*girl.transform
        for side in [-1.,1.]:
            for point in [Vector3(0.,.69,.053),Vector3(.117*side,-.947,-.119),Vector3(.116*side,-.924,.29),Vector3(.766*side,.412,.12),Vector3(.644*side,.596,.331)]:
                var loc:Vector3=relative*point
                var required:=maxf(absf(loc.x)/1.582,absf(loc.y)/.807)/half_frame
                retreat=maxf(retreat,required+loc.z)
        translate_object_local(Vector3.BACK*retreat*maxf(dolly,frame_guard))
    var centre:=Vector3.RIGHT*j.channel(j.distance)
    var safe:=position if rising else centre+clear_gate(position-centre,girl.position-centre+Vector3.UP*.39,j.district)
    if j.express:
        for rail_gate in Course.crossings:
            var along:float=(girl.position.z+rail_gate.d)*cos(rail_gate.yaw)+girl.position.x*sin(rail_gate.yaw)
            var ceiling:float=Course.SEA_LEVEL+rail_gate.h-(2.43 if rail_gate.dir<0 else 5.1)
            safe.y=lerpf(minf(ceiling,safe.y),safe.y,smoothstep(15.,26.,absf(along)))
    if j.flying and j.flood>.0001:
        # Hold the near plane above the lake even during a low mouse orbit.
        safe.y=maxf(safe.y,j.surface_y+.38)
    if safe.distance_squared_to(position)>.000001:
        position=safe
        look_at(focus)
        rotate_object_local(Vector3.BACK,-.058*roll*away+.008*sin(t*.67)*away)
    var gaze:=lerpf(.54*view.x-.56*sin(pan)*glimpse,-.49*j.target/8.15*coast,away)*(1.-hello)
    if j.letter_time>0. and not j.busy:
        gaze+=.39*j.letter_side*j.gate(j.letter_time,.56,1.57,2.21,3.49)
    if j.greeting()>0.:
        gaze=lerpf(gaze,j.train_side()*.793,j.greeting()*(1.-j.flourish))
    girl.animate(j,gaze,company)
    keeper.animate(j,girl.hand(girl.fingertip),hello)
