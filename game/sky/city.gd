extends Node3D
const Atlas=preload("res://sky/collection.gd")
const Course=preload("res://story/course.gd")
var express:=preload("res://sky/night_train.gd").new()
var blossom:=preload("res://sky/petals.gd").new()
var eddies:=preload("res://sky/eddies.gd").new()
var coast:=preload("res://sky/coast.gd").new()
var blocks:=[]
var cloudscape:=preload("res://sky/particles.gd").new()
var sky:Array[ShaderMaterial]=[]
var fall:ShaderMaterial
var foam:ShaderMaterial
var street:ShaderMaterial
var scene_film:ShaderMaterial
var ship:=Transform3D.IDENTITY
var lamps:MultiMeshInstance3D
var lamp_mat:ShaderMaterial
var breeze:=preload("res://sky/breeze.gd").new()
var rooftops:=preload("res://sky/rooftop_rain.gd").new()
var people:=preload("res://sky/promenade.gd").new()
var flash:=0.
var previous_passage:=0.
var lake:=preload("res://sky/mirror.gd").new()

var skybox:=Texture2DArray.new()

func window_light():
    # Every map gets its own mip chain, so coarse reflections cannot bleed
    # across the gutter into the twilight colours of the next chapter.
    var sheet:=Image.new()
    var path:=Atlas.ROOT+"skylight.webp.bytes"
    var err:=sheet.load_webp_from_buffer(FileAccess.get_file_as_bytes(path))
    assert(err==OK and sheet.get_height()==12*sheet.get_width())
    var plates:Array[Image]=[]
    var size:=sheet.get_width()
    for layer in 12:
        var image:=sheet.get_region(Rect2i(0,layer*size,size,size))
        image.generate_mipmaps()
        plates.append(image)
    err=skybox.create_from_images(plates)
    assert(err==OK)
    street.set_shader_parameter("skylight",skybox)
    express.glass.set_shader_parameter("skylight",skybox)
    express.second_track()
    for car in [coast.train]+coast.cross_trains:
        car.get_child(0).material_override.set_shader_parameter("skylight",skybox)

func setup(book:Atlas,lens:Camera3D):
    var source:=book.source
    var packed:=book.unpack("noise")
    var slices:Array[Image]=[]
    for i in 64:
        slices.append(Image.create_from_data(64,64,false,Image.FORMAT_L8,packed.slice(4096*i,4096*(i+1))))
    var field:=ImageTexture3D.new()
    var err:=field.create(Image.FORMAT_L8,64,64,64,false,slices)
    assert(err==OK)
    add_child(breeze)
    breeze.setup(field)
    add_child(rooftops)
    rooftops.setup(book)
    street=book.material("street")
    scene_film=book.material("world")
    var dome:=book.material("dome")
    sky.assign([scene_film,street,dome])
    for m in sky:
        m.set_shader_parameter("galactic_arc",book.texture("arch.webp",false))
        m.set_shader_parameter("cityMap",book.texture("city.webp"))
        m.set_shader_parameter("solar",Atlas.v(source.sky))
        m.set_shader_parameter("baseField",field)
    var shadow:Dictionary=source.shadow
    var img:=Image.create_from_data(shadow.size[0],shadow.size[1],false,Image.FORMAT_RG8,book.unpack("shadow"))
    street.set_shader_parameter("sun_print",ImageTexture.create_from_image(img))
    street.set_shader_parameter("sun_lens",Atlas.projection(shadow.matrix))
    street.set_shader_parameter("keyDirection",Atlas.v(source.sun))
    var maps:={"works":"workshop.webp","flats":"facade.webp","tree":"blossom.webp","art":"posters.webp","shop":"signs.png"}
    for k in maps:street.set_shader_parameter(k,book.texture(maps[k]))
    fall=book.material("fall")
    foam=book.material("foam")
    add_child(express)
    add_child(coast)
    add_child(eddies)
    eddies.setup(source.route)
    add_child(blossom)
    blossom.setup(source.route)
    for piece in source.shapes:
        if piece.type=="paper":make_lights(book.mesh(piece),source.lamps)
        if piece.type!="block":continue
        var frame:=Atlas.matrix(piece.matrix)
        var cascade:bool=piece.name=="Millrace"
        var unit:=Atlas.instance(self,book.mesh(piece),fall if cascade else street,frame,piece.name)
        if piece.name=="Electric tram" and not express.train:express.setup(unit)
        if cascade:
            unit.layers=2
            var spray:=breeze.cloud(338,foam,24.)
            spray.reparent(unit,false)
            var seeds=book.vectors(source.mill.seeds)
            assert(seeds.size()==spray.multimesh.instance_count)
            for k in seeds.size():
                var p:Vector3=seeds[k]
                spray.multimesh.set_instance_custom_data(k,Color(p.x,p.y,p.z,1.))
        var origin:=Atlas.matrix(piece.origin) if piece.has("origin") else Transform3D.IDENTITY
        var local:=Atlas.matrix(piece.local) if piece.has("local") else Transform3D.IDENTITY
        blocks.append([unit,frame,piece.station,piece.get("motion",""),origin,local,piece.get("upper",false)])
    coast.setup(book,street,express.train)
    window_light()
    street.set_shader_parameter("patina_map",book.texture("patina.png",false))
    add_child(people)
    people.setup(street,coast.places,source.shapes,coast.berths)
    coast.spray.set_shader_parameter("air",field)
    coast.torrent.set_shader_parameter("air",field)
    var quad:=QuadMesh.new()
    quad.size=Vector2(2.,2.)
    dome.render_priority=-127
    Atlas.instance(lens,quad,dome,Transform3D.IDENTITY,"Horizon").extra_cull_margin=1000.
    scene_film.render_priority=-99
    var veil:=Atlas.instance(lens,quad,scene_film,Transform3D.IDENTITY,"Atmosphere")
    veil.extra_cull_margin=1000.
    veil.layers=2
    add_child(lake)
    lake.setup(lens,scene_film,street)
    add_child(cloudscape)
    cloudscape.populate(source.mist)

