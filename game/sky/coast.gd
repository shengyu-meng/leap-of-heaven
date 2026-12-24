extends Node3D
# Static geometry is shared across the islands. Only the selected shore
# moves. Return architecture wraps as a unit, well outside the near field.
const Course=preload("res://story/course.gd")
const Atlas=preload("res://sky/collection.gd")
# Each static placement enters once and leaves once on a forward crossing.
# Search the two ordered lists as well when seeking, re-entering a chapter
# or looking from the landing swing back along the whole valley.
class Horizon:
    var starts:=PackedFloat64Array()
    var ends:=PackedFloat64Array()
    var approach:Array[MeshInstance3D]=[]
    var departure:Array[MeshInstance3D]=[]
    var moving:=[]
    var first:=0
    var last:=0

    func _init(rows:Array):
        var before:=[]
        var after:=[]
        for row in rows:
            if row[2] or row[3]!="":
                moving.append(row)
                continue
            var shift:float=-row[1].origin.z
            var unit:MeshInstance3D=row[0]
            unit.visible=false
            before.append([shift-row[5],unit])
            after.append([shift+row[5],unit])
        before.sort_custom(func(a,b):return a[0]<b[0])
        after.sort_custom(func(a,b):return a[0]<b[0])
        for a in before:
            starts.append(a[0])
            approach.append(a[1])
        for a in after:
            ends.append(a[0])
            departure.append(a[1])

    func seek(distance_along:float):
        # Strict |z + d| < range on both sides, even at a shared boundary.
        var enter:=starts.bsearch(distance_along,true)
        var leave:=ends.bsearch(distance_along,false)
        while first<enter:
            approach[first].visible=true
            first+=1
        while last<leave:
            departure[last].visible=false
            last+=1
        while last>leave:
            last-=1
            departure[last].visible=true
        while first>enter:
            first-=1
            approach[first].visible=false

var districts:Array=[]
var ribbons:Array[Horizon]=[]
var places:Dictionary
var berths:=[[],[],[],[],[]]
var sunprints:Array=[]
var sun_matrices:Array=[]
var active:=-1
var street:ShaderMaterial
var train:MeshInstance3D
var cross_trains:Array[MeshInstance3D]=[]
var spray:=ShaderMaterial.new()
var torrent:=ShaderMaterial.new()
var foam_drops:=ShaderMaterial.new()
var foam:=ShaderMaterial.new()

var shadow_city:Texture2D
var matrix_city:Projection
var fountains:=PackedVector4Array()
var last_jet:=-100.
var flowers:=[]
var valley:=preload("res://sky/valley.gd").new()
var grove:=preload("res://sky/grove.gd").new()

func spray_from_lip(lip:MeshInstance3D,item:Dictionary,flow:Vector4,rebound:=false):
    var rng:=RandomNumberGenerator.new()
    rng.seed=81732+int(835.*item.x+item.z)
    var atoms:=MultiMesh.new()
    var bead:=SphereMesh.new()
    bead.radius=.5
    bead.height=1.
    bead.radial_segments=4
    bead.rings=1
    atoms.mesh=bead
    atoms.transform_format=MultiMesh.TRANSFORM_3D
    atoms.use_custom_data=true
    atoms.instance_count=roundi(item.width*(264. if rebound else 233. if item.loop else 101.))
    var origin:=Vector3(0.,-.5*item.height,flow.x) if rebound else Vector3(0.,.5*item.height,0.)
    for i in atoms.instance_count:
        var x:float=item.width*rng.randf_range(-.53,.53)
        atoms.set_instance_transform(i,Transform3D(Basis.IDENTITY,origin+Vector3.RIGHT*x))
        atoms.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),rng.randf(),item.height/120.))
    var drops:=MultiMeshInstance3D.new()
    drops.multimesh=atoms
    drops.custom_aabb=AABB(Vector3(-9.,-.5*item.height,-2.),Vector3(18.,item.height,10.))
    drops.material_override=foam_drops
    drops.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    if rebound:flow.w=2.
    drops.set_instance_shader_parameter("path",flow)
    drops.layers=2
    lip.add_child(drops)

func droplets(islands:Node3D):
    var rng:=RandomNumberGenerator.new()
    rng.seed=240852
    var jets:=MultiMesh.new()
    jets.transform_format=MultiMesh.TRANSFORM_3D
    jets.use_custom_data=true
    jets.mesh=QuadMesh.new()
    jets.instance_count=fountains.size()*348
    for i in jets.instance_count:
        var mouth:=fountains[i/348]
        var p:=Vector3(mouth.x+rng.randfn(0.,.26*mouth.z),Course.DEPTHS[Course.ISLES]+.057,mouth.y+rng.randfn(0.,.633))
        jets.set_instance_transform(i,Transform3D(Basis.IDENTITY,p))
        jets.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
    var pool:=MultiMeshInstance3D.new()
    pool.multimesh=jets
    foam.shader=preload("res://sky/rapids.gdshader")
    foam.render_priority=8
    pool.material_override=foam
    pool.extra_cull_margin=9.
    pool.layers=2
    pool.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    islands.add_child(pool)

