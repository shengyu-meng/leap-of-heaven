extends Node3D

# Two small broods in each landscape. Coordinates are relative to the
# rider, so a passing gust can gather them around a hand without a HUD.
const PALETTES:=[
    [0xffb832,0xfff6c5,0x59d1ff,0xff8667],
    [0x48caff,0x68ecde,0xfbf4c0,0x499df7],
    [0x19ceff,0xff8126,0x45edac,0xffdd42],
    [0xd9faff,0x6bdbfa,0xb4a2ff,0xb3f6dd],
    [0xa698ff,0x619cff,0x62eadf,0xffc4ef],
    [0xfff7d4,0xffcf36,0xffe65a,0xfff5cc]]
const VISITS:=[[13.,42.],[10.,40.],[16.,38.,58.],[24.,54.],[23.,46.],[5.,15.]]
var ink:=StandardMaterial3D.new()
var flock:Array[Node3D]=[]
var chapter:=-1

func facet(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,tone:Color):
    st.set_color(tone)
    for p in [a,b,c]:st.add_vertex(p)

func wing()->ArrayMesh:
    var st:=SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var edge:=Color(.074,.061,.127)
    # Radiating veins divide the coloured cells. Each outer margin has
    # a pale spot and the hindwing ends in a narrow swallowtail.
    var contour:=[Vector3(.025,0,-.08),Vector3(.19,.023,-.215),Vector3(.35,.061,-.288),
        Vector3(.421,.067,-.237),Vector3(.404,.05,-.114),Vector3(.34,.045,-.014),
        Vector3(.263,.035,.06),Vector3(.307,.048,.142),Vector3(.259,.033,.211),
        Vector3(.225,.032,.299),Vector3(.191,.022,.202),Vector3(.125,.019,.195),
        Vector3(.021,0,.092)]
    var hub:=Vector3(.009,.0,.016)
    for i in contour.size()-1:
        var a:Vector3=contour[i]
        var b:Vector3=contour[i+1]
        var l:=hub.lerp(a,.79)
        var r:=hub.lerp(b,.79)
        facet(st,hub,l,l.lerp(r,.09),edge)
        facet(st,hub,l.lerp(r,.09),r,Color.WHITE*(.87+.13*sin(i*2.)))
        facet(st,l,a,b,edge)
        facet(st,l,b,r,edge)
        if i in [2,3,4,7]:
            facet(st,l.lerp(a,.18),r.lerp(b,.22),a.lerp(b,.51),Color(1.,1.,1.))
    facet(st,Vector3(-.02,0,-.14),Vector3(.025,0,-.104),Vector3(0,0,.16),edge)
    return st.commit()

func _ready():
    ink.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    ink.cull_mode=BaseMaterial3D.CULL_DISABLED
    ink.vertex_color_use_as_albedo=true
    var shape:=wing()
    for i in 5:
        var body:=Node3D.new()
        flock.append(body)
        add_child(body)
        for side in [-1.,1.]:
            var half_wing:=MeshInstance3D.new()
            half_wing.mesh=shape
            half_wing.material_override=ink.duplicate()
            half_wing.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            body.add_child(half_wing)
    visible=false

func fly(place:int,age:float,t:float,rider:Vector3,wind:float,side:float):
    var since:=-1.
    for at in VISITS[place]:
        if age>=at and age<at+9.:since=age-at
    visible=since>=0.
    if not visible:return
    if chapter!=place:
        chapter=place
        for i in flock.size():
            var dye:=Color.hex((int(PALETTES[place][i%4])<<8)|255)
            for part in flock[i].get_children():part.material_override.albedo_color=dye
    for i in flock.size():
        var node:=flock[i]
        var u:=(since-i*.32)/(6.45+.23*i)
        node.visible=u>0. and u<1. and i<([4,2,5,3,3,3][place])
        if not node.visible:continue
        var turn:=t*(1.79+.097*i)+2.39*i
        var hand:=side*(-1. if i%2 else 1.)
        var arrive:=1.-smoothstep(0.,.41,u)
        var leave:=smoothstep(.61,1.,u)
        var ring:=1.43+.25*i+.42*cos(turn)-.41*wind
        var x:=hand*(ring+5.7*arrive+7.4*leave)
        var y:=.59+.51*sin(turn*1.34)+.17*cos(turn*2.41)-1.51*arrive+2.86*leave
        var z:=-.63-.62*sin(turn*.87)-8.*arrive-6.*leave
        var scale_factor:=.46 if place==5 else 1.
        node.position=rider+Vector3(x,y,z)*scale_factor
        node.rotation=Vector3(.22*cos(turn),hand*(.8*arrive-.65*leave),.24*sin(turn))
        node.scale=Vector3.ONE*(.37+.055*(i%3))*scale_factor*smoothstep(0.,.14,u)*(1.-smoothstep(.8,1.,u))
        var beat:=.38+.81*sin((20.2+1.21*i)*t+i)*(.72+.28*sin(turn))
        node.get_child(0).basis=Basis(Vector3.BACK,-beat).scaled_local(Vector3(-1.,1.,1.))
        node.get_child(1).rotation.z=beat
