extends Node3D
const SIDE:=144
var field:=ImageTexture3D.new()
var shape:=ImageTexture3D.new()
var crest:=MeshInstance3D.new()
var volume:=MeshInstance3D.new()
var sky:=ShaderMaterial.new()

func _ready():
    var raw:=FileAccess.get_file_as_bytes("res://generated/cloud-form.bytes")
    var slices:Array[Image]=[]
    var area:=SIDE*SIDE*2
    assert(raw.size()==area*SIDE,"Rebuild the two-channel cloud guide")
    for i in SIDE:
        slices.append(Image.create_from_data(SIDE,SIDE,false,Image.FORMAT_RG8,raw.slice(i*area,(i+1)*area)))
    var err:=shape.create(Image.FORMAT_RG8,SIDE,SIDE,SIDE,false,slices)
    assert(err==OK)
    var packed:=FileAccess.get_file_as_bytes("res://generated/eddies.bin.gz")
    var weather:=packed.decompress(96*96*96*4,FileAccess.COMPRESSION_GZIP)
    slices.clear()
    var span:=96*96*4
    for i in 96:
        slices.append(Image.create_from_data(96,96,false,Image.FORMAT_RGBA8,weather.slice(i*span,(i+1)*span)))
    err=field.create(Image.FORMAT_RGBA8,96,96,96,false,slices)
    assert(err==OK)
    var box:=BoxMesh.new()
    box.size=Vector3.ONE*2.
    sky.shader=preload("res://sky/vapor.gdshader")
    sky.set_shader_parameter("field",field)
    sky.set_shader_parameter("form",shape)
    sky.set_shader_parameter("spine",true)
    sky.render_priority=2
    volume.mesh=box
    volume.layers=2
    volume.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    volume.material_override=sky
    # The first six frames carry the fringe only. A single box encloses
    # the sculpt and the whole moving neck, with a single ray integral.
    for i in 11:
        var cloud:=crest if i==0 else MeshInstance3D.new()
        if i>=6:
            cloud.mesh=box
            cloud.layers=2
            cloud.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            var mat:=ShaderMaterial.new()
            mat.shader=sky.shader
            mat.set_shader_parameter("field",field)
            mat.render_priority=1+i
            cloud.material_override=mat
        add_child(cloud)
        var mist:=preload("res://sky/particles.gd").new()
        cloud.add_child(mist)
        mist.mane(i,field)
    add_child(volume)

# A crest runs ahead of the rider. Every section of neck meets the same
# bend later. The path is independent of the camera, steering and frame rate.
static func path(j,s:float)->Vector3:
    var phase:=s*.42+.55*sin(s*.19)
    if j.guided_wind:
        # Low over water, the crown used to swing right across the centre
        # line while the usable current still ran down the opposite bank.
        # Let it look into the next bend but stay above this length of back.
        var bow:Vector3
        if j.chapter>=j.MIRROR:
            # The glow lives on the same bend as the wind. Let the
            # direction travel a little ahead, while waves roll from
            # the mane to the shoulders.
            var starry:bool=j.chapter==j.STARS
            bow=j.wind_point(s+(3.26 if starry else 3.82))
            var nearer:Vector3=j.wind_point(s+1.31)
            bow.y=lerpf(nearer.y,bow.y,.333 if starry else .71)
            bow.x=j.current(s+(1.12 if starry else 1.32)).x+j.side*1.02*sin(phase)
            bow.y+=1.92+1.27*sin(.535*s-.7)
            if starry:bow.y-=.84
            bow.z-=1.77
            return bow
        bow=j.wind_point(s+(3.52 if j.chapter==j.ISLES else 3.72))
        var back:Vector3=j.wind_point(s+1.9)
        var lateral:=lerpf(back.x-j.channel(-back.z),bow.x-j.channel(-bow.z),.45)
        if j.chapter==j.ISLES:
            lateral=lerpf(j.current(s+1.47).x,lateral,.34)
        else:
            lateral=lerpf(j.current(s+1.07).x,lateral,.28)
        bow.x=j.channel(3.3-bow.z)+lateral+j.side*(1.51 if j.chapter==j.ISLES else 1.33)*sin(phase)
        bow.y+=3.36+1.79*sin(.535*s-.7)
        # Crossing a steep basin can put the distant head a whole ridge
        # above the current. Keep the rising arc nearer the shoulder so
        # it remains a visible guide until the rider crests the shelf.
        if j.chapter==j.ISLES:
            var lift:Vector3=j.wind_point(s+1.48)
            var arc:float=j.gate(s,15.,20.,64.,73.)
            var shoulder:float=smoothstep(2.,9.,bow.y-lift.y)
            bow.y=lerpf(bow.y,lift.y+2.83,.84*arc*shoulder)
        bow.z-=3.3
        return bow
    # Keep the crest above the visible shoulder during the first dive.
    var near:=smoothstep(16.,42.,s)
    var drift:=Vector3(j.side*(5.9-2.1*near)*sin(phase),3.1+2.25*sin(.535*s-.7),-3.2)
    var guide:Vector3=j.wind_point(s+4.37-.75*near)+drift
    var align:float=j.gate(s,1.7,6.9,59.,71.)
    guide.x=lerpf(guide.x,j.current(s+1.18).x,.74*align)
    var dive:float=j.gate(s,3.,8.,14.,22.)
    guide.y=lerpf(guide.y,j.wind_point(s+1.87).y+2.89,.54*dive)
    var pool:float=j.gate(s,57.,61.,67.55,72.1)
    # Delay the climb until the rider has a clear line of sight over
    # the water. The lift curve itself is independent of this motion.
    if pool>0.:guide.y=lerpf(guide.y,j.wind_point(s+.96).y+3.15,.87*pool)
    return guide

