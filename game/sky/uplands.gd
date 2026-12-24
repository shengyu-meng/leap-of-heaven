extends Node3D
const Atlas=preload("res://sky/collection.gd")
const ShaderSource=preload("res://sky/uplands.gdshader")
var inks:Array[ShaderMaterial]=[]
var ground:MeshInstance3D
var crowns:=0
var bands:Array[MultiMeshInstance3D]=[]
var points:=PackedFloat32Array()
var profile:ArrayMesh

func material(kind:int,noise:Texture3D)->ShaderMaterial:
    var ink:=Atlas.pigment(ShaderSource)
    ink.set_shader_parameter("kind",kind)
    ink.set_shader_parameter("eddies",noise)
    inks.append(ink)
    return ink

func lobe(st:SurfaceTool,o:Vector3,r:Vector3,parts:int,grain:float):
    for b in 3:
        var start:float=.89*grain+.373*b
        for i in parts:
            for k in ([0,3,2] if b==0 else [0,1,3] if b==2 else [0,1,3,0,3,2]):
                var y:int=b+int(k>=2)
                var height:float=[-1.,-.112,.657,1.][y]
                var f:=sqrt(maxf(0.,1.-height*height))
                var angle:float=TAU*(i+k%2)/parts+start+.373*int(k>=2)
                var n:=Vector3(cos(angle)*f,height,sin(angle)*f)
                # Broad, bunched tops. Shape the horizontal lobes separately
                # from the much shallower, wind-flattened upper face.
                var scale:=1.+.133*cos(10.*n.x+19.*n.y+13.34*n.z+grain)
                var edge:=n*Vector3(scale,1.+f*.151*sin(3.*angle+grain),scale)
                st.set_normal((n/r).normalized())
                st.set_uv(Vector2(.673+.29*height,grain))
                st.add_vertex(o+edge*r)

func crown()->ArrayMesh:
    var st:=SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    lobe(st,Vector3(0.,.37,0.),Vector3(.724,.802,.711),4,.87)
    lobe(st,Vector3(.185,.94,.318),Vector3(.786,.599,.666),7,1.23)
    lobe(st,Vector3(-.498,1.086,-.146),Vector3(.608,.581,.733),7,2.21)
    lobe(st,Vector3(.251,1.354,-.31),Vector3(.764,.598,.633),8,.239)
    # Broad tiers of leaves catch low sun on different sides of the crown.
    # Keep their bases inside the canopy even at the limit of a gust.
    lobe(st,Vector3(.58,1.538,.087),Vector3(.483,.369,.431),5,.357)
    lobe(st,Vector3(-.235,1.528,-.408),Vector3(.453,.368,.551),5,.199)
    lobe(st,Vector3(-.687,1.304,.162),Vector3(.523,.392,.442),5,2.311)
    lobe(st,Vector3(-.146,1.227,.581),Vector3(.526,.391,.476),5,1.249)
    st.index()
    return st.commit()

func setup(book:Atlas,noise:Texture3D):
    var meta:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(Atlas.ROOT+"ranges.json"))
    book.source.files["ranges.bin"]=meta.bytes
    book.data=book.unpack("ranges")
    profile=book.mesh({"attributes":{"position":meta.pos,"normal":meta.norm,"uv":meta.uv},
        "indices":int(meta.index[1]/4),"index":meta.index,"type":"land"})
    ground=Atlas.instance(self,profile,material(0,noise),Transform3D.IDENTITY,"Southern watersheds")
    var shore:=book.mesh({"attributes":{"position":meta.quay,"normal":meta.ribs,"uv":meta.light,"paint":meta.finish},
        "indices":int(meta.shore[1]/4),"index":meta.shore,"type":"shore"})
    Atlas.instance(self,shore,material(3,noise),Transform3D.IDENTITY,"Bridge and ferry houses")
    var ink:=material(1,noise)
    var proto:=crown()
    points=book.raw_at(meta.trees).to_float32_array()
    crowns=points.size()/8
    var groups:={}
    for i in crowns:
        var k:=i*8
        var a:=Vector2i(floori(points[k]/53.),floori(points[k+2]/47.))
        if not groups.has(a):groups[a]=[]
        groups[a].append(k)
    for zone in groups:
        var grove:=MultiMeshInstance3D.new()
        var m:=MultiMesh.new()
        m.mesh=proto
        m.transform_format=MultiMesh.TRANSFORM_3D
        m.use_custom_data=true
        m.instance_count=groups[zone].size()
        for j in m.instance_count:
            var k:int=groups[zone][j]
            var p:=Vector3(points[k],points[k+1],points[k+2])
            var r:=points[k+3]
            var a:=points[k+7]
            var broad:=fposmod(a*7.39,1.)
            var tr:=Basis(Vector3.UP,a*TAU).scaled_local(
                r*Vector3(.832+.345*broad,.79+.56*a,1.132-.297*broad))
            m.set_instance_transform(j,Transform3D(tr,p))
            m.set_instance_custom_data(j,Color(points[k+4],points[k+5],points[k+6],a))
        grove.material_override=ink
        grove.multimesh=m
        grove.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        grove.extra_cull_margin=.45
        bands.append(grove)
        add_child(grove)
    var water:=material(2,noise)
    var map:=FileAccess.get_file_as_bytes(Atlas.ROOT+"shallows.bytes")
    var im:=Image.create_from_data(768,400,false,Image.FORMAT_R8,map)
    water.set_shader_parameter("bottom",ImageTexture.create_from_image(im))
    var streets:=FileAccess.get_file_as_bytes(Atlas.ROOT+"courts.bytes")
    var surveyed:=Image.create_from_data(576,864,false,Image.FORMAT_RGB8,streets)
    surveyed.generate_mipmaps()
    var paths:=ImageTexture.create_from_image(surveyed)
    ground.material_override.set_shader_parameter("courts",paths)
    water.set_shader_parameter("courts",paths)
    var lake:=PlaneMesh.new()
    lake.size=Vector2(790.,603.)
    Atlas.instance(self,lake,water,Transform3D(Basis.IDENTITY,Vector3(0.,13.274,-465.)),"Valley water")

func breeze(t:float,s:float):
    for ink in inks:ink.set_shader_parameter("air",Vector2(t,s))
