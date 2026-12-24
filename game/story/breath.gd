extends CanvasLayer

const Language=preload("res://story/language.gd")
var language:Language
var song:=SystemFont.new()
var sans:=SystemFont.new()
var face:=-1
var chapter:=-1
var notice_key:=""
var mist:=ColorRect.new()
var shade:=ColorRect.new()
var caption:=Label.new()
var folio:=Label.new()
var location:=Label.new()
var arrival:=10.
var show_titles:=false
var postcard:=Label.new()
var rules:=Label.new()
var status:=Label.new()
var veil:=ShaderMaterial.new()
var hidden:=false
var hint:=""
var hold:=0.
var head_time:=0.
var status_time:=0.
var elapsed:=0.
var wind_key:=""
var cue_alpha:=0.
var lyric:=false
var waiting:=0.
var pause_between:=0.
var candidate:=""

func clear_wind():
    wind_key=""
    candidate=""
    cue_alpha=0.
    waiting=0.
    pause_between=0.

func follow(j,dt:float):
    if not j.flying or j.fall>0. or j.age>=68.:
        clear_wind()
        return
    # No arrow, score or permanent instruction. Only after a sustained
    # separation; let an old phrase breathe out before changing direction.
    var ask:=""
    if j.missed>.85 and absf(j.cross_cut)>.88:
        ask="wind_right" if j.gap.x>0. else "wind_left"
    elif j.missed>.85 and j.ahead>.52 and not j.riding and j.age>7.:
        ask="wind_ahead"
    if ask!=candidate:
        waiting=0.
        candidate=ask
    waiting+=dt
    pause_between=maxf(.0,pause_between-dt)
    if cue_alpha<=0. and ask!="" and waiting>.24 and pause_between<=0.:
        wind_key=ask
        pause_between=5.8
    if wind_key!="":
        var speaking:=ask==wind_key and pause_between>1.63
        cue_alpha=move_toward(cue_alpha,1. if speaking else 0.,dt*(1.87 if speaking else 2.8))
        if cue_alpha<=0.:
            wind_key=""
            if ask=="":pause_between=1.07


func paint(label:Label,size:int,top:float,height:float):
    label.mouse_filter=Control.MOUSE_FILTER_IGNORE
    add_child(label)
    label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
    label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    label.add_theme_font_size_override("font_size",size)
    label.add_theme_color_override("font_color",Color(1.,.96,.873))
    label.add_theme_color_override("font_shadow_color",Color(.062,.059,.13,.93))
    label.add_theme_constant_override("shadow_offset_y",2)
    label.add_theme_constant_override("shadow_outline_size",4)
    label.offset_top=top
    label.offset_bottom=top+height
    label.set_meta("layout",Vector3(size,top,height))
    label.visible=false

func _ready():
    layer=8
    paint(caption,24,969,68)
    paint(status,23,84,46)
    paint(folio,22,92,42)
    paint(location,46,135,71)
    folio.add_theme_color_override("font_color",Color("ffdc99"))
    for label in [folio,location]:
        label.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
    for rect in [shade,mist]:
        rect.mouse_filter=Control.MOUSE_FILTER_IGNORE
        add_child(rect)
        rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        rect.visible=false
    veil.shader=preload("res://story/veil.gdshader")
    mist.material=veil
    shade.color=Color(.033,.054,.107,.735)
    paint(postcard,54,448,78)
    for label in [postcard,location]:label.add_theme_font_override("font",song)
    paint(rules,25,542,62)
    for label in [caption,status,folio,rules]:label.add_theme_font_override("font",sans)
    rules.add_theme_constant_override("line_spacing",15)
    rules.add_theme_color_override("font_color",Color(.976,.839,.639))

func display(pixels:Vector2i):
    var factor:=pixels.y/1080.
    for label in [folio,location,caption,status,postcard,rules]:
        var layout:Vector3=label.get_meta("layout")
        label.add_theme_font_size_override("font_size",roundi(layout.x*factor))
        label.offset_top=layout.y*factor
        label.offset_bottom=(layout.y+layout.z)*factor
    rules.add_theme_constant_override("line_spacing",roundi(15*factor))
    for label in [folio,location]:label.offset_left=126.*factor
func translate():
    if language.index!=face:
        face=language.index
        song.font_names=language.fonts(true)
        sans.font_names=language.fonts(false)
    if chapter>=0:
        folio.text=language.folio(chapter)
        location.text=language.title(chapter)
    status.text=language.label(notice_key)
    postcard.text=language.label("paused")
    rules.text=language.label("resume")

func arrive(i:int):
    chapter=i
    translate()
    arrival=0.

func tip(words:String,seconds:=5.):
    hint=words
    hold=seconds
    head_time=0.

func notice(words:String):
    notice_key=words
    status.text=language.label(words)
    status_time=2.

func update(dt:float,fade:float,dusk:float,menu:bool,stopped:bool,armed:bool):
    # Hide the overlay without ageing the current hint while browsing.
    if menu:
        for item in [folio,location,caption,status,mist,shade,postcard,rules]:item.visible=false
        return
    elapsed+=dt
    status_time=maxf(0.,status_time-dt)
    var sheet:=stopped
    if not sheet and fade<=.002:
        head_time+=dt
    if fade<.12 and not sheet:arrival+=dt
    if armed:arrival=maxf(arrival,3.74)
    var alpha:=smoothstep(0.,.71,arrival)*(1.-smoothstep(3.36,4.86,arrival))
    for label in [folio,location]:
        label.modulate.a=alpha
        label.visible=alpha>.001 and not sheet and (not hidden or show_titles)
    caption.text=language.label("armed") if armed else language.hint(hint)
    var clear:=not sheet and fade<.035 and not hidden
    caption.modulate.a=.96 if armed else smoothstep(0.,.87,head_time)*(1.-smoothstep(hold,hold+1.28,head_time))
    var line:=not armed and cue_alpha>.001
    if lyric!=line:
        lyric=line
        caption.add_theme_font_override("font",song if lyric else sans)
        caption.add_theme_color_override("font_shadow_color",Color(.038,.061,.109,.74) if lyric else Color(.062,.059,.13,.93))
        caption.add_theme_constant_override("shadow_offset_x",0 if lyric else 1)
        caption.add_theme_constant_override("shadow_offset_y",1 if lyric else 2)
        caption.add_theme_constant_override("shadow_outline_size",3 if lyric else 4)
    if line:
        caption.text=language.label(wind_key)
        caption.modulate.a=cue_alpha
    caption.visible=clear and caption.text!="" and caption.modulate.a>.001
    status.visible=clear and status_time>0.
    status.modulate.a=smoothstep(0.,.63,status_time)
    mist.visible=fade>.001
    if mist.visible:
        veil.set_shader_parameter("clock",elapsed)
        veil.set_shader_parameter("ease",fade)
        veil.set_shader_parameter("night",dusk)
    for item in [shade,postcard,rules]:item.visible=sheet
