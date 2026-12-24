extends Node3D
# Each tree is placed once. The rippled 768px reflection reuses the
# coarsest crowns even under the swing, with no additional vertex buffer.
const Course=preload("res://story/course.gd")
const Atlas=preload("res://sky/collection.gd")
var roots:Array[Transform3D]=[]
var loops:=PackedByteArray()
var types:=PackedInt32Array()
var tiers:=PackedInt32Array()
var extent:=PackedFloat32Array()
var last:=Vector3.INF
var batches:Array[MultiMeshInstance3D]=[]
var reflections:Array[MultiMeshInstance3D]=[]
var levels:=[0,0,0]
var visited:=0
var bounds:=PackedVector4Array()
var eye:=Transform3D.IDENTITY
var angle:=-1.
var unsorted:="all-trees" in OS.get_cmdline_user_args()

func setup(shapes:Dictionary,material:ShaderMaterial,scene:Dictionary):
    var counts:=[0,0,0,0,0]
    for obj in scene.objects:
        if not obj.has("tree"):continue
        var tr:=Atlas.matrix(obj.frame)
        roots.append(tr)
        types.append(int(obj.tree))
        loops.append(int(obj.loop))
        extent.append(clampf(tr.basis.x.length(),.7,1.73))
        tiers.append(-1)
        counts[int(obj.tree)]+=1
    for species in counts.size():
        for slot in 4:
            var b:=MultiMeshInstance3D.new()
            var model:="花木%d-%d"%[species,mini(slot,2)]
            b.name=model+"水影" if slot==3 else model
            b.layers=4 if slot==3 else 2
            var group:=MultiMesh.new()
            group.transform_format=MultiMesh.TRANSFORM_3D
            group.mesh=shapes[model]
            group.instance_count=counts[species]
            group.visible_instance_count=0
            b.multimesh=group
            b.extra_cull_margin=.32
            b.material_override=material
            b.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            add_child(b)
            if slot==3:reflections.append(b)
            else:batches.append(b)

    # The single bound includes every tier and the full wind excursion.
    # This also covers a low tree which only appears in the reflection.
    for i in roots.size():
        var tr:=roots[i]
        var box:AABB=tr*shapes["花木%d-0"%types[i]].get_aabb()
        for tier in [1,2]:
            box=box.merge(tr*shapes["花木%d-%d"%[types[i],tier]].get_aabb())
        var mid:=box.get_center()-tr.origin
        bounds.append(Vector4(mid.x,mid.y,mid.z,box.size.length()*.5+.91))

func placement(i:int)->Transform3D:
    var tr:=roots[i]
    if loops[i] and -last.z>Course.WIDTH*.5:tr.origin.z-=Course.WIDTH
    return tr

# A guard wider than the permitted eye motion holds the packed lists
# between draws. Test spheres against the real and reflected frusta
# independently. No change to the tier or the shape of a visible crown.
static func in_view(q:Vector3,r:float,tx:float,ty:float)->bool:
    var edge:=r+2.+absf(q.z)*.096
    return q.z<=edge and (absf(q.x)+tx*q.z)<=edge*sqrt(1.+tx*tx) and (absf(q.y)+ty*q.z)<=edge*sqrt(1.+ty*ty)

func update(j:Course,lens:Camera3D=null):
    var pos:=Vector3(j.world_x,j.altitude,-j.distance)
    var home:=j.distance>Course.WIDTH*.5
    var moved:=pos.distance_squared_to(last)>=1.44 or home!=(-last.z>Course.WIDTH*.5)
    var cull:=lens!=null and not unsorted
    if not moved:
        if not cull and angle<0.:return
        if cull and absf(angle-lens.fov)<1. and eye.origin.distance_squared_to(lens.position)<1.44 and eye.basis.get_rotation_quaternion().angle_to(lens.quaternion)<.031:return
    if moved:last=pos
    angle=lens.fov if cull else -1.
    if cull:eye=lens.transform
    var view:=eye.inverse()
    var ty:=tan(deg_to_rad(.5*angle))
    var tx:=ty*lens.get_viewport().get_visible_rect().size.aspect() if cull and lens.is_inside_tree() else ty*16./9.
    var used:=PackedInt32Array()
    used.resize(batches.size())
    var reflected:=PackedInt32Array()
    reflected.resize(reflections.size())
    levels.fill(0)
    for i in roots.size():
        var tr:=placement(i)
        var tier:=tiers[i]
        if moved:
            var d:=pos.distance_to(tr.origin)
            var ratio:=d/extent[i]
            # Small hysteresis avoids swaps on a bank or near the swing.
            if d>305. or (loops[i] and j.far_bank):tier=-1
            elif ratio<(28. if tier==0 else 25.):tier=0
            elif ratio<(82. if tier==1 else 75.):tier=1
            else:tier=2
            tiers[i]=tier
        if tier<0:continue
        var main:=true
        var water:=true
        if cull:
            var b:=bounds[i]
            var p:=tr.origin+Vector3(b.x,b.y,b.z)
            main=in_view(view*p,b.w,tx,ty)
            p.y=j.water*2.-p.y
            water=in_view(view*p,b.w,tx,ty)
        var species:=types[i]
        if main:
            var index:=species*3+tier
            batches[index].multimesh.set_instance_transform(used[index],tr)
            used[index]+=1
            levels[tier]+=1
        if water:
            reflections[species].multimesh.set_instance_transform(reflected[species],tr)
            reflected[species]+=1
    for i in batches.size():
        batches[i].multimesh.visible_instance_count=used[i]
        batches[i].visible=used[i]>0
    for i in reflections.size():
        reflections[i].multimesh.visible_instance_count=reflected[i]
        reflections[i].visible=reflected[i]>0
    visited+=1
