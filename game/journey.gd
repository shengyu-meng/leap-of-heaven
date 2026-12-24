extends Node3D
const Book=preload("res://sky/collection.gd")
const Course=preload("res://story/course.gd")
const Memento=preload("res://story/memento.gd")
const WindowScene=preload("res://story/afternoon.gd")
const Air=preload("res://story/thermal.gd")
const LIGHT_TIME:=1.18
const ROOM_GAIN:=.866
const ACROSS:=.38
var dream:=Node3D.new()
var updraft:=preload("res://sky/updraft.gd").new()
var uplands:=preload("res://sky/uplands.gd").new()
var home_clouds:=preload("res://sky/particles.gd").new()
var vapor:=preload("res://sky/vapor.gd").new()
var keeper:=preload("res://actors/guardian.gd").new()
var butterflies:=preload("res://sky/butterflies.gd").new()
var letters:=preload("res://sky/letters.gd").new()
var lens:=preload("res://story/lens.gd").new()
var town:=preload("res://sky/city.gd").new()
var girl:=preload("res://actors/pilot.gd").new()
var keys:=preload("res://story/controls.gd").new()
var guide:=preload("res://story/breath.gd").new()
var score:=preload("res://sound/score.gd").new()
var board:=Node3D.new()
var window:=WindowScene.new()
var flight:Course
var landing:Course
var airlight:=preload("res://sky/airlight.gd").new()
var memory:=Memento.new()
var budget:=preload("res://story/budget.gd").new()
var profile_hardware:=false
var menu:=preload("res://story/chapters.gd").new()
var leaving:=false
var daydream:=true
var navigation:=-1.
var dusk:=0.
var light:=0.
# A continuous flight through the cloud. The crossing clock is shared
# with the previous camera and is paused by the menu or focus loss.
const WINDOW_PAUSE:=Air.SUMMIT-Air.EASE-LIGHT_TIME
var cloud_gate:=false
var sill_gate:=false
var gateway_start:=0.
var passage:=preload("res://sky/threshold.gd").new()
var farewell:=0.
var suspended:=false
var lost_focus:=false
var muted:=false
var clock:=0.
var testing:=false
var ending:=false
var homecoming:=false
var recorder
var stopped:bool:
    get:return suspended or lost_focus
var in_transit:bool:
    get:return navigation>=0.

func _ready():
    var args:=OS.get_cmdline_user_args()
    testing=not args.is_empty()
    profile_hardware=not testing or "frame-budget" in args
    muted="silent" in args
    if testing:recorder=preload("res://story/rehearsal.gd").new()
    get_tree().auto_accept_quit=false
    var book:=Book.new()
    flight=Course.new(book.source.route)
    landing=Course.new(flight.paths)
    if not testing:
        memory.suggest(DisplayServer.screen_get_size(get_window().current_screen),OS.has_feature("mobile"))
        memory.restore(flight)
        muted=memory.muted
    # Automated recordings are portable between systems and do not
    # override the saved choice. Ordinary sessions read the OS setting.
    if testing:
        memory.pixel_clouds="one-ray" in args
        if "english" in args:memory.language.system="en"
        elif "japanese" in args:memory.language.system="ja_JP"
        elif not "system-locale" in args:memory.language.system="zh"
    guide.language=memory.language
    localize_title()
    add_child(dream)
    dream.add_child(lens)
    lens.near=.037
    lens.far=1800.
    var environment:=Environment.new()
    environment.background_mode=Environment.BG_COLOR
    environment.background_color=Color(.035,.046,.085)
    environment.tonemap_mode=Environment.TONE_MAPPER_LINEAR
    lens.environment=environment
    dream.add_child(town)
    town.setup(book,lens)
    dream.add_child(board)
    dream.add_child(girl)
    add_child(butterflies)
    dream.add_child(letters)
    letters.setup(flight)
    girl.setup(book,board)
    dream.add_child(keeper)
    dream.add_child(vapor)
    uplands.setup(book,vapor.field)
    print("Dream ",book.triangles," faces")
    book.release()
    window.visible=false
    window.embedded=true
    window.down=keys.down
    window.muted=muted
    add_child(window)
    for material in window.materials:
        if material.shader!=window.foliage:material.set_shader_parameter("skylight",town.skybox)
        if material.shader==window.shader:material.set_shader_parameter("plaster",town.street.get_shader_parameter("patina_map"))
    window.add_child(uplands)
    window.add_child(updraft)
    updraft.setup(window,letters.terns[0])
    add_child(passage)
    passage.setup(vapor.field)
    letters.borrow(window.plane,lens)
    window.add_child(home_clouds)
    home_clouds.populate([],true)
    for clouds in [town.cloudscape,home_clouds]:
        clouds.ink.set_shader_parameter("eddies",vapor.field)
    lens.make_current()
    add_child(score)
    add_child(guide)
    guide.add_child(menu)
    if not "direct-clouds" in args:airlight.install(lens,town,vapor)
    # Captures control presentation with engine flags. A normal session
    # and the paced replay both use the same player-side switch.
    if not testing or "player-sync" in args:
        apply_sync()
    else:memory.vsync=DisplayServer.window_get_vsync_mode()!=DisplayServer.VSYNC_DISABLED
    apply_display()
    guide.hidden=testing
    if not testing:
        if memory.at_window:
            homecoming=true
            other_side()
        show_menu(true)
    Engine.max_fps=8 if lost_focus and not testing else 60
    paint()
    if testing:recorder.setup(self,args)
    if not "mix-only" in args:town.lake.prime()

