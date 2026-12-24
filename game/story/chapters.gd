extends Control
const Course=preload("res://story/course.gd")
const INK:=Color("fff3dd")
const GOLD:=Color("ffd393")
const Memory=preload("res://story/memento.gd")
const Language=preload("res://story/language.gd")
const Imprint=preload("res://story/imprint.gd")
const TABS:=["chapters","settings","credits"]
const EDGES:=[108.,301.,595.,817.]
enum {CHAPTERS, SETTINGS, CREDITS, EXIT, ERASE, RESUME}
const OPTIONS:=["language","resolution","aa","clouds","vsync","sound","fullscreen","adaptive"]
const OPTION_STEP:=56.
const KEYS:=["swing","steer","speed","camera","paper","plane","home","view","pause"]
const NONE:=-1
const BACK:=-2
const CHANGE:=-3
const RESET:=-4
const DIM:=Color(.877,.9,.935,.89)
const LINE:=Color(1.,.92,.78,.25)
var live_setting:Dictionary={}
var memory:Memory
var language:Language
var page:=CHAPTERS
var options:bool:
    get:return page==SETTINGS
var imprint:=Imprint.new()
var paused:=false
var resume_focus:=false
var cursor:=0
var delta:=1
var muted:=false
var confirming:=false
var can_clear:=false
var record:=Vector2i.ZERO
var song:=SystemFont.new()
var selected:=0
var preview:Course
var scene:=-1
var choice:=-1
var linger:=0.
var shade_in:=0.
var factor:float:
    get:return size.y/1080.
var sans:=SystemFont.new()
var hovered:=-1
var shade:=GradientTexture2D.new()

func translate(text:Language):
    song.font_names=text.fonts(true)
    sans.font_names=text.fonts(false)
    queue_redraw()

func _ready():
    mouse_filter=Control.MOUSE_FILTER_IGNORE
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var wash:=Gradient.new()
    wash.offsets=PackedFloat32Array([0.,.21,.46,1.])
    wash.colors=PackedColorArray([Color(.016,.039,.08,.96),Color(.024,.055,.096,.83),Color(.03,.05,.1,.02),Color.TRANSPARENT])
    shade.gradient=wash
    shade.fill_to=Vector2.RIGHT
    resized.connect(queue_redraw)
    hide()

# Only the view is shared. Browsing pauses the active route, the
# swing and the final invitation to the window.
func open(j:Course,at_home:bool,save:Memory,silent:bool,allow_reset:bool,freeze:=false):
    paused=freeze
    resume_focus=freeze
    memory=save
    language=save.language
    page=CHAPTERS
    cursor=0
    muted=silent
    hovered=-1
    confirming=false
    can_clear=allow_reset and (j.turns>0 or save.visited)
    record=Vector2i(j.turns,j.bonds)
    selected=Course.HOME if at_home else j.district
    preview=Course.new(j.paths)
    preview.t=j.t if not j.busy else 0.
    if not j.busy:
        preview.swing=j.swing
        preview.angular=j.angular
        preview.turns=j.turns
        preview.sunrise=j.sunrise
    preview.side=j.side
    preview.chapter=j.district
    scene=selected
    choice=selected
    linger=0.
    shade_in=0.
    show()
    queue_redraw()

func stroll(dt:float):
    if page==CREDITS and imprint.tick(dt):queue_redraw()
    # While paused even the scenery under the menu belongs to the live
    # shot. Only the title screen has an animated chapter browser.
    if paused:return
    if selected!=choice:
        choice=selected
        linger=0.
    linger+=dt
    if choice!=scene:
        shade_in=smoothstep(.035,.197,linger)
        if linger>=.197:
            scene=choice
            preview.sunrise=false
            preview.turns=0
            preview.chapter=mini(scene,Course.STARS)
        queue_redraw()
    elif shade_in>0.:
        shade_in=move_toward(shade_in,0.,dt*2.75)
        queue_redraw()
    preview.step(dt)