static func heading(j,s:float)->Basis:
    var p:=path(j,s)
    var first:=(p-path(j,s-.72)).normalized()
    var next:=(path(j,s+.72)-p).normalized()
    var forward:=(first+next).normalized()
    var bank:=clampf(first.cross(next).y*1.3,-.43,.43)
    return Basis.looking_at(forward,Vector3.UP,true)*Basis(Vector3.BACK,bank)

func update(j,dragon,veiled:=false):
    visible=dragon.visible
    if not visible:return
    var s:float=j.age
    var boundary:float=j.waterline
    var t:float=j.t
    var u:float=j.gate(s,.12,5.36,71.,81.)
    var sea:float=float(j.guided_wind)*(1.-dragon.invitation)
    var rise:=smoothstep(.0,4.7,t)
    var origin:=Vector3(-7.+5.*rise+2.6*sin(t*.31),-8.+8.*rise+2.*sin(t*.53),-49.-8.*rise+2.*cos(t*.34))
    if j.distance>360.:origin.z-=720.
    var rest:=Basis.from_euler(Vector3(-.79+.24*rise+.123*sin(t*.48),1.62+.34*rise+.21*sin(t*.34),.09*sin(t*.43)))
    var size:=10.4+1.58*rise
    if j.chapter!=0:
        size*=.64
        origin.x+=10.
        if j.guided_wind:origin.x*=j.side
    var rot:=rest
    if u>0.:
        origin=origin.lerp(path(j,j.crest_age),u)
        rot=rest.slerp(heading(j,j.crest_age),u)
        size=lerpf(size,(7.56+.64*sin(s*.36))*(1. if j.chapter==0 else .63),u)
    var guest:float=smoothstep(0.,.85,dragon.invitation)
    # At the observatory the light moves through the mist. Let the head
    # bank on a wider arc and pass the motion down to lighter tufts.
    var stellar:=float(j.chapter==j.STARS)*(1.-guest)
    if stellar>0.:
        var sway:=.84*sin(t*.591)-.42*sin(.932*t+.81)
        origin+=Vector3(1.07*sway,1.27*sin(.688*t+.9),.75*cos(.49*t))*stellar
        rot=Basis(Vector3.UP,stellar*.178*cos(.63*t))*rot*Basis(Vector3.BACK,stellar*.194*sway)
    origin=origin.lerp(dragon.forehead,guest)
    rot=rot.slerp(Basis.from_euler(dragon.orientation),guest)
    size=lerpf(size,dragon.size,guest)
    # A single cubic joins the base of the skull to the approaching cloud.
    # Even during launch both ends have the tangent of the adjacent volume.
    var root:=origin+rot*Vector3(0.,-.12,-.18)*size
    var drop:=lerpf(1.63,.89,sea)
    var join:Vector3=j.wind_point(s+1.59)+Vector3.DOWN*drop
    var tangent:Vector3=(j.wind_point(s+1.86)-j.wind_point(s+1.32)).normalized()
    # At the swing the neck sweeps under the lookout and out of frame.
    # Extend the same spline; no second fog layer or screen-space seam.
    var drift:=sin(t*.31+.82*j.chapter)
    var base:=Vector3(root.x*.25+drift*5.,root.y-79.,root.z+32.)
    var end:=base.lerp(join,u).lerp(dragon.tail,guest)
    var span:=root.distance_to(end)
    var first:=root-rot.z*minf(size*1.04,span*.37)-rot.y*size*.21
    var last:Vector3=(base+Vector3(-8.+3.*drift,39.,-19.)).lerp(join+tangent*span*.38,u)
    last=last.lerp(root.lerp(dragon.tail,.65),guest)
    var curve:=PackedVector3Array([root])
    for i in range(1,6):
        var k:=i/5.
        var point:=root.bezier_interpolate(first,last,end,k)
        point.x+=pow(sin(PI*k),2.)*(1.-guest)*(1.-.53*sea)*(5.6*sin(.76*t-4.6*k)+3.*(1.-u))
        point.y+=pow(sin(PI*k),2.)*(1.-guest)*u*1.12*cos(t*.916-k*6.83)
        if stellar>0.:
            var pass_by:=t-2.83*k
            point+=Vector3(3.04*sin(.86*pass_by-1.2)+1.11*sin(1.124*pass_by),1.35*cos(pass_by*.88),0.)*sin(PI*k)*stellar
        curve.append(point)
    crest.transform=Transform3D(rot.scaled(Vector3.ONE*size*1.9),origin+rot.y*.15*size)
    var glow:float=clampf(j.night*(.488+.058*sin(.61*t) if j.chapter==j.STARS else .405 if j.chapter==j.MIRROR else .17),0.,1.)*(1.-.74*guest)
    if j.chapter>=j.MIRROR:glow+=.145*(1.-j.wake)*u
    var depth:=.76 if j.chapter==0 else .674
    var opacity:float=0. if veiled else (1.-dragon.veil)*(lerpf(depth,.934,guest)+.081*stellar)
    sky.set_shader_parameter("starlight",stellar)
    var head_scale:=1.9*size
    var wind_anchor:Vector3=crest.position*Vector3(.58,.76,.58)
    var common:=Vector4(wind_anchor.x,wind_anchor.y,wind_anchor.z,glow)
    # Keep box z along the chord, even when the head is looking back into
    # the curve. Box coordinates are used only for ray entry and exit.
    var chord:Vector3=(end-crest.position).normalized()
    var box_frame:=Basis.looking_at(chord,Vector3.RIGHT if absf(chord.y)>.98 else Vector3.UP)
    var box_inv:=box_frame.transposed()
    var extent:=Vector3.ONE*head_scale*1.08
    var lo:=-extent
    var hi:=extent
    var joints:=PackedVector4Array()
    var shed:float=smoothstep(.18,.97,sin(t*.94+.69*sin(t*.47)))*(1.-guest)
    shed=lerpf(shed,.41+.29*sin(t*.917)+.23*cos(1.84*t),stellar)
    for i in 6:
        var cloud:=get_child(i) as MeshInstance3D
        var a:=i/5.
        var point:=curve[i]
        var r:=size*lerpf(.618,.57+.078*u,a)*(1.+.127*sin(7.83*a-t*1.36))
        r*=1.+.64*smoothstep(.43,1.,a)*(1.-u)*(1.-guest)
        r+=sea*u*smoothstep(.13,1.,a)*.79
        r*=1.+stellar*(.014+.192*sin(10.66*a-t*1.66+.4*sin(t*.49)))
        if i>0:
            var from:=curve[i-1]
            var direction:=(point-from).normalized()
            if direction.length_squared()<.001:direction=rot.z
            var frame:=Basis.looking_at(direction,Vector3.RIGHT if absf(direction.y)>.99 else Vector3.UP)
            cloud.transform=Transform3D(frame.scaled_local(Vector3(r,r,r*.88+from.distance_to(point)*.55)),from.lerp(point,.5))
        var local:=box_inv*(point-crest.position)
        lo=lo.min(local-Vector3.ONE*r*1.28)
        hi=hi.max(local+Vector3.ONE*r*1.28)
        joints.append(Vector4(point.x,point.y,point.z,r))
        var mist=cloud.get_child(0)
        mist.weather(t,j.night,Vector3.ZERO)
        mist.ink.set_shader_parameter("water_plane",boundary)
        mist.ink.set_shader_parameter("stream",common)
        mist.ink.set_shader_parameter("weight",(.225+.148*shed+.046*stellar)*opacity*(1.-.75*guest))
        mist.ink.set_shader_parameter("shed",shed)
    volume.transform=Transform3D(box_frame.scaled_local((hi-lo)*.5),crest.position+box_frame*((lo+hi)*.5))
    sky.set_shader_parameter("cranium",Projection(crest.transform.affine_inverse()))
    sky.set_shader_parameter("local_from_world",Projection(volume.transform.affine_inverse()))
    sky.set_shader_parameter("joints",joints)
    sky.set_shader_parameter("stream",common)
    sky.set_shader_parameter("shed",shed)
    sky.set_shader_parameter("water_plane",boundary)
    sky.set_shader_parameter("air",Vector4(t,j.night*(1.-.59*guest),opacity,guest))
    sky.set_shader_parameter("voyage",Vector2(u,sea))
    var bow:float=j.gate(j.still,18.34,19.22,20.55,21.31)
    if dragon.invitation>0.:
        sky.set_shader_parameter("fingertip",crest.transform.affine_inverse()*dragon.contact)
    sky.set_shader_parameter("greeting",Vector2(bow,smoothstep(.938,.995,dragon.invitation)))
    # Let the spine disperse into banks of vapour below the actual lift path.
    # Their density is sampled in world space so the rider passes through it.
    var weight:float=j.gate(s,3.55-.77*sea,5.6-.68*sea,73.,79.)*(1.-j.returning)*(1.-.91*j.skim(s))
    # Air at the waterline becomes spray rather than a second layer of
    # opaque vapour painted over the breaking bow.
    var near_water:float=j.wash.pressure
    weight*=.625 if j.chapter==0 else lerpf(.28,.391,sea)+.097*glow
    for k in 5:
        var cloud:=get_child(k+6) as MeshInstance3D
        var local_weight:float=weight*(1.-near_water*(.24+.695*smoothstep(.7,3.4,k)))
        cloud.visible=local_weight>.001
        if not cloud.visible:continue
        var along:=s+1.59-.51*k
        var here:Vector3=j.wind_point(along)
        var axis:Vector3=j.wind_point(along+.27)-j.wind_point(along-.27)
        var frame:=Basis.looking_at(axis.normalized(),Vector3.UP)
        var spread:=smoothstep(0.,3.,k)
        var center:=here+Vector3(.64*sin(t*.89+k*1.3),-drop+.23*sin(t*1.63+k)+spread*(.38*j.wake+.42*j.pulse),0.)
        # Shape only the nearby surface, never move the lift or steer the rider.
        var cushion:float=spread*j.wake
        center.y+=clampf(j.altitude-here.y,-3.,3.)*cushion
        center.x+=clampf(j.world_x-here.x,-3.8,3.8)*cushion
        var scale3:=Vector3(4.75+.65*spread-sea*(.52-.48*spread),2.85-.4*spread,3.5+.53*axis.length())
        cloud.transform=Transform3D(frame.scaled_local(scale3),center)
        var mat:=cloud.material_override as ShaderMaterial
        mat.set_shader_parameter("local_from_world",Projection(cloud.transform.affine_inverse()))
        var mist=cloud.get_child(0)
        mist.weather(t,j.night,Vector3.ZERO)
        mist.ink.set_shader_parameter("water_plane",boundary)
        mat.set_shader_parameter("water_plane",boundary)
        mist.ink.set_shader_parameter("weight",local_weight*(.54-.084*k))
        mat.set_shader_parameter("draft",Vector2(j.wake,j.pulse))
        mat.set_shader_parameter("starlight",stellar)
        mat.set_shader_parameter("voyage",Vector2(u,sea))
        mat.set_shader_parameter("stream",common)
        mist.ink.set_shader_parameter("stream",common)
        mat.set_shader_parameter("rider",Vector3(j.world_x,j.altitude,-j.distance))
        var bank:float=local_weight*[.78,.67,.52,.55,.29][k]
        # The fog under the rider is translucent. Seen from the side, the
        # same eddies catch enough light to make the line of lift legible.
        bank*=1.+sea*(.31-.54*j.wake)*smoothstep(0.,2.3,k)
        mat.set_shader_parameter("air",Vector4(t,j.night,bank,0.))
