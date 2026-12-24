extends Node3D
# Standalone native test. No connection to the player's save or game clock.
const shader = preload("res://afternoon/materials/light.gdshader")
const foliage=preload("res://afternoon/materials/tree.gdshader")
const pane=preload("res://afternoon/materials/pane.gdshader")
const wall_tex=preload("res://afternoon/art/timewash.webp")
const leaf_tex=preload("res://afternoon/art/boughs.webp")
var wall_map:ImageTexture
var leaf_map:ImageTexture

const sill_tex = preload("res://afternoon/art/sill.png")
const sun_tex = preload("res://afternoon/art/sun.png")
const tracks = [preload("res://afternoon/audio/cicadas.ogg"),preload("res://afternoon/audio/traffic.ogg"),preload("res://afternoon/audio/metal.ogg")]
var eye := Camera3D.new()
var plane: MeshInstance3D
var sky := MeshInstance3D.new()
var raw: Dictionary
var materials: Array[ShaderMaterial]=[]
var elapsed:=0.0
var s:=-1.0
# The independent study still looks back from the window. The long-form
# journey extends this leg and hands the glider to the city in mid-air.
var flight_end:=24.
func perched()->bool:
    return s<0. or (not embedded and s>=flight_end)

var return_side:=-1.
var steering:=Vector2.ZERO
var hand:=Vector2.ZERO
var press_origin:=Vector2.ZERO
var release_candidate:=false
var held:=false
var close_up:=false
var focus_amount:=0.
var center_delay:=0.
var gaze:=Vector2.ZERO
var held_zoom:=0.
var trim:=Vector2.ZERO
const Drift=preload("res://afternoon/drift.gd")
var drift_x:=Drift.new()
var drift_y:=Drift.new()
var bank:=Vector2.ZERO
var pace:=1.0
var pause:=false
var muted:=false
var show_tip:=true
var exiting:=false
var sound:Array[AudioStreamPlayer]=[]
var prompt:=Label.new()
# Only the stand-alone window study needs its own controls. The combined
# game owns the chapter menu, translations and save file when embedded.
var study_panel:PanelContainer
var study_keys:Label
var study_locale:OptionButton
var trace:=[]
var shots:=[]
var image_dir:=""
var bench:=false
var movie:=false
var testing:=false
# The combined journey advances this chapter from its own input clock.
var embedded:=false
var down:Dictionary={}
var room_gain:=1.
var sim_frame:=0
var last_tick:=0
var startup:=Time.get_ticks_usec()
var gpu_lat:=[]
var times:=[]
var tally:=[]
var benchmark_path:=""
var resolution:=Vector2i.ZERO
var stages:=0

func mip_source(src:Texture2D)->ImageTexture:
    var pixels=src.get_image()
    if pixels.is_compressed():pixels.decompress()
    pixels.generate_mipmaps()
    return ImageTexture.create_from_image(pixels)