func continue_box()->Rect2:
    return Rect2(Vector2(1378,91)*factor,Vector2(411,86)*factor)

func row(i:int)->Rect2:
    return Rect2(Vector2(104.,284.+i*102.)*factor,Vector2(532.,100.)*factor)

func option_row(i:int)->Rect2:
    return Rect2(Vector2(104.,284.+i*OPTION_STEP)*factor,Vector2(582.,OPTION_STEP-2.)*factor)

func language_button(i:int)->Rect2:
    return Rect2(Vector2(302.+i*96.,284.)*factor,Vector2(96.,OPTION_STEP-2.)*factor)

func tab(i:int)->Rect2:
    return Rect2(Vector2(EDGES[i],207.)*factor,Vector2(EDGES[i+1]-EDGES[i],72.)*factor)

func back()->Rect2:
    return Rect2(Vector2(271.,957.)*factor,Vector2(396.,63.)*factor)

func switch_tab()->Rect2:
    return Rect2(Vector2(106.,957.)*factor,Vector2(165.,63.)*factor)

func reset_box()->Rect2:
    return Rect2(Vector2(108.,799.)*factor,Vector2(568.,61.)*factor)

func turn_page(which:int):
    page=posmod(which,TABS.size())
    imprint.reset()
    resume_focus=false
    cursor=0
    confirming=false
    hovered=-1
    queue_redraw()

func pick(e:InputEvent)->int:
    var hit:bool=e is InputEventMouseButton and e.pressed and not e.canceled and e.button_index==MOUSE_BUTTON_LEFT
    var press:bool=e is InputEventKey and e.pressed and not e.echo
    delta=1
    if confirming:
        if press or hit:
            confirming=false
            queue_redraw()
            if press and e.keycode in [KEY_ENTER,KEY_KP_ENTER]:return RESET
            if hit or not e.keycode in [KEY_ESCAPE,KEY_H,KEY_B]:return NONE
        else:return NONE
    if press:
        if e.keycode>=KEY_1 and e.keycode<=KEY_6:return e.keycode-KEY_1
        match e.keycode:
            KEY_ESCAPE,KEY_H,KEY_B,KEY_N,KEY_P:return BACK
            KEY_TAB:turn_page(page+(-1 if e.shift_pressed else 1))
            KEY_C:
                if page==CREDITS:imprint.activate(true)
            KEY_DOWN,KEY_S,KEY_UP,KEY_W:
                var direction:=1 if e.keycode in [KEY_DOWN,KEY_S] else -1
                if page==CREDITS:imprint.step(direction)
                elif options:cursor=posmod(cursor+direction,OPTIONS.size())
                elif resume_focus:resume_focus=false
                else:selected=posmod(selected+direction,Course.TITLES.size())
            KEY_ENTER,KEY_KP_ENTER,KEY_SPACE:
                if page==CREDITS:
                    if e.keycode!=KEY_SPACE:imprint.activate(false)
                else:return BACK if resume_focus else CHANGE if options else selected
            KEY_RIGHT,KEY_LEFT:
                if options:
                    delta=1 if e.keycode==KEY_RIGHT else -1
                    return CHANGE
                else:turn_page(page+(1 if e.keycode==KEY_RIGHT else -1))
            KEY_BACKSPACE:confirming=options and can_clear
        queue_redraw()
    if e is InputEventMouseMotion or hit:
        var old:=hovered
        hovered=-1
        if paused and continue_box().has_point(e.position):
            hovered=RESUME
            if hit:return BACK
        for i in TABS.size():
            if tab(i).has_point(e.position):
                hovered=i
                if hit:turn_page(i)
        if hit and switch_tab().has_point(e.position):
            turn_page(page+1)
            return NONE
        if back().has_point(e.position):
            hovered=EXIT
            if hit:return BACK
        if options and can_clear and reset_box().has_point(e.position):
            hovered=ERASE
            if hit:confirming=true
        if old!=hovered or hit:queue_redraw()
        if page==CREDITS:
            if imprint.point(e.position/factor,hit):queue_redraw()
        elif options:
            for i in OPTIONS.size():
                if option_row(i).has_point(e.position):
                    if cursor!=i:
                        cursor=i
                        queue_redraw()
                    if hit:
                        if i==0:
                            for j in language.CHOICES.size():
                                if language_button(j).has_point(e.position):
                                    delta=j-language.CHOICES.find(language.preference)
                        return CHANGE
        else:
            for i in Course.TITLES.size():
                if row(i).has_point(e.position):
                    if selected!=i or resume_focus:
                        selected=i
                        resume_focus=false
                        queue_redraw()
                    if hit:return i
    return NONE

