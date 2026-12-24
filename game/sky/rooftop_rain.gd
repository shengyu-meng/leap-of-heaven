extends Node3D
# Roof-space impacts. Each cell is a static set of real hit positions,
# tangent planes and seeds. One shader clocks the incoming bead, broken
# crown and outgoing spray. No per-drop scene nodes or physics queries.
const Atlas=preload("res://sky/collection.gd")
const Course=preload("res://story/course.gd")
var ink:=Atlas.pigment(preload("res://sky/rain_impact.gdshader"))
var bins:=[[],[],[]]
var active:=-1
var count:=0

func crown()->ArrayMesh:
    var st:=SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    # The ring's two shores and the staggered tips are in the plane of
    # the struck tile. The remaining triangles carry ballistic droplets.
    for i in 9:
        for v in [Vector2.ZERO,Vector2.DOWN,Vector2.RIGHT,Vector2.RIGHT,Vector2.DOWN,Vector2.ONE]:
            var phi:float=(i+v.x)*TAU/9.
            st.add_vertex(Vector3(cos(phi),sin(phi),v.y))
    for drop in 5:
        for v in [Vector2(-1.,0.),Vector2(0.,-1.),Vector2(1.,0.),Vector2(1.,0.),Vector2(0.,1.),Vector2(-1.,0.)]:
            st.add_vertex(Vector3(v.x,v.y,drop+2.))
    st.index()
    return st.commit()

func setup(book:Atlas):
    var meta:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(Atlas.ROOT+"squalls.json"))
    book.source.files["squalls.bin"]=meta.uncompressed
    var samples:=book.unpack("squalls").to_float32_array()
    var mesh:=crown()
    ink.render_priority=11
    for group in bins.size():
        var sector:=Node3D.new()
        sector.visible=false
        add_child(sector)
    for entry in meta.lanes:
        var c:=int(entry[0])
        var centre:=Atlas.v(entry,1)
        var first:=int(entry[4])
        var number:=int(entry[5])
        var points:=MultiMesh.new()
        points.transform_format=MultiMesh.TRANSFORM_3D
        points.use_custom_data=true
        points.mesh=mesh
        points.instance_count=number
        for i in number:
            var k:=(first+i)*10
            var p:=Vector3(samples[k],samples[k+1],samples[k+2])
            var n:=Vector3(samples[k+3],samples[k+4],samples[k+5])
            var basis:=Basis(Quaternion(Vector3.UP,n.normalized()))
            points.set_instance_transform(i,Transform3D(basis,p))
            points.set_instance_custom_data(i,Color(samples[k+6],samples[k+7],samples[k+8],samples[k+9]))
        var layer:=MultiMeshInstance3D.new()
        layer.multimesh=points
        layer.custom_aabb=AABB(centre-Vector3.ONE*14.,Vector3.ONE*28.)
        layer.layers=2
        layer.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        layer.material_override=ink
        get_child(c).add_child(layer)
        bins[c].append([layer,centre,number])

func update(j:Course,eye:Vector3,passage:float):
    var rain:=j.precipitation
    var district:=j.chapter if rain.x>.005 and j.chapter<3 and passage<.99 else -1
    if district!=active:
        if active>=0:get_child(active).visible=false
        active=district
        if active>=0:get_child(active).visible=true
    count=0
    if active<0:return
    ink.set_shader_parameter("storm",Vector4(j.t,rain.x*(1.-passage),j.night,j.shelter))
    ink.set_shader_parameter("rider",Vector3(j.world_x,j.altitude,-j.distance))
    for row in bins[active]:
        var cell:MultiMeshInstance3D=row[0]
        var near:=eye.distance_squared_to(row[1])<71.*71.
        if cell.visible!=near:cell.visible=near
        if near:count+=row[2]
