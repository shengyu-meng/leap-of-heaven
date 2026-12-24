extends RefCounted
# Logical menu coordinates. Opening a link and copying its plain text are
# deliberately separate actions. No external calls on focus or page changes.
const LABELS:=["repository","homepage","email"]
const LINKS:=[
    "https://github.com/shengyu-meng/leap-of-heaven",
    "https://hyperint.net/",
    "simon.meng.shengyu@gmail.com"
]
const INDIGO:=Color(.018,.039,.08,.83)
var wash:=GradientTexture2D.new()
var selected:=0
var over_copy:=false
var receipt:=""
var remaining:=0.
var opener:Callable=OS.shell_open
var writer:Callable=copy_address

func _init():
    var ink:=Gradient.new()
    ink.offsets=PackedFloat32Array([0.,.42,.63,1.])
    ink.colors=PackedColorArray([Color(INDIGO,.14),INDIGO,Color(INDIGO,.11),Color.TRANSPARENT])
    wash.gradient=ink
    wash.fill_to=Vector2.RIGHT

func reset():
    selected=0
    over_copy=false
    receipt=""
    remaining=0.

func copy_address(value:String)->bool:
    if not DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):return false
    DisplayServer.clipboard_set(value)
    return true

func activate(copy:bool):
    var value:String=LINKS[selected]
    receipt=""
    if copy:
        receipt="copied" if writer.call(value) else "copy_error"
    else:
        var url:="mailto:"+value if LABELS[selected]=="email" else value
        if opener.call(url)!=OK:receipt="open_error"
    remaining=2.2

func tick(dt:float)->bool:
    if remaining<=0.:return false
    remaining-=dt
    if remaining>0.:return false
    receipt=""
    return true

func step(direction:int):
    over_copy=false
    selected=posmod(selected+direction,LINKS.size())
    receipt=""

func row(i:int)->Rect2:
    return Rect2(104.,444.+108.*i,812.,106.)

func copy_box(i:int)->Rect2:
    return Rect2(774.,450.+108.*i,142.,94.)

func point(p:Vector2,pressed:bool)->bool:
    var old:=over_copy
    over_copy=false
    for i in LINKS.size():
        if not row(i).has_point(p):continue
        var changed:=i!=selected
        if changed:receipt=""
        selected=i
        over_copy=copy_box(i).has_point(p)
        if pressed:activate(over_copy)
        return changed or pressed or old!=over_copy
    return old

func plane(m):
    # A miniature of the folded letter at the window.
    var s:float=m.factor
    var tip:=Vector2(888,324)*s
    var fold:=Vector2(824,370)*s
    var keel:=Vector2(829,393)*s
    var corner:=Vector2(851,379)*s
    m.draw_colored_polygon(PackedVector2Array([tip,Vector2(783,355)*s,fold]),m.INK)
    m.draw_colored_polygon(PackedVector2Array([tip,fold,keel]),Color("bc8b64"))
    m.draw_colored_polygon(PackedVector2Array([tip,corner,keel]),Color("eeb77c"))
    m.draw_colored_polygon(PackedVector2Array([tip,Vector2(835,372)*s,Vector2(866,386)*s]),m.GOLD)
    for i in range(24):
        var t:=i/23.
        var p:=Vector2(621.+t*185.,389.+16.*sin(t*3.44)-6.*t)
        m.draw_circle(p*s,s*(.72+t),Color(m.GOLD,t*.71),true,-1.,true)

func draw(m):
    var lang=m.language
    var s:float=m.factor
    m.line(128,284,765.)
    m.words(128,360,lang.label("author"),49,m.INK,true,548.)
    m.words(130,410,"© 2026   "+lang.NAMES[lang.index],23,m.GOLD)
    plane(m)
    for i in LINKS.size():
        var y:=row(i).position.y
        var active:=selected==i
        var tone:Color=m.GOLD if active else m.INK
        var copied:=active and receipt in ["copied","copy_error"]
        var hot:=active and (over_copy or copied)
        if active:m.highlight(Rect2(row(i).position*s,row(i).size*s))
        m.line(128.,y,765.)
        m.words(130,y+37.,lang.label(LABELS[i]),21,m.DIM)
        m.words(130,y+80.,LINKS[i],27,tone,false,572.)
        # A drawn arrow survives font fallback on all three platforms.
        var a:=Vector2(741.,y+62.)*s
        m.draw_line(a+Vector2(-15.,15.)*s,a,tone,1.8*s,true)
        m.draw_polyline(PackedVector2Array([a-Vector2(13.,0.)*s,a,a+Vector2(0.,13.)*s]),tone,1.8*s,true)
        var box:=copy_box(i)
        if hot:m.draw_rect(Rect2(box.position*s,box.size*s),Color(m.GOLD,.12))
        m.draw_line(Vector2(778,y+32)*s,Vector2(778,y+77)*s,m.LINE,s)
        m.words(893,y+63.,lang.label(receipt if copied else "copy"),22,m.GOLD if hot else m.DIM,false,103.,true)
    m.line(128,768,765.)
    m.words(130,820,lang.label("thanks"),22,m.GOLD)
    m.words(130,858,"Godot Engine   ·   VRoid Studio   ·   VSCO 2 CE   ·   Poly Haven   ·   Grab3D",22,m.DIM,false,763.)
    m.words(129,945,lang.label("open_error" if receipt=="open_error" else "credit_keys"),22,m.INK,false,746.)
    m.words(129,994,lang.label("credit_back" if m.paused else "credit_close"),21,m.GOLD if m.hovered==m.EXIT else m.DIM,false,628.)