func localize_title():
    guide.translate()
    menu.translate(memory.language)
    get_window().title=memory.language.NAMES[memory.language.index]

func apply_sync():
    if DisplayServer.get_name()=="headless":return
    var mode:=DisplayServer.VSYNC_ENABLED if memory.vsync else DisplayServer.VSYNC_DISABLED
    if DisplayServer.window_get_vsync_mode()!=mode:DisplayServer.window_set_vsync_mode(mode)
    memory.vsync=DisplayServer.window_get_vsync_mode()!=DisplayServer.VSYNC_DISABLED

func apply_display():
    var size:Vector2i=Memento.SIZES[memory.resolution]
    get_window().content_scale_size=size
    budget.configure(size,memory.aa,memory.pixel_clouds,memory.automatic and profile_hardware)
    apply_level()
    guide.display(size)

func apply_level():
    # Native UI and preferred output never change under load. Only the
    # 3D buffers, matching reflections and current-frame cloud rays adapt.
    var screen:=get_window()
    var level:=budget.now
    var aa:int=level.aa
    var pixels:Vector2i=level.pixels
    var scale:float=level.scale
    # On Metal, changing the upscaler on the first slow frame can stall
    # the render thread. Keep the FSR path ready at native scale, where it
    # is bypassed. Only change the internal size during automatic steps.
    screen.scaling_3d_mode=Viewport.SCALING_3D_MODE_FSR if budget.active else Viewport.SCALING_3D_MODE_BILINEAR
    screen.fsr_sharpness=.38
    screen.scaling_3d_scale=scale
    town.lake.size=Vector2i(Vector2(pixels)*.4)
    town.scene_film.set_shader_parameter("fogScale",[28.,34.,40.][memory.resolution])
    screen.msaa_3d=[Viewport.MSAA_DISABLED,Viewport.MSAA_DISABLED,
        Viewport.MSAA_2X,Viewport.MSAA_4X,Viewport.MSAA_4X,Viewport.MSAA_8X][aa]
    screen.screen_space_aa=Viewport.SCREEN_SPACE_AA_FXAA if aa in [1,4] else Viewport.SCREEN_SPACE_AA_DISABLED
    airlight.precision(level.pixel)
    if window.eye.current:airlight.prepare_return(pixels)
    menu.live_setting=level
    menu.queue_redraw()