func option_value(i:int)->String:
    var pixels:Vector2i=memory.SIZES[memory.resolution]
    match OPTIONS[i]:
        "resolution":return "%d × %d"%[pixels.x,pixels.y]
        "aa":return memory.MODES[memory.aa] if memory.aa else language.label("off")
        "clouds":return language.label("pixel" if memory.pixel_clouds else "balanced")
        "vsync":return language.label("on" if memory.vsync else "off")
        "sound":return language.label("off" if muted else "on")
        "adaptive":return language.label("adaptive_on" if memory.automatic else "adaptive_off")
        "fullscreen":return language.label("on" if get_window().mode==Window.MODE_FULLSCREEN else "off")
    return ""

func words(x:float,y:float,value:String,px:int,tone:Color,serif:=false,width:=0.,right:=false):
    var font:=song if serif else sans
    var point:=roundi(px*factor)
    var length:=font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,point).x
    if width>0. and length>width*factor:
        point=floori(point*width*factor/length)
        length=font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,point).x
    var left:=x*factor-length if right else x*factor
    draw_string(font,Vector2(left,y*factor),value,HORIZONTAL_ALIGNMENT_LEFT,-1,point,tone)

func line(x:float,y:float,w:float,tone:=LINE):
    draw_line(Vector2(x,y)*factor,Vector2(x+w,y)*factor,tone,factor)

func highlight(rect:Rect2):
    draw_rect(rect,Color(1.,.855,.638,.101))
    draw_rect(Rect2(rect.position+Vector2(0,12)*factor,Vector2(3.*factor,rect.size.y-24.*factor)),GOLD)

func _draw():
    if not language or not visible:return
    var cjk:=language.index!=1
    if paused:draw_rect(Rect2(Vector2.ZERO,size),Color(.016,.035,.065,.34))
    if shade_in>.001:draw_rect(Rect2(Vector2.ZERO,size),Color(.046,.108,.171,.77*smoothstep(0.,1.,shade_in)))
    draw_texture_rect(shade,Rect2(Vector2.ZERO,size),false)
    if options:draw_rect(Rect2(Vector2.ZERO,size),Color(.013,.034,.066,.707))
    if page==CREDITS:draw_texture_rect(imprint.wash,Rect2(Vector2.ZERO,size),false)
    words(123,141,"天 堂 之 跃" if language.index==0 else language.NAMES[language.index],77 if cjk else 71,INK,true,552.)
    words(130,184,"L E A P    O F    H E A V E N" if cjk else "天   堂   之   跃",19 if cjk else 22,GOLD)
    for i in TABS.size():
        var active:=page==i
        var x:float=EDGES[i]+22.
        var label:=language.label(TABS[i])
        words(x,254,label,27,GOLD if active or i==hovered else DIM)
        if active:
            line(x,269.,sans.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,roundi(27*factor)).x/factor,GOLD)
    if paused:
        var box:=continue_box()
        var hot:=hovered==RESUME or resume_focus
        draw_rect(box,Color(.035,.077,.126,.83))
        draw_rect(box,GOLD if hot else LINE,false,1.55*factor,true)
        words(1409,144,language.label("continue"),31,GOLD if hot else INK,true,195.)
        words(1756,144,"Esc  /  H",22,DIM,false,135.,true)
    if page==CREDITS:imprint.draw(self)
    elif options:draw_options()
    else:draw_chapters()