func _ready():
    wall_map=mip_source(wall_tex)
    leaf_map=mip_source(leaf_tex)
    for opt in ([] if embedded else OS.get_cmdline_user_args()):
        if opt.begins_with("shotdir="): image_dir=opt.substr(8)
        if opt.begins_with("times="): shots=Array(opt.substr(6).split_floats(","))
        if opt.begins_with("bench="): benchmark_path=opt.substr(6);bench=true
        if opt=="movie": movie=true
        if opt=="silent": muted=true
    testing = movie or bench or image_dir!=""
    if testing:
        get_window().content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
    if not testing and not embedded:
        get_tree().auto_accept_quit=false
        if 'exit-check' in OS.get_cmdline_user_args():
            get_tree().create_timer(.85).timeout.connect(func(): _notification(NOTIFICATION_WM_CLOSE_REQUEST))
    var data=FileAccess.get_file_as_bytes("res://afternoon/art/town.bin").decompress_dynamic(134217728,FileAccess.COMPRESSION_GZIP)
    raw=JSON.parse_string(FileAccess.get_file_as_string("res://afternoon/art/rail.json"))
    var doc=GLTFDocument.new()
    var state=GLTFState.new()
    var err=doc.append_from_buffer(data,"",state)
    if err!=OK:
        push_error("Error reading town: "+str(err));get_tree().quit(2);return
    var town=doc.generate_scene(state)
    add_child(town)
    for part in town.find_children("*","MeshInstance3D",true,false):
        coat(part)
    var sphere := SphereMesh.new()
    sphere.radius=680
    sphere.height=1360
    sphere.radial_segments=48
    sphere.rings=24
    sky.mesh=sphere
    sky.name="Horizon"
    add_child(sky)
    coat(sky)
    eye.near=.026
    eye.far=920
    eye.keep_aspect=Camera3D.KEEP_HEIGHT
    add_child(eye)
    var env = Environment.new()
    env.background_mode=Environment.BG_COLOR
    env.background_color=Color(.66,.81,.91)
    env.tonemap_mode=Environment.TONE_MAPPER_LINEAR
    env.glow_enabled=true
    env.glow_intensity=.42
    env.glow_strength=.85
    env.glow_hdr_threshold=.91
    env.glow_bloom=.018
    eye.environment=env
    var ui=CanvasLayer.new()
    add_child(ui)
    ui.add_child(prompt)
    prompt.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
    prompt.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    prompt.add_theme_font_size_override("font_size",22)
    prompt.add_theme_color_override("font_shadow_color",Color(0,0,0,.93))
    prompt.add_theme_constant_override("shadow_offset_y",2)
    prompt.offset_top=-75
    prompt.offset_bottom=-31
    prompt.visible=not testing and not embedded
    if prompt.visible:study_menu(ui)
    for clip in tracks:
        clip.loop=true
        var player:=AudioStreamPlayer.new()
        player.stream=clip
        player.volume_db=-70
        add_child(player)
        sound.append(player)
        if not embedded and (not testing or (movie and not muted)): player.play()
    RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(),true)
    print("Town meshes: ",materials.size()," layers. Setup ",(Time.get_ticks_usec()-startup)/1000," ms. Mode ",RenderingServer.get_current_rendering_method())
    draw_frame(0.,-1.)
    if embedded:
        set_process(false)
        set_process_input(false)
        return
    if not shots.is_empty(): call_deferred("captures")
    elif movie: Engine.max_fps=0
    else: Engine.max_fps=0 if bench else 60

func coat(node:MeshInstance3D):
    var mat=ShaderMaterial.new()
    var label=String(node.name)
    mat.shader=pane if label=="Pane" else foliage if label in ["Spray","Climbers"] else shader
    if label=="Glider":plane=node
    if not raw.layers.has(label):push_error("Unknown part "+label)
    mat.set_shader_parameter("layer_id",int(raw.layers.get(label,0)))

    mat.set_shader_parameter("wallpaper",wall_map)
    mat.set_shader_parameter("canopy",leaf_map)
    mat.set_shader_parameter("insideLight",sill_tex)
    mat.set_shader_parameter("outsideLight",sun_tex)
    mat.set_shader_parameter("dissolve",0.)
    node.material_override=mat
    if label=="Petals":node.extra_cull_margin=6.
    if label=="Flock":node.custom_aabb=AABB(Vector3(-53,8,-79),Vector3(115,30,90))
    node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    materials.push_back(mat)

func pose(stamp:float)->Array:
    var frame=clamp(stamp*60.,0.,1440.)
    var a:int=min(1439,int(frame))
    var left=raw.rail[a]
    var right=raw.rail[a+1]
    var row=[]
    for j in range(15):row.append(lerpf(left[j],right[j],frame-a))
    return row

func into_the_hills(_age:float,loc:Vector3,spin:Vector3)->Transform3D:
    return Transform3D(Basis.from_euler(spin),loc)