# The same wake that parts the lanterns in the city parts these petals.
# Keep very near petals out of the line of sight during a mouse orbit.
func disperse(body:Vector3,eye:Vector3):
    for item in flowers:
        var tr:Transform3D=item[1]
        var arm:=eye-body
        var closest:=body+arm*clampf((tr.origin-body).dot(arm)/maxf(.001,arm.length_squared()),0.,1.)
        var gap:=closest.distance_to(tr.origin)
        var fade:=smoothstep(.82,1.96,gap)
        var offset:=tr.origin-closest
        tr.origin+=offset.normalized()*(1.-fade)*1.16
        tr.basis=tr.basis.scaled(Vector3.ONE*maxf(.001,fade))
        item[0].transform=tr

func setup(book:Atlas,common:ShaderMaterial,tram:MeshInstance3D):
    street=common
    shadow_city=street.get_shader_parameter("sun_print")
    matrix_city=street.get_shader_parameter("sun_lens")
    var manifest:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(Atlas.ROOT+"places.json"))
    places=manifest.scenes
    var model_data:=book.data
    book.source.files.merge(manifest.files,true)
    book.data=book.unpack("places")
    var shapes:={}
    for id in manifest.shapes:
        shapes[id]=book.mesh(manifest.shapes[id])
        shapes[id].resource_name=id
    book.data=model_data
    street.set_shader_parameter("tickets",book.texture("tickets.png"))
    street.set_shader_parameter("lichen",book.texture("lichen.webp"))
    street.set_shader_parameter("stone_normal",book.texture("relief.webp"))
    spray.shader=preload("res://sky/mistfall.gdshader")
    torrent.shader=preload("res://sky/cataract.gdshader")
    foam_drops.shader=preload("res://sky/whitewater.gdshader")
    torrent.render_priority=5
    foam_drops.render_priority=6
    for number in range(1,Course.HOME):
        var scene:Dictionary=manifest.scenes[str(number)]
        var parent:=Node3D.new()
        parent.name=Course.TITLES[number]
        add_child(parent)
        parent.visible=false
        var items:=[]
        var size:Array=scene.shadow.size
        var bytes:=book.unpack("light-"+str(number))
        var image:=Image.create_from_data(int(size[0]),int(size[1]),false,Image.FORMAT_RG8,bytes)
        sunprints.append(ImageTexture.create_from_image(image))
        sun_matrices.append(Atlas.projection(scene.shadow.matrix))
        if number==Course.ISLES:
            parent.add_child(valley)
            valley.setup(book,scene,shapes,sunprints[-1],sun_matrices[-1])
            parent.add_child(grove)
            grove.setup(shapes,street,scene)
        for place in scene.objects:
            if place.has("tree"):continue
            var tr:=Atlas.matrix(place.frame)
            var surface:=valley.soil if place.has("floodplain") else street
            var object:=Atlas.instance(parent,shapes[place.name],surface,tr,place.name)
            for mark in place.get("occupants",[]):
                var frame:=Basis(Vector3.UP,mark[5]).scaled(Vector3.ONE*mark[3])
                berths[number].append([object,Transform3D(frame,Atlas.v(mark)),int(mark[4])])
            var margin:float=place.get("range",211.)
            items.append([object,tr,place.get("loop",false),place.get("motion",""),float(place.get("phase",0.)),margin])
        for item in scene.jets:
            var quad:=QuadMesh.new()
            quad.size=Vector2(item.width,item.height)
            if item.kind=="falls":
                quad.subdivide_width=39
                quad.subdivide_depth=55
            var tr:=Transform3D(Basis(Vector3.UP,float(item.angle)),Vector3(item.x,item.y,item.z))
            var mode:=["free","ridge","tiles","eaves"].find(item.get("mode","free"))
            var flow:=Vector4(item.get("throw",3.02),item.get("spread",minf(1.98,item.width*.55)),mode,0.)
            if number==Course.ISLES and item.kind=="falls" and mode in [0,3] and item.width>2. and absf(item.x)<61.:
                # The stream leaves the flume along the local normal.
                var mouth:=tr*Vector3(0.,-.5*float(item.height),flow.x)
                fountains.append(Vector4(mouth.x,mouth.z,item.width,0.))
                if item.loop:fountains.append(Vector4(mouth.x,mouth.z-Course.WIDTH,item.width,0.))
            var object:=Atlas.instance(parent,quad,torrent if item.kind=="falls" else spray,tr,item.kind)
            object.layers=2
            if item.kind=="falls":
                object.extra_cull_margin=5.
                object.set_instance_shader_parameter("extent",Vector2(item.width,item.height))
                object.set_instance_shader_parameter("path",flow)
                if mode==2 and item.has("bed"):
                    object.set_instance_shader_parameter("bed",Vector2(item.bed[0],item.bed[1]))
                if mode in [0,1] and item.width>1.25:
                    # Separate folds drift in depth, leaving air between
                    # them in profile. They meet at the same lip and ridge.
                    for layer in [-1.,1.]:
                        var fold:=Atlas.instance(object,quad,torrent,Transform3D.IDENTITY,"分流")
                        fold.layers=2
                        fold.extra_cull_margin=5.
                        fold.set_instance_shader_parameter("extent",Vector2(item.width,item.height))
                        fold.set_instance_shader_parameter("path",Vector4(flow.x,flow.y,flow.z,layer))
                if number==Course.ISLES and mode!=2:
                    spray_from_lip(object,item,flow)
                    if mode==1:spray_from_lip(object,item,flow,true)
            else:object.set_instance_shader_parameter("kind",["falls","beacon","mist","veil"].find(item.kind))
            items.append([object,tr,item.loop,"",0.,183.])
        if number==Course.ISLES:droplets(parent)
        if number==Course.SEA:
            tram.mesh=shapes["白鹭号"]
            train=tram.duplicate() as MeshInstance3D
            train.name="渡海慢车"
            var through:=train.get_child(0) as MultiMeshInstance3D
            through.material_override=through.material_override.duplicate()
            through.material_override.set_shader_parameter("lit",1.)
            parent.add_child(train)
            for r in Course.crossings:
                var extra:=tram.duplicate() as MeshInstance3D
                extra.name=r.name+"横车"
                var cabin:=extra.get_child(0) as MultiMeshInstance3D
                cabin.material_override=cabin.material_override.duplicate()
                cabin.material_override.set_shader_parameter("lit",1.)
                parent.add_child(extra)
                cross_trains.append(extra)
        districts.append([parent,items])
        ribbons.append(Horizon.new(items))

