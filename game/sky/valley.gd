extends Node3D
const Course=preload("res://story/course.gd")
const Atlas=preload("res://sky/collection.gd")
var soil:=Atlas.pigment(preload("res://sky/banks.gdshader"))
var grass:=Atlas.pigment(preload("res://sky/meadow.gdshader"))
var beds:Array[MultiMeshInstance3D]=[]
var centres:=PackedFloat32Array()
var tufts:=0
var active:=0

func setup(book:Atlas,spec:Dictionary,meshes:Dictionary,sun:ImageTexture,angle:Projection):
    var blob:=book.unpack("meadow")
    for paint in [soil,grass]:
        paint.set_shader_parameter("atlas",angle)
        paint.set_shader_parameter("sun_map",sun)
    for row in spec.grasses:
        var leaf:=MultiMeshInstance3D.new()
        var k:=int(row.type)
        var pack:=MultiMesh.new()
        var start:=int(row.offset)
        pack.transform_format=MultiMesh.TRANSFORM_3D
        pack.use_custom_data=true
        pack.mesh=meshes["草簇"+str(k)]
        pack.instance_count=int(row.count)
        pack.buffer=blob.slice(start,start+pack.instance_count*64).to_float32_array()
        tufts+=pack.instance_count
        leaf.name="草浪%d_%d"%[int(row.block),k]
        leaf.layers=2
        leaf.multimesh=pack
        leaf.extra_cull_margin=1.3
        leaf.material_override=grass
        leaf.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        leaf.visible=false
        add_child(leaf)
        centres.append(24.*float(row.block)+12.)
        beds.append(leaf)

func update(j:Course,lens:Camera3D):
    var rider:=Vector3(j.world_x,j.altitude,-j.distance)
    for paint in [soil,grass]:
        paint.set_shader_parameter("rider",rider)
        paint.set_shader_parameter("seconds",j.t)
        paint.set_shader_parameter("rain",j.rain)
        paint.set_shader_parameter("time_of_day",j.night)
    var eye:=rider if lens==null else lens.position
    active=0
    for i in beds.size():
        var centre:=centres[i]
        var on:=absf(eye.z+centre)<92. and eye.y< -10.
        if beds[i].visible!=on:beds[i].visible=on
        if on:active+=beds[i].multimesh.instance_count