func draw_frame(t:float,age:float):
    var echo=age>=flight_end and not embedded
    var row=pose(0 if echo else max(0.,age))
    var mid=smoothstep(1.9,5.,age) if not echo else 0.
    var quiet=1.-smoothstep(.12,1.38,age)
    if echo:quiet=1.
    var dx=trim.x*5.*mid
    var lift=trim.y*(row[14] if trim.y<0. else 1.)
    var dy=lift*1.67*mid
    eye.position=Vector3(row[0]+dx+quiet*.031*sin(.45*t),row[1]+dy+quiet*.012*sin(.72*t),row[2])
    var looking=age<0. or echo or center_delay>0.
    var tilt=trim.y*(.114+.116*focus_amount if looking else .044)
    var yaw=trim.x*(.187+.222*focus_amount if looking else .068)
    eye.rotation=Vector3(row[3]+mid*(.026*trim.y+.022*bank.y)+quiet*(tilt+.004*sin(.323*t)),row[4]-mid*(.046*trim.x+.025*bank.x)-quiet*(.009*sin(t*.271)+yaw),row[5]-mid*.058*bank.x)
    eye.fov=row[6]
    sky.position=eye.position
    var loc=Vector3(row[7]+dx+.86*mid*trim.x,row[8]+dy+.438*mid*lift,row[9])
    var spin=Vector3(row[10]+mid*.16*bank.y,row[11]-.27*mid*bank.x,row[12]-.33*mid*bank.x)
    var wash=row[13]
    if embedded and age>=13.:
        var airborne:=into_the_hills(age,loc,spin)
        loc=airborne.origin
        spin=airborne.basis.get_euler()
        sky.position=eye.position
        wash=0.
    var scale_p=1.
    if age>=0. and not echo:
        if not embedded and not bench and image_dir=="" and center_delay<=0.:
            trace.append([age,loc,spin])
    elif echo:
        wash=1.-smoothstep(24.,25.34,age)
        var repeat_time=clamp((age-25.22)*1.63+.085,0.,24.)
        var past=pose(repeat_time)
        loc=Vector3(past[7],past[8],past[9])
        spin=Vector3(past[10],past[11],past[12])
        if trace.size()>1:
            var j=min(trace.size()-1,trace.bsearch_custom(repeat_time,func(p,target):return p[0]<target))
            var u=trace[max(j-1,0)]
            var w=trace[j]
            var a=clamp((repeat_time-u[0])/max(.00001,w[0]-u[0]),0.,1.)
            loc=u[1].lerp(w[1],a)
            spin=u[2].lerp(w[2],a)
        scale_p=1.-smoothstep(37.,39.,age)
        if age>=39.:
            loc=Vector3(row[7],row[8],row[9])
            spin=Vector3(row[10],row[11],row[12])
            scale_p=smoothstep(39.,40.,age)
    var aspect=get_viewport().get_visible_rect().size.aspect()
    if aspect<1.25:
        eye.fov+=min(20.,(1.25-aspect)*25.)
        if not echo and age>0. and (not embedded or age<18.):
            var amt=(1.-smoothstep(.35,1.06,aspect))*.86*smoothstep(.25,2.1,age)
            if embedded:amt*=1.-smoothstep(14.,18.,age)
            eye.quaternion=eye.quaternion.slerp(Basis.looking_at(loc-eye.position).get_rotation_quaternion(),amt)
    eye.fov*=1.-.35*focus_amount*quiet
    plane.position=loc
    plane.rotation=spin
    plane.visible=scale_p>.002
    plane.scale=Vector3.ONE*max(.001,scale_p)
    for mat in materials:
        mat.set_shader_parameter("clock_s",t)
        mat.set_shader_parameter("dissolve",wash)
        mat.set_shader_parameter("glider_p",loc)
    var entry:=1. if embedded else smoothstep(.12,1.8,t)
    for voice in sound:
        voice.volume_db=-75. if muted else linear_to_db(clamp(room_gain*entry*(.96-.16*mid),.0003,1.))

func study_menu(ui:CanvasLayer):
    study_panel=PanelContainer.new()
    ui.add_child(study_panel)
    study_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
    study_panel.grow_horizontal=Control.GROW_DIRECTION_BOTH
    study_panel.grow_vertical=Control.GROW_DIRECTION_BOTH
    var ink:=StyleBoxFlat.new()
    ink.bg_color=Color(.04,.12,.17,.93)
    ink.set_corner_radius_all(9)
    ink.set_content_margin_all(38.)
    study_panel.add_theme_stylebox_override("panel",ink)
    var column:=VBoxContainer.new()
    study_panel.add_child(column)
    column.add_theme_constant_override("separation",24)
    study_keys=Label.new()
    study_keys.add_theme_font_size_override("font_size",24)
    column.add_child(study_keys)
    study_locale=OptionButton.new()
    column.add_child(study_locale)
    study_locale.add_theme_font_size_override("font_size",23)
    for value in ["System","中文","English","日本語"]:study_locale.add_item(value)
    var config:=ConfigFile.new()
    if config.load("user://window.cfg")==OK:
        study_locale.select(clampi(int(config.get_value("display","language",0)),0,3))
    study_locale.item_selected.connect(func(which):
        study_locale.release_focus()
        config.set_value("display","language",which)
        config.save("user://window.cfg")
        translate_study()
    )
    translate_study()
    study_panel.hide()