func update_budget():
    if not budget.active:return
    if stopped or menu.visible or in_transit or not get_window().can_draw():
        if budget.previous>0:budget.suspend()
        return
    if budget.step(Time.get_ticks_usec(),daydream):apply_level()

func cycle_option(key:String,change:int):
    match key:
        "language":
            var language:=memory.language
            var choices:=language.CHOICES
            language.preference=choices[posmod(choices.find(language.preference)+change,choices.size())]
            localize_title()
        "resolution","aa":
            if key=="resolution":memory.resolution=posmod(memory.resolution+change,Memento.SIZES.size())
            else:memory.aa=posmod(memory.aa+change,Memento.MODES.size())
            apply_display()
        "clouds":
            memory.pixel_clouds=not memory.pixel_clouds
            apply_display()
        "adaptive":
            memory.automatic=not memory.automatic
            apply_display()
        "vsync":
            memory.vsync=not memory.vsync
            apply_sync()
        "sound":
            muted=not muted
            window.muted=muted
            menu.muted=muted
            if not menu.visible:guide.notice("muted" if muted else "unmuted")
        "fullscreen":
            var full:=get_window().mode==Window.MODE_FULLSCREEN
            get_window().mode=Window.MODE_WINDOWED if full else Window.MODE_FULLSCREEN
    menu.queue_redraw()
    save()

func clear_input():
    keys.clear()
    flight.cancel()
    lens.intended=Vector2.ZERO
    window.clear_hand()

func _input(e):
    if leaving or not is_node_ready():return
    if testing and recorder.controlled and not recorder.injecting:return
    handle(e)

func show_menu(title_screen:=false):
    var pending:=flight.queue
    clear_input()
    flight.queue=pending
    menu.open(flight,not daydream,memory,muted,daydream and not flight.busy and not in_transit,not title_screen)
    if not title_screen:
        score.pause(true)
        for voice in window.sound:voice.stream_paused=true
    guide.update(0.,0.,dusk,true,false,false)

func viewpoint(awake:bool):
    dream.visible=not awake
    window.visible=awake
    if awake:
        if not window.eye.current:window.eye.make_current()
        if town.lake.active:town.lake.update(flight)
    elif not lens.current:lens.make_current()

func select_chapter(index:int):
    var frozen:=menu.visible and menu.paused
    var looking_home:=menu.visible and menu.scene==Course.HOME
    menu.hide()
    menu.confirming=false
    viewpoint(not daydream)
    if index<0:
        if frozen:
            suspended=false
            return
        paint()
        return
    # An explicit destination supersedes either half of a pending crossing.
    # A cancelled menu above leaves its time, destination and pause intact.
    suspended=false
    cloud_gate=false
    sill_gate=false
    navigation=-1.
    light=0.
    # Confirming the preselected window after relaunch keeps the
    # fifth chapter complete. A deliberate detour still has its own swing.
    homecoming=index==Course.HOME and memory.at_window
    farewell=0.
    if index<Course.HOME:flight.chapter=index
    if daydream==(index==Course.HOME):
        if looking_home==(index==Course.HOME):
            other_side()
            navigation=1.46
            light=smoothstep(0.,.98,2.-navigation)
        else:crossing(false)
    else:
        rewind()
        paint()
    if index==Course.HOME and not daydream:guide.arrive(index)
    if index<Course.HOME:
        guide.arrive(index)
        guide.tip("launch",5.)
    save()

func reset_record():
    if not menu.can_clear:return
    flight.chapter=Course.CITY
    flight.turns=0
    flight.bonds=0
    flight.side=1
    memory.visited=false
    rewind()
    save()
    show_menu()
    menu.turn_page(menu.SETTINGS)