func eddies(film:ShaderMaterial,j:Course):
    if j.chapter!=Course.ISLES:
        last_jet=-100.
        return
    foam.set_shader_parameter("clock",j.t)
    foam.set_shader_parameter("night",j.night)
    foam.set_shader_parameter("storm",j.rain)
    if absf(j.distance-last_jet)<8.:return
    last_jet=j.distance
    var mouths:=PackedVector4Array()
    for p in fountains:
        if absf(p.y+j.distance)<85.:
            mouths.append(p)
    film.set_shader_parameter("falls_count",mini(mouths.size(),8))
    mouths.resize(8)
    film.set_shader_parameter("falls",mouths)

func update(j:Course,lens:Camera3D=null):
    flowers.clear()
    if active!=j.chapter:
        if active>0:districts[active-1][0].visible=false
        active=j.chapter
        visible=active>0
        if visible:districts[active-1][0].visible=true
        street.set_shader_parameter("coast",float(active))
        street.set_shader_parameter("sun_print",sunprints[active-1] if visible else shadow_city)
        street.set_shader_parameter("sun_lens",sun_matrices[active-1] if visible else matrix_city)
    if not visible:return
    var t:=j.t
    street.set_shader_parameter("resonance",Vector4(j.world_x,j.altitude,-j.distance,j.response))
    for material in [spray,torrent,foam_drops]:
        material.set_shader_parameter("clock",t)
        material.set_shader_parameter("dusk",j.night)
    if j.chapter==Course.ISLES:
        grove.update(j,lens)
        valley.update(j,lens)
    var loop:=-Course.WIDTH if j.distance>Course.WIDTH*.5 else 0.
    if j.express:
        train.position=Vector3(74.*sin(.152*t-1.14),-36.,loop-48.)
        train.visible=not j.far_bank and absf(train.position.z+j.distance)<210.
        for i in cross_trains.size():
            var r:Dictionary=Course.crossings[i]
            var convoy:=cross_trains[i]
            var x:=j.crossing_x(i)
            convoy.visible=absf(x)<88.5
            if convoy.visible:
                var mist:=smoothstep(66.,88.5,absf(x))
                convoy.transparency=mist
                convoy.get_child(0).transparency=mist
                var rail:=Basis(Vector3.UP,r.yaw)
                var centre:=Vector3(0.,Course.SEA_LEVEL+r.h+.025,-r.d)
                convoy.transform=Transform3D(rail.rotated(Vector3.UP,PI if r.dir<0 else 0.),centre+rail.x*x)
    var passage:=j.pass_cloud if active==Course.MIRROR else 0.
    var span:=ribbons[active-1]
    span.seek(j.distance)
    for row in span.moving:
        var unit:MeshInstance3D=row[0]
        var tr:Transform3D=row[1]
        if row[2]:tr.origin.z+=loop
        unit.visible=not (row[2] and j.far_bank) and absf(tr.origin.z+j.distance)<row[5]
        if not unit.visible:continue
        var h:float=t+row[4]
        match row[3]:
            "drift":
                tr.origin.y+=.532*sin(.46*h)
                tr.origin.x+=.371*sin(.78*h)
                tr.basis*=Basis(Vector3.UP,.236*h)
            "votive":
                var i:=int(row[4])
                unit.visible=j.age>58. and j.echoes&(1<<i)
                if not unit.visible:continue
                var a:=tr.origin.x*6.32+tr.origin.z
                tr.origin.y+=2.18*sin(.38*t+a)
                tr.origin.x+=1.22*sin(.571*t+a)
                tr.basis*=Basis(Vector3.UP,.49*h)
                var open:=smoothstep(59.,67.,j.age)*smoothstep(0.,2.22,j.age-j.strike_times[i])
                # A few lanterns float between the lens and the cloud.
                # Lift them away at different times before they leave the scene.
                if passage>0.:
                    var lift:=smoothstep(.12+.09*cos(a),.86+.08*sin(a),passage)
                    if lift>.998:
                        unit.visible=false
                        continue
                    tr.origin+=Vector3(signf(tr.origin.x)*1.26,1.51+.62*cos(a),-.57)*lift
                    open*=1.-lift
                tr.basis=tr.basis.scaled(Vector3.ONE*maxf(.001,open))
            "rise":
                var i:=int(row[4])
                var a:=sin(tr.origin.z*1.179+tr.origin.x*.723)
                var open:=smoothstep(.19+.47*a,4.3+1.84*a,j.age-j.strike_times[i]) if j.strike_times[i]>=0. else 0.
                tr.origin.y+=.11*sin(t+a)+open*(3.58+3.07*a)
                tr.origin.x+=open*signf(tr.origin.x)*3.217
                tr.origin.z-=open*7.26
                tr.basis*=Basis(Vector3.UP,.43*h+a)
            "packet":
                tr.origin.y+=.89*sin(h*.41)
                tr.origin.z+=3.76*cos(h*.26)
                tr.basis*=Basis(Vector3.BACK,.047*sin(h*.53))
            "boat":
                tr.origin.y+=.101*sin(h*1.41)
                tr.origin.z+=1.62*sin(h*.16)
                tr.basis=Basis(Vector3.BACK,.047*sin(.74*h))*tr.basis
            "sun":tr.basis*=Basis(Vector3.BACK,h*.039)
            "minute":tr.basis*=Basis(Vector3.BACK,.71-TAU*h/60.)
            "hour":tr.basis*=Basis(Vector3.BACK,2.46-TAU*h/720.)
            "pendulum":tr.basis*=Basis(Vector3.BACK,.334*sin(1.31*h))
            "wheel":tr.basis*=Basis(Vector3.BACK,h*.271)
            "orbit":tr.basis*=Basis(Vector3.BACK,h*.088)
            "reverse":tr.basis*=Basis(Vector3.BACK,-h*.131)
            "meridian","counter":
                var i:=int(row[4])
                var pulse:=smoothstep(0.,3.1,j.age-j.strike_times[i]) if j.strike_times[i]>=0. else 0.
                var direction:=-1. if row[3]=="counter" else 1.
                tr.basis*=Basis(Vector3.BACK,direction*(h*.037+.287*pulse))
            "connect":
                var i:=int(row[4])
                # Open on the approach and sweep overhead as the rider
                # passes. A late catch plays the same rise without a pop.
                var up:=smoothstep(.13,3.65,j.age-j.STATIONS[i])
                var seen:=smoothstep(-7.4,-2.24,j.age-j.STATIONS[i])*(1.-smoothstep(2.04,3.48,j.age-j.STATIONS[i]))
                var turn:=smoothstep(-2.1,3.8,j.age-j.STATIONS[i])
                tr.basis*=Basis(Vector3.BACK,.12*sin(h*.43)+.207*turn)
                tr.origin.y+=.62*sin(h*.419)
                if i==4:
                    # The chart fades while the letter crosses from the side.
                    seen*=1.-smoothstep(61.47,62.71,j.age)
                else:tr.origin.y+=up*14.6
                unit.visible=seen>.002 and j.flying
                if not unit.visible:continue
                tr.basis=tr.basis.scaled(Vector3.ONE*seen)
            "balance":tr.basis*=Basis(Vector3.UP,h*.154)
            "bell":tr.basis*=Basis(Vector3.FORWARD,.126*sin(h*2.71))
        if row[2] or row[3]!="":unit.transform=tr
        if (row[3]=="rise" or row[3]=="votive") and absf(j.distance+tr.origin.z)<12.5:
            flowers.append([unit,tr])