func translate_study():
    var lang:String=OS.get_locale_language().to_lower() if study_locale.selected==0 else ["","zh","en","ja"][study_locale.selected]
    if lang=="ja":
        get_window().title="午後の風"
        study_locale.set_item_text(0,"自動")
        study_keys.text="午後の風   ·   幼い日の南の町\n\nクリックかスペースで紙飛行機を飛ばす　矢印かドラッグで操縦\nW S  速度　Q E  上下　V  ズーム　R  窓辺に戻る\nP  一時停止　M  サウンド　F  全画面　Esc / H  戻る\n\n言語"
        prompt.text="クリックかスペースで飛ばす　·　ドラッグで窓の外を見る　·　V  ズーム　·　Esc / H  メニュー"
        return
    var zh:=lang=="zh"
    get_window().title="午后的风" if zh else "Afternoon Breeze"
    study_locale.set_item_text(0,"跟随系统" if zh else "System")
    study_keys.text=("午后的风   ·   儿时的南国小城\n\n空格或轻点  放飞纸飞机     方向键或拖动  飞行\nW S  变速    Q E  升降    V  近看    R  回到窗前\nP  暂停    M  声音    F  全屏    Esc / H  返回\n\n语言" if zh else
        "Afternoon Breeze    ·    A southern town from childhood\n\nSpace or tap to launch. Steer with the arrows or drag.\nW S  Speed    Q E  Trim    V  Zoom    R  Back to the window\nP  Pause    M  Sound    F  Full screen    Esc / H  Back\n\nLanguage")
    prompt.text=("轻点或空格  放飞      ·      拖动  望向窗外      ·      V  近看      ·      Esc / H  菜单" if zh else
        "Click or press Space to launch    ·    Drag to look outside    ·    V  Zoom    ·    Esc / H  Menu")

func _input(e):
    if testing or exiting:return
    if study_panel and e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_ESCAPE,KEY_H]:
        study_panel.visible=not study_panel.visible
        prompt.visible=not study_panel.visible
        clear_hand()
        return
    if study_panel and study_panel.visible:return
    if e is InputEventMouseMotion and held:
        if press_origin.distance_to(e.position)>12.:release_candidate=false
        if not release_candidate:
            hand=(e.position-press_origin)/get_viewport().get_visible_rect().size*Vector2(4.4,-4.4)
            hand=hand.clamp(Vector2(-1.,-1.),Vector2.ONE)
    if e is InputEventMouseButton:
        if e.button_index==MOUSE_BUTTON_LEFT:
            if e.pressed:
                if pause:return
                press_origin=e.position
                held=true
                release_candidate=(perched())
            else:
                if release_candidate and held and press_origin.distance_to(e.position)<=12. and not pause and (perched()):launch()
                clear_hand()
        if e.pressed and (perched()):
            if e.button_index==MOUSE_BUTTON_WHEEL_UP:close_up=true
            if e.button_index==MOUSE_BUTTON_WHEEL_DOWN:close_up=false
    if e is InputEventKey and e.pressed and not e.echo:
        match e.keycode:
            KEY_SPACE:
                if not pause and (perched()):launch()
            KEY_V:close_up=not close_up
            KEY_M:muted=not muted
            KEY_R:rewind()
            KEY_P:pause=not pause;clear_hand()
            KEY_F:get_window().mode=Window.MODE_WINDOWED if get_window().mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN

func rewind():
    reset_drift()
    s=-1.
    center_delay=0.
    focus_amount=0.
    trace.clear()
    trim=Vector2.ZERO
    pause=false
    clear_hand()
    close_up=false
    pace=1.

func clear_hand():
    held=false
    release_candidate=false
    hand=Vector2.ZERO

func reset_drift():
    drift_x.reset()
    drift_y.reset()
    bank=Vector2.ZERO

func launch():
    return_side=-1.
    reset_drift()
    clear_hand()
    close_up=false
    gaze=trim
    held_zoom=focus_amount
    center_delay=.49 if focus_amount>.004 or trim.length()>.045 else 0.
    trace.clear();s=0.;pace=1.;show_tip=false;pause=false

func key(a,b):
    if embedded:return float(down.has(a) or down.has(b))
    return float(Input.is_key_pressed(a) or Input.is_key_pressed(b))

func _process(dt):
    if exiting or not shots.is_empty():return
    if bench:
        sample_frame()
        return
    if movie:
        elapsed=sim_frame/60.
        s=elapsed-5.
        if s<0.:s=-1.
        sim_frame+=1
    else:
        dt=minf(dt,.066)
        var stopped=pause or (study_panel and study_panel.visible) or not get_window().has_focus()
        for voice in sound:voice.stream_paused=stopped
        if stopped:
            clear_hand()
            return
        advance(dt)
    draw_frame(elapsed,s)