func handle(e:InputEvent):
    var press:bool=e is InputEventKey and e.pressed and not e.echo
    if press and (e.meta_pressed or e.ctrl_pressed):return
    if press and e.keycode in [KEY_M,KEY_F] and not menu.confirming:
        cycle_option("sound" if e.keycode==KEY_M else "fullscreen",1)
        return
    if menu.visible:
        var result:=menu.pick(e)
        if result==menu.CHANGE:cycle_option(menu.OPTIONS[menu.cursor],menu.delta)
        elif result==menu.RESET:reset_record()
        elif result!=menu.NONE:select_chapter(result)
        return
    if press:
        match e.keycode:
            KEY_ESCAPE,KEY_H,KEY_B:
                show_menu()
                return
            KEY_P:
                suspended=not suspended
                clear_input()
                return
    if stopped or in_transit:return
    if e is InputEventKey and e.pressed and not e.echo:
        match e.keycode:
            KEY_N:
                if daydream and not flight.busy:select_chapter((flight.chapter+1)%Course.HOME)
                return
            KEY_ENTER,KEY_KP_ENTER:
                if not daydream and ending:crossing()
                return
            KEY_TAB:
                crossing()
                return
            KEY_R:
                rewind()
                return
            KEY_C:
                if daydream:lens.reset_look()
                return
            KEY_V:
                if daydream:
                    lens.toggle(flight)
                else:window.close_up=not window.close_up
                return
    if daydream:
        keys.accept(e,flight,lens,get_viewport().get_visible_rect().size)
    else:
        if e is InputEventKey:
            if e.pressed:keys.down[e.keycode]=true
            else:keys.down.erase(e.keycode)
            if e.keycode!=KEY_SPACE:return
        var perch:=window.perched()
        window._input(e)
        if perch and window.s==0.:
            ending=false
            guide.tip("")

func rewind():
    farewell=0.
    guide.arrival=10.
    clear_input()
    if not in_transit:
        light=0.
        if daydream:
            for voice in window.sound:voice.stop()
    score.damp()
    flight.reset()
    flight.effort=0.
    lens.recenter()
    window.rewind()
    ending=false
    guide.clear_wind()
    guide.tip("again" if daydream else "release",3.)

func crossing(deliver:=true):
    if in_transit:return
    cloud_gate=deliver and not daydream and ending
    sill_gate=false
    if cloud_gate:
        gateway_start=window.s
        homecoming=true
        memory.visited=true
        window.close_up=false
    navigation=0.
    farewell=0.
    dusk=flight.night
    if daydream:
        for voice in window.sound:
            voice.volume_db=-76.
            voice.play()
    guide.tip("")
    clear_input()

func other_side():
    var echo:=not daydream and homecoming and cloud_gate
    if not daydream and homecoming:
        flight.chapter=Course.CITY
        homecoming=false
    daydream=not daydream
    rewind()
    save()
    if echo:
        flight.letter_time=0.
        flight.letter_side=window.return_side
        guide.tip("")
    town.lake.update(flight)
    dream.visible=daydream
    window.visible=not daydream
    if daydream:
        lens.make_current()
        guide.arrive(flight.chapter)
    else:
        window.eye.make_current()
        airlight.prepare_return(budget.now.pixels)
        guide.arrive(Course.HOME)
        window.elapsed=LIGHT_TIME
        window.room_gain=ROOM_GAIN*ACROSS
        window.draw_frame(window.elapsed,-1.)
        for voice in window.sound:
            if not voice.playing:voice.play()
        guide.tip("window",5.6)

func save():
    memory.at_window=not daydream and homecoming
    if not testing:memory.store(flight,muted)

