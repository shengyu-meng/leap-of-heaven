extends MeshInstance3D
# Sculpted forelocks in millimetres from the head joint. A cubic centreline
# carries each tapered cross-section, including the finer parting hairs.
var surface:=SurfaceTool.new()
var start:=0
func lock(a:Vector3,b:Vector3,c:Vector3,d:Vector3,width:float,hue:Color):
    var sides:=10 if width>6. else 6 if width>2. else 4
    var length:=48
    var stride:=sides+1
    for i in length+1:
        var u:=float(i)/length
        var p:=a.bezier_interpolate(b,c,d,u)
        var tangent:=a.bezier_derivative(b,c,d,u).normalized()
        var normal:=Vector3(p.x*.64,maxf(0.,p.y-103.)*.45,p.z).normalized()
        var across:=normal.cross(tangent).normalized()
        var r:=maxf(.04,width*(.3+.72*sin(PI*pow(u,.83)))*(1.-smoothstep(.59,1.,u)))
        for k in stride:
            var w:=2.*k/sides-1.
            var shade:=.99-.381*w*w+.054*w
            var pos:=p+r*(across*w+normal*.49*(1.-w*w))
            surface.set_color(Color(hue.r*shade,hue.g*shade,hue.b*shade,1.))
            surface.set_normal((normal+.98*w*across).normalized())
            surface.set_uv(Vector2(u,width))
            surface.set_uv2(Vector2(w,a.x+a.z*.137))
            surface.add_vertex(pos*.001)
            if i>0 and k>0:
                var j:=start+i*stride+k
                for index in [j-1-stride,j-1,j-stride,j-stride,j-1,j]:
                    surface.add_index(index)
    start+=(length+1)*stride

func _init():
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    var ink:=Color(.026,.019,.031)
    var dark:=Color(.018,.013,.023)
    lock(Vector3(-12,190,-76),Vector3(26,177,-144),Vector3(67,158,-119),Vector3(108,82,-49),19.,dark)
    lock(Vector3(2,189,-88),Vector3(46,169,-131),Vector3(93,120,-101),Vector3(102,57,-56),13.,ink)
    lock(Vector3(-16,192,-85),Vector3(-5,156,-150),Vector3(66,132,-137),Vector3(91,79,-77),14.,ink)
    lock(Vector3(-13,186,-93),Vector3(-3,139,-151),Vector3(19,127,-126),Vector3(59,102,-117),2.3,dark)
    lock(Vector3(-18,191,-92),Vector3(-46,156,-140),Vector3(-38,124,-140),Vector3(4,88,-123),2.1,ink)
    lock(Vector3(-12,189,-91),Vector3(-21,153,-143),Vector3(-34,119,-130),Vector3(22,99,-121),.93,ink)
    lock(Vector3(-12,191,-84),Vector3(-74,183,-117),Vector3(-76,86,-112),Vector3(-102,78,-47),10.,dark)
    lock(Vector3(-20,191,-84),Vector3(2,265,-29),Vector3(106,220,-85),Vector3(113,113,-50),1.32,ink)
    for s in [-1.,1.]:
        lock(Vector3(68*s,153,-97),Vector3(138*s,86,-59),Vector3(59*s,43,-104),Vector3(86*s,5,-89),3.1,ink)
        lock(Vector3(85*s,156,-81),Vector3(156*s,91,-51),Vector3(77*s,43,-89),Vector3(117*s,-8,-56),1.1,dark)
    # Thin separated bangs over the brow and two loose temple strands.
    lock(Vector3(-6,195,-81),Vector3(3,161,-140),Vector3(18,111,-124),Vector3(45,75,-123),4.8,dark)
    lock(Vector3(-4,193,-87),Vector3(-14,136,-147),Vector3(-6,113,-124),Vector3(-36,92,-121),3.1,ink)
    lock(Vector3(-8,194,-87),Vector3(-16,140,-138),Vector3(-64,97,-112),Vector3(-64,63,-95),5.,ink)
    mesh=surface.commit()
    var mat:=ShaderMaterial.new()
    mat.shader=preload("res://actors/locks.gdshader")
    material_override=mat
    cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