func advance(dt):
    elapsed+=dt
    focus_amount=lerpf(focus_amount,1. if close_up and (perched()) else 0.,1.-exp(-dt*4.0))
    if center_delay>0.:
        center_delay=maxf(0.,center_delay-dt)
        var weight=smoothstep(0.,.49,center_delay)
        trim=gaze*weight
        focus_amount=held_zoom*weight
        prompt.modulate.a=0.
        return
    var vertical:float=key(KEY_Q,KEY_Q)-key(KEY_E,KEY_E) if s>=0. else key(KEY_UP,KEY_W)-key(KEY_DOWN,KEY_S)
    steering=Vector2(key(KEY_RIGHT,KEY_D)-key(KEY_LEFT,KEY_A),vertical)
    if steering.is_zero_approx():steering=hand
    if s>=0. and s<flight_end:
        # Aircraft bank reflects motion, not distance from the original path.
        var authority:=smoothstep(1.24,2.37,s)
        trim.x=drift_x.step(dt,steering.x,.84*authority,1.)
        trim.y=drift_y.step(dt,steering.y,1.09*authority,1.,false,6.65)
        bank=Vector2(drift_x.velocity/.84,drift_y.velocity/1.09)
    else:
        trim=trim.lerp(steering,1.-exp(-dt*2.8))
        bank=Vector2.ZERO
    var goal=1.+.23*key(KEY_UP,KEY_W)-.26*key(KEY_DOWN,KEY_S)
    pace=lerpf(pace,goal,1.-exp(-2.4*dt))
    if s>=0.:
        var was_flying:=s<flight_end
        s+=dt*(pace if was_flying else 1.)
        if embedded:s=minf(s,flight_end)
        if was_flying and s>=flight_end and not embedded:
            # Remember which side of the valley the player chose before
            # resetting the steering for the view back from the window.
            return_side=1. if trim.x>.063 else -1.
            trim=Vector2.ZERO;reset_drift();clear_hand()
    if s>40. and not embedded:s=-1.;trace.clear()
    prompt.modulate.a=1.-smoothstep(5.,8.,elapsed) if show_tip else 0.

func captures():
    await get_tree().process_frame
    for sec in shots:
        draw_frame(5.+sec,sec)
        for n in 3: await RenderingServer.frame_post_draw
        var im=get_viewport().get_texture().get_image()
        var path=image_dir+"/frame-%05d.png"%roundi(sec*100.)
        im.save_png(path)
        print(path," ",im.get_size()," tris ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
    get_tree().quit()

func sample_frame():
    var now=Time.get_ticks_usec()
    var vid=get_viewport().get_viewport_rid()
    if sim_frame>120:
        times.append((now-last_tick)/1000.)
        gpu_lat.append(RenderingServer.viewport_get_measured_render_time_gpu(vid))
        tally.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
    if sim_frame==120:resolution=Vector2i(get_viewport().get_texture().get_size())
    last_tick=now
    if times.size()>=1440:
        var f=FileAccess.open(benchmark_path,FileAccess.WRITE)
        f.store_string(JSON.stringify({"method":RenderingServer.get_current_rendering_method(),"driver":RenderingServer.get_current_rendering_driver_name(),"device":RenderingServer.get_video_adapter_name(),"pixels":[resolution.x,resolution.y],"frames_ms":times,"gpu_ms":gpu_lat,"triangles":tally}))
        print("Benchmark ",times.size()," samples ",resolution)
        get_tree().quit()
        return
    var sec=max(0.,(sim_frame-120.)/60.)
    draw_frame(5.+sec,sec)
    sim_frame+=1

func _notification(what):
    if embedded:return
    if what==NOTIFICATION_APPLICATION_FOCUS_OUT:clear_hand()
    if what==NOTIFICATION_WM_CLOSE_REQUEST and not testing:leave()

func leave():
    if exiting:return
    exiting=true
    var fade=create_tween().set_parallel()
    for voice in sound:
        fade.tween_property(voice,"volume_db",-75.,.09)
    await fade.finished
    for voice in sound:
        voice.stream_paused=false
        voice.stop()
        voice.stream=null
    # Give the audio mixer time to release active Vorbis playbacks.
    await get_tree().create_timer(.14).timeout
    get_tree().quit()