func advance(dt:float):
    clock+=dt
    if in_transit:
        var previous:=navigation
        navigation+=dt/LIGHT_TIME
        if previous<1. and navigation>=1.:other_side()
        light=0. if cloud_gate or sill_gate else smoothstep(0.,.98,1.-absf(navigation-1.))
        if navigation>=2.:
            navigation=-1.
            cloud_gate=false
            sill_gate=false
            light=0.
            if daydream and flight.letter_time<0.:
                for voice in window.sound:voice.stop()
    if daydream:
        var departed:=flight.flying
        if keys.step(dt,flight,lens):
            clear_input()
            if not in_transit:
                if flight.chapter==Course.STARS:
                    # The paper stays in view while the morning opens
                    # onto the room. There is no second playable swing.
                    homecoming=true
                    crossing()
                    sill_gate=true
                    navigation=1.
                    light=0.
                    other_side()
                else:
                    flight.chapter+=1
                    light=0.
                    guide.arrive(flight.chapter)
                    guide.tip("next",7.)
                save()
        elif not departed and flight.flying and not in_transit:
            var shown:=flight.chapter==Course.CITY and flight.turns>0
            guide.tip("" if shown else "flight_"+str(flight.chapter),4.6)
        if not in_transit and flight.fall>0.:
            light=flight.returning
            dusk=flight.night
            if light>=1. and flight.age>=0.:
                rewind()
                light=1.
                guide.tip("terns" if flight.guided_wind else "sink",5.4)
        elif not in_transit:light=maxf(0.,light-dt*.88)
        guide.follow(flight,dt)
    else:
        var entering:=1.-smoothstep(1.,1.94,navigation) if sill_gate else light
        window.room_gain=ROOM_GAIN*lerpf(1.,ACROSS,entering)*(1.-.951*smoothstep(10.,31.,window.s))
        if cloud_gate:
            window.s=lerpf(gateway_start,Air.SUMMIT,navigation)
            window.elapsed+=dt
        else:
            var previous:=window.s
            window.advance(dt)
            if previous<13.83 and window.s>=13.83:guide.tip("rise",4.88)
            if not in_transit and window.s>=Air.EASE:
                if not ending:
                    ending=true
                    memory.visited=true
                    save()
                farewell=window.s-Air.EASE
                if farewell>=WINDOW_PAUSE:crossing()

func mix_sound(dt:float):
    score.pause(stopped or menu.visible)
    if stopped or menu.visible:return
    var level:=.0 if muted else .91
    if daydream and (in_transit or flight.letter_time>=0.):
        var room:=light
        if flight.letter_time>=0. and (not in_transit or navigation>=1.):
            room=.105*(1.-smoothstep(0.,3.81,flight.letter_time))
        for voice in window.sound:
            voice.volume_db=score.gain(0. if muted else ROOM_GAIN*ACROSS*.96*room)
            if room<=0. and not in_transit and voice.playing:voice.stop()
    var away:=smoothstep(88.03,91.99,flight.age) if daydream and flight.chapter==Course.STARS else 0.
    score.update(flight,dt,level*(1.-light)*(1.-away),not daydream)
    if not daydream:score.over_hills(window.s,window.current.flair,window.current.caught,level)

# Rebase every foreground point at once. The board, the street, the
# reflections and the camera remain in the destination coordinates through
# seating, menu previews and the next launch. Keep gameplay and its save
# on the departing leg until the hands are on the ropes.
func shore(j:Course)->Course:
    if not j.docking:return j
    landing.t=j.t
    landing.chapter=j.district
    landing.turns=j.turns+1
    landing.side=-j.side if j.together>=3.2 else j.side
    landing.distance=j.distance-Course.WIDTH
    landing.altitude=j.altitude
    landing.x=j.world_x-landing.channel(landing.distance)
    landing.shade_override=j.night
    landing.showers_override=j.rain
    return landing