func draw_chapters():
    for i in Course.TITLES.size():
        var y:=284.+102.*i
        var active:=i==selected and not resume_focus
        var tone:=GOLD if active else INK
        line(128,y,489.)
        if active:highlight(row(i))
        words(132,y+54,"0"+str(i+1),25,tone,true)
        words(204,y+44,language.title(i),36,tone,true,376.)
        words(205,y+78,language.SUB[language.index][i],21,DIM,false,378.)
        if active:words(591,y+61,"›",36,tone)
    line(128,896.,489.)
    words(129,945,language.label("resume_keys" if resume_focus else "restart_keys" if paused else "menu_keys"),22,INK,false,573.)
    words(129,994,language.label("pause_back" if paused else "menu_back"),21,GOLD if hovered==EXIT else DIM,false,568.)

func draw_options():
    for i in OPTIONS.size():
        var y:=284.+OPTION_STEP*i
        var tone:=GOLD if i==cursor else INK
        if i==cursor:highlight(option_row(i))
        line(128,y,544.)
        words(129,y+37,language.label(OPTIONS[i]),27,tone,false,165. if i==0 else 243.)
        if i==0:
            var labels:=[language.label("auto"),"中文","English","日本語"]
            for j in labels.size():
                var x:=306.+96.*j
                var choose:bool=language.preference==language.CHOICES[j]
                words(x,y+37,labels[j],23,GOLD if choose else DIM,false,89.)
                if choose:line(x,y+46.,minf(89.,sans.get_string_size(labels[j],HORIZONTAL_ALIGNMENT_LEFT,-1,roundi(23*factor)).x/factor),GOLD)
            continue
        words(621,y+37,option_value(i),26,tone,false,294.,true)
        words(644,y+37,"›",32,tone)
    line(128,284.+OPTION_STEP*OPTIONS.size(),544.)
    if not live_setting.is_empty():
        var size_3d:Vector2i=live_setting.pixels
        var filter_id:int=live_setting.aa
        var smooth:String=memory.MODES[filter_id] if filter_id else language.label("off")
        var clouds:=language.label("pixel" if live_setting.pixel else "balanced")
        var details:="%s   %d × %d   ·   %s   ·   %s"%[language.label("effective"),size_3d.x,size_3d.y,smooth,clouds]
        words(129,762,details,20,GOLD,false,557.)
    words(129,796,language.label("history")%[record.x,record.y],21,DIM,false,556.)
    if can_clear:
        words(129,839,language.label("confirm" if confirming else "erase"),21,GOLD if confirming or hovered==ERASE else DIM,false,583.)
    if not confirming:
        var tip:="adaptive_note" if memory.automatic else "fixed_note"
        if OPTIONS[cursor]=="clouds":tip="precision_note"
        elif OPTIONS[cursor]=="vsync":tip="sync_note"
        words(129,894,language.label(tip),21,INK,false,551.)
    words(129,945,language.label("settings_keys"),22,INK)
    words(129,994,language.label("option_back" if paused else "settings_back"),21,GOLD if hovered==EXIT else DIM,false,568.)
    words(889,251,language.label("control_title"),35,GOLD,true)
    line(889.,284.,775.)
    for i in 4:words(891,343.+i*58.,language.label(KEYS[i]),26,INK,false,826.)
    words(889,626,language.label("window_title"),35,GOLD,true)
    line(889.,654.,775.)
    for i in range(4,9):words(891,713.+(i-4)*58.,language.label(KEYS[i]),26,INK if i<6 else DIM,false,826.)