func make_lights(body:ArrayMesh,seeds:Array):
    lamps=MultiMeshInstance3D.new()
    lamps.name="Wish lanterns"
    var cluster:=MultiMesh.new()
    cluster.transform_format=MultiMesh.TRANSFORM_3D
    cluster.use_custom_data=true
    cluster.mesh=body
    cluster.instance_count=seeds.size()
    for i in seeds.size():
        var unit:Array=seeds[i]
        cluster.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*float(unit[3])),Atlas.v(unit)))
        cluster.set_instance_custom_data(i,Color(unit[4],unit[0],unit[3],unit[2]))
    lamps.multimesh=cluster
    lamp_mat=Atlas.pigment(preload("res://sky/lamps.gdshader"))
    lamps.material_override=lamp_mat
    lamps.extra_cull_margin=28.
    add_child(lamps)

func update(j:Course,eye:Vector3,passage:=0.):
    coast.update(j,lake.main)
    rooftops.update(j,eye,passage)
    people.update(j,eye,street)
    street.set_shader_parameter("runoff",j.precipitation)
    if j.chapter==Course.CITY:street.set_shader_parameter("resonance",Vector4(j.world_x,j.altitude,-j.distance,j.response))
    if passage>0. or previous_passage>0.:
        for ink in [coast.torrent,coast.spray,coast.foam_drops,coast.foam,eddies.wind,blossom.pollen]:
            ink.set_shader_parameter("passing",1.-passage)
        previous_passage=passage
    coast.eddies(scene_film,j)
    if j.chapter==Course.MIRROR:coast.disperse(Vector3(j.x,j.altitude+.39,-j.distance),eye)
    eddies.drift(j)
    blossom.drift(j)
    sky[2].set_shader_parameter("coast",float(j.chapter))
    for paint in sky:
        paint.set_shader_parameter("along",j.age)
        paint.set_shader_parameter("weather",j.rain)
    express.run(j,eye)
    lake.update(j)
    var t:=j.t
    var night:=j.night
    for m in sky:
        m.set_shader_parameter("origin",eye)
        m.set_shader_parameter("t",t)
        m.set_shader_parameter("dusk",night)
    for channel in [fall,foam]:
        channel.set_shader_parameter("clock",t)
        channel.set_shader_parameter("night",night)
    street.set_shader_parameter("night",night)
    var haze:=.286*j.gate(j.age,4.61,6.42,6.76,8.85)+.42*j.gate(j.age,75.6,78.6,80.,82.4)
    haze*=[1.,.71,.52,.42,.269][j.chapter]
    scene_film.set_shader_parameter("passage",passage)
    scene_film.set_shader_parameter("haze",maxf(flash,haze*(1.-smoothstep(65.,71.,j.age))))
    cloudscape.ink.set_shader_parameter("weight",(1. if j.chapter==Course.CITY else .33)*(1.-passage))
    cloudscape.ink.set_shader_parameter("water_plane",j.waterline)
    cloudscape.weather(t,night,eye)
    for b in blocks:
        var object:MeshInstance3D=b[0]
        var shift:=720.*roundf((eye.z-b[2])/720.)
        var on:bool=j.chapter==Course.CITY and absf(b[2]+shift-eye.z)<332. and not (b[2]==0. and j.far_bank)
        if object.visible!=on:object.visible=on
        if not on:continue
        var frame:Transform3D=b[1]
        if b[3]!="":
            var origin:Transform3D=b[4]
            var local:Transform3D=b[5]
            match b[3]:
                "Electric tram":
                    local.origin.x=52.14*sin((t*.177-.827) if b[6] else (t*.193-.28))
                "Calendar":local.basis=Basis(Vector3.BACK,t*.081)
                "Two wandering stars":local.basis=Basis.from_euler(Vector3(.37,.176,-.112*t+.43),EULER_ORDER_XYZ)
                "Waterwheel":local.basis=Basis(Vector3.BACK,t*.374)
                "Silk airship":
                    ship.origin=Vector3(-37.68+.481*sin(t*.237),-62.58+1.17*sin(t*.43),1.84*cos(.371*t))
                    ship.basis=Basis.from_euler(Vector3(.071*cos(t*.52),-.294+.117*sin(t*.241),.047*cos(t*.361)),EULER_ORDER_XYZ)
                    local=ship
                "Hawser":
                    var cleat:=Vector3(-9.11,-1.439,1.71 if local.origin.z>2. else -1.71)
                    var line:=ship*cleat-local.origin
                    local.basis=Basis(Quaternion(Vector3.UP,line.normalized())).scaled_local(Vector3(1.,line.length(),1.))
                "Propeller":
                    local.basis=Basis(Vector3.RIGHT,t*(4.71 if local.origin.z>0. else -4.74))
                    local=ship*local
            frame=origin*local
        frame.origin.z+=shift
        if b[3]!="" or object.position.z!=frame.origin.z:object.transform=frame
    lamps.visible=j.chapter==Course.CITY and j.distance>14. and j.distance<653.
    if lamps.visible:
        lamp_mat.set_shader_parameter("clock",t)
        lamp_mat.set_shader_parameter("dusk",night)
        lamp_mat.set_shader_parameter("wing",Vector3(j.x,j.altitude,-j.distance))
        lamp_mat.set_shader_parameter("side",float(j.side))