# A recording can supply a second camera move. Run it before submitting
# the reflected camera, transparent layers and depth-tested cloud rays.
func paint(framing:=Callable()):
    if menu.visible and menu.paused:return
    var j:Course=menu.preview if menu.visible else flight
    var awake:=menu.scene==Course.HOME if menu.visible else not daydream
    viewpoint(awake)
    var moment:=-10.
    if not menu.visible:
        if not awake and j.letter_time>=0.:moment=j.letter_time
        if awake:moment=window.s-Air.SUMMIT
    var sunrise:=not menu.visible and not awake and j.chapter==Course.STARS and j.age>Course.END-4.
    var landing_paper:=not menu.visible and awake and sill_gate
    if sunrise:moment=j.age-Course.END
    if landing_paper:moment=(navigation-1.)*LIGHT_TIME
    passage.drift(moment,sunrise or landing_paper)
    var paper_light:=0.
    if landing_paper:paper_light=1.-smoothstep(.12,1.,moment)
    elif not menu.visible and not sunrise:
        paper_light=smoothstep(-2.94,-.25,moment)*(1.-smoothstep(.18,1.82,moment))
    window.plane.material_override.set_shader_parameter("passage_light",paper_light)
    if not awake:
        lens.frame(j,board,girl,keeper,menu.visible)
        if framing.is_valid():framing.call(lens,j)
        var land:=shore(j)
        town.update(land,lens.position,j.pass_cloud)
        letters.update(land,girl.position)
        butterflies.fly(land.chapter,land.age,land.t,girl.position,land.wake,land.side)
        # The summit veil hides everything past 3.97 m for the first
        # 90 ms. Keep the wing lit and restore the deep layers in stages.
        # Changing visibility here would reorder translucent clouds.
        var veiled:=moment>=0. and moment<.09 and j.letter_time>=0.
        if veiled and moment<.058:town.cloudscape.ink.set_shader_parameter("weight",0.)
        vapor.update(land,keeper,veiled)
        town.breeze.update(land,girl,lens.position)
        airlight.weather(lens,town,vapor,land,veiled and moment<.044)
    else:
        var hour:=j.t if menu.visible else window.elapsed
        window.draw_frame(hour,-1. if menu.visible else window.s)
        if framing.is_valid():
            framing.call(window.eye,j)
            window.sky.position=window.eye.position
        var age:float=-1. if menu.visible else window.s
        if landing_paper:
            var aloft:=window.eye.transform*Air.alight(moment,window.eye.fov)
            window.plane.transform=aloft.interpolate_with(window.plane.transform,smoothstep(.05,1.045,moment))
            for surface in window.materials:
                surface.set_shader_parameter("glider_p",window.plane.position)
        butterflies.fly(Course.HOME,age,hour,window.plane.position,window.current.contact,window.return_side)
        updraft.carry(age)
        uplands.breeze(hour,age)
        home_clouds.weather(hour,0.,window.eye.position)
        home_clouds.ink.set_shader_parameter("climbing",smoothstep(13.,28.,age))

func _process(dt):
    if leaving:return
    if testing and recorder.controlled:
        recorder.process(self)
        return
    update_budget()
    dt=minf(dt,.066)
    if not lost_focus and (menu.visible or not suspended):
        if not menu.visible:advance(dt)
        else:menu.stroll(dt)
        paint()
    mix_sound(dt)
    for voice in window.sound:
        voice.stream_paused=stopped or menu.visible
    guide.update(0. if stopped else dt,light,dusk,menu.visible,suspended,flight.ready)

func _notification(what):
    if what==NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready():leave()
    if testing and not "focus-test" in OS.get_cmdline_user_args():return
    if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
        menu.confirming=false
        lost_focus=true
        # The scene stops advancing, but a visible Metal window can still
        # consume a complete render each tick behind the active window.
        if is_node_ready():
            Engine.max_fps=8
            clear_input()
    if what==NOTIFICATION_APPLICATION_FOCUS_IN:
        lost_focus=false
        if is_node_ready():Engine.max_fps=60

func _exit_tree():
    airlight.close(lens)

func settle_sound():
    for voice in window.sound+score.voices:
        voice.stream_paused=false
        voice.stop()
        voice.stream=null

func leave():
    if leaving:return
    leaving=true
    var fade:=create_tween().set_parallel()
    var all:=window.sound+score.voices
    for voice in all:fade.tween_property(voice,"volume_db",-75.,.09)
    await fade.finished
    settle_sound()
    # The mixer drains on a wall clock. At uncapped frame rates, one
    # long export/write frame can eat a whole simulation-time timer.
    var since:=Time.get_ticks_usec()
    for n in 120:
        await get_tree().process_frame
        if n>=12 and Time.get_ticks_usec()-since>=225000:break
    get_tree().quit()
