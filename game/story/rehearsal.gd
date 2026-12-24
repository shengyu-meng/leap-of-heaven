extends RefCounted
# Replays use the game's own events. None write personal progress.
# Time out only after five complete routes at the current cruising pace,
# the waits on the swings and the childhood flight.
const Course=preload("res://story/course.gd")
const TOUR_LIMIT:=5.*Course.END/Course.Pace.CRUISE+120.
var controlled:=false
var stills:=""
var times:PackedFloat64Array
var flags:PackedStringArray
var previous:={}
var returned:=false
var reel:=false
var frame:=0
var length:=9000
var survey
var audit:=false
var injecting:=false
var portrait:=false
var showcase:=false
var rig:=false
var orbiting:=false
var departure:=2.
var pump_time:=1.
var tour:=false
var start_at:=0
var mix_only:=false
var last_stop:=-1

func setup(game,args:PackedStringArray):
    # macOS may issue focus-out before _ready. A deterministic input
    # replay must not inherit that state. Interactive sessions still pause.
    game.lost_focus=false
    flags=args
    for opt in args:
        if opt.begins_with("pump="):pump_time=clampf(opt.substr(5).to_float(),.6,12.)
        if opt.begins_with("start="):start_at=opt.substr(6).to_int()
        if opt.begins_with("frames="):length=opt.substr(7).to_int()
        if opt.begins_with("measure="):survey=preload("res://story/samples.gd").new(game,opt.substr(8))
        if opt.begins_with("shots="):stills=opt.substr(6)
        if opt.begins_with("times="):times=opt.substr(6).split_floats(",")
    if "qhd" in args or "uhd" in args:
        game.memory.resolution=2 if "uhd" in args else 1
        game.memory.aa=4 if "fxaa" in args else 3
        game.apply_display()
    tour="tour" in args
    mix_only="mix-only" in args
    if mix_only:
        game.get_window().content_scale_size=Vector2i(160,90)
        game.get_window().disable_3d=true
        game.town.lake.render_target_update_mode=SubViewport.UPDATE_DISABLED
    audit="audit" in args
    reel="movie" in args
    portrait="portrait" in args
    showcase="company" in args
    rig="guest" in args
    controlled=stills!="" or reel or survey!=null or audit
    game.guide.hidden=not "guide" in args
    if "express" in args:game.flight.chapter=1
    if "isles" in args:game.flight.chapter=2
    if "mirror" in args:game.flight.chapter=3
    if "stars" in args:game.flight.chapter=4
    if "menu" in args or "legend" in args:game.show_menu(true)
    if "legend" in args:game.menu.turn_page(game.menu.SETTINGS)
    if "titles" in args:
        game.guide.show_titles=true
        game.guide.arrive(game.flight.chapter)
    if "moon" in args:game.flight.turns=3
    if rig:
        game.flight.turns=4
        game.flight.bonds=2
    if "home" in args:
        game.other_side()
    if "exit-check" in args:
        game.get_tree().create_timer(1.2).timeout.connect(game.leave)
    if controlled:
        Engine.max_fps=60 if "paced" in args else 0
        print("Replay focused ",game.get_window().has_focus()," drawable ",game.get_window().can_draw()," cap ",Engine.max_fps)
    if stills!="":call_deferred("photo",game)

func key(game,k:int,value:bool):
    if previous.get(k,false)==value:return
    var e:=InputEventKey.new()
    e.keycode=k
    e.pressed=value
    if audit:
        injecting=true
        game.get_viewport().push_input(e,true)
        injecting=false
    else:game.handle(e)
    previous[k]=value

func tick(game,dt:float):
    var f=game.flight
    var t:float=game.clock
    if game.menu.visible:
        game.clock+=dt
        if "browse" in flags:game.menu.selected=mini(5,int(game.clock/2.))
        game.menu.stroll(dt)
        return
    if not game.in_transit:
        if game.daydream:
            var s:float=f.age
            # Visit the window in the short regression reel.
            if f.turns==1 and f.chapter==1 and t>93.8 and not returned and not "stay" in flags and not tour and not game.memory.visited:
                key(game,KEY_TAB,true)
                key(game,KEY_TAB,false)
            var launch_at:=departure
            if tour and f.turns>=5:launch_at=1e6
            if "arcade" in flags:
                launch_at=9.
                var turn:=smoothstep(.65,2.9,t)-2.*smoothstep(3.4,6.3,t)+smoothstep(6.75,9.,t)
                game.lens.yaw=turn*.55
                game.lens.radius=5.72-.72*absf(turn)
            if "profile-roll" in flags and s>11.:
                game.lens.yaw=1.14
                game.lens.radius=4.58
            key(game,KEY_SPACE,(t>=launch_at and t<launch_at+pump_time and not rig) or (showcase and s>=18. and s<18.13 and not "find-current" in flags))
            if portrait or (showcase and not "rear" in flags):
                key(game,KEY_V,(portrait and t>=.17 and t<.26) or
                    (s>=10. and s<10.12) or (s>=32. and s<32.12) or
                    (s>=47.86 and s<48.) or (s>=60. and s<60.13))
            if "gate-test" in flags and s>=73.:
                game.lens.radius=9.3
                game.lens.yaw=sin((s-73.)*.51)*2.28
                game.lens.pitch=.4
            if showcase:
                var gap:Vector2=f.current(s+.27)-Vector2(f.lateral.goal,f.vertical.goal)
                if "find-current" in flags:
                    # Coast into the lee, then respond to the terns with one
                    # horizontal correction. Altitude and throttle stay free.
                    if s<17.:gap=Vector2.ZERO
                    elif s<23.:gap=Vector2(f.tern_side if s<17.61 else 0.,0.)
                    gap.y=0.
                if "demo" in flags:
                    # Delay the first correction, then show the mouse orbit
                    # and wheel while the keys keep following the current.
                    if s<12.35:gap=Vector2.ZERO
                    var held:=s>21.8 and s<25.7
                    key(game,KEY_C,s>27. and s<27.3)
                    if held!=orbiting:
                        var mouse:=InputEventMouseButton.new()
                        mouse.button_index=MOUSE_BUTTON_LEFT
                        mouse.position=Vector2(1390.,520.)
                        mouse.pressed=held
                        game.handle(mouse)
                        var wheel:=InputEventMouseButton.new()
                        wheel.pressed=true
                        wheel.button_index=MOUSE_BUTTON_WHEEL_UP if held else MOUSE_BUTTON_WHEEL_DOWN
                        for notch in 3:game.handle(wheel)
                        orbiting=held
                    if held:
                        var motion:=InputEventMouseMotion.new()
                        motion.position=Vector2(1390.,520.)-Vector2(861.,74.)*smoothstep(21.8,24.,s)
                        game.handle(motion)
                if "low-pass" in flags and s>=17. and s<65.:
                    if (s>=22. and s<27.) or (s>=37. and s<43.) or s>=54.:gap.y=-1.
                    if s>=23. and s<24.21:gap.x=-f.side
                    if s>=24.21 and s<25.16:gap.x=0.
                key(game,KEY_RIGHT,gap.x>.35)
                key(game,KEY_LEFT,gap.x<-.35)
                key(game,KEY_Q,("hands" in flags and s>=8.7 and s<9.4))
                key(game,KEY_E,("hands" in flags and s>=12.8 and s<14.) or ("low-pass" in flags and gap.y<-.9))
                key(game,KEY_UP,"hands" in flags and s>=22.6 and s<26.)
                key(game,KEY_DOWN,"hands" in flags and s>=16. and s<22.)
            if "edge" in flags:
                key(game,KEY_LEFT,s>0.)
                key(game,KEY_E,s>0.)
        else:
            var age:float=game.window.s
            var room:float=game.window.elapsed
            key(game,KEY_SPACE,room>=4.73 and room<4.84)
            if showcase and not game.ending:
                if age<13.7:
                    key(game,KEY_LEFT,age>=6.2 and age<6.84)
                    key(game,KEY_Q,age>=4.32 and age<4.71)
                    key(game,KEY_RIGHT,age>=12.3 and age<13.52 and not "west" in flags)
                    key(game,KEY_E,age>=10. and age<10.69)
                else:
                    var path:=preload("res://story/thermal.gd").centre(age+.04)
                    if "west" in flags and age>36.:path.x=-.56
                    var x:float=path.x-game.window.drift_x.goal
                    var y:float=path.y-game.window.drift_y.goal
                    key(game,KEY_LEFT,x<-.113)
                    key(game,KEY_RIGHT,x>.113)
                    key(game,KEY_Q,y>.128)
                    key(game,KEY_E,y<-.128)
            # Record the transition itself. Do not press a key to help the
            # story advance during the play-through.
            if game.ending:returned=true
    var old_turns:int=f.turns
    var far_bank:bool=f.docking
    game.advance(dt)
    if tour and not far_bank and f.docking:
        print("Far bank ",f.district+1," at ",snappedf(game.clock,.001))
    if tour and old_turns!=f.turns:departure=game.clock+3.18
    if tour:
        var scene:int=f.chapter if game.daydream else 5
        if last_stop!=scene:
            last_stop=scene
            print("Journey ",scene," at ",snappedf(game.clock,.001)," turns ",f.turns," sound ",game.score.strikes," responses ",game.score.replies)

func draw(game,dt:float):
    game.paint()
    if game.daydream and "dry-compare" in flags:
        # A/B check in the same chase view. Never change her path or the
        # camera pressure, only the optical footprint and airborne water.
        game.town.scene_film.set_shader_parameter("skimmer",Vector4.ZERO)
        game.town.lake.splashes.visible=false
    if game.daydream and "broadside" in flags:
        # Inspect the moving silhouette across the neck. Capture the real
        # volume, paused at the sample time, without altering its path.
        var crown:Vector3=game.vapor.crest.position
        var midpoint:Vector3=crown.lerp(game.vapor.get_child(4).position,.48)
        var axis:Vector3=game.vapor.crest.basis.z.normalized()
        var side:Vector3=axis.cross(Vector3.UP).normalized()
        if side.x*crown.x>0.:side=-side
        game.lens.position=midpoint+side*(19. if game.flight.flying else 24.)+Vector3.UP*4.+axis*6.
        game.lens.look_at(midpoint)
        game.lens.fov=54.
    if game.daydream and "seat-profile" in flags:
        var pivot:Vector3=game.board.transform*Vector3(0.,-5.46,0.)
        game.lens.position=pivot+Vector3(2.23,.74,-.85)
        game.lens.look_at(pivot)
        game.lens.fov=49.
    if game.daydream and "pedestrians" in flags:
        # A second camera for the walking / rain contact test reel.
        var shore=game.shore(game.flight)
        var avenue=game.town.people
        var chosen:int=2 if shore.chapter==0 and shore.flying else 0
        if shore.chapter==1 and shore.flying:chosen=2
        if shore.chapter==2:chosen=9
        var row:Array=avenue.paths[shore.chapter][chosen]
        var a:Vector3=row[0]
        var b:Vector3=row[1]
        var at:Vector3=a.lerp(b,avenue.location(row,shore.t).x)
        var focus:=at+Vector3.UP
        var east:Vector3=row[2].x
        if east.x*at.x>0.:east=-east
        if shore.chapter==1 and shore.flying:east=-east
        game.lens.position=focus+east*5.38+Vector3.UP*1.34+row[2].z*2.34
        game.lens.look_at(focus)
        game.lens.fov=41.
    if game.daydream and "teahouse" in flags:
        var street:float=game.clock
        var k:=1. if street<4. else -1.
        var interest:=Vector3(4.91*k,.57 if k>0. else 1.32,-6.23)
        game.lens.position=Vector3(.16*k,1.86,-.36).lerp(Vector3(2.45*k,1.56,-5.57),smoothstep(.41,2.84,fposmod(street,4.)))
        game.lens.look_at(interest)
        game.lens.fov=40.
    if game.daydream and ("broadside" in flags or "seat-profile" in flags or "pedestrians" in flags or "teahouse" in flags):
        game.airlight.weather(game.lens,game.town,game.vapor,game.shore(game.flight))
    game.guide.update(dt,game.light,game.dusk,game.menu.visible,false,game.flight.ready)

func process(game):
    if audit:
        # Exercise the exported event handlers and mixer rapidly. The
        # unaccelerated measurement below is independent of this check.
        for n in 10:
            tick(game,1./60.)
            game.mix_sound(1./60.)
        draw(game,1./6.)
        if tour:
            if returned and game.daydream and not game.in_transit:
                if game.flight.turns==5 and game.flight.chapter==0 and game.memory.visited and game.score.replies==17:
                    print("TOUR_PASS 5 dreams, 17 replies, paper plane and first swing ",game.clock)
                else:push_error("Incomplete tour")
                game.leave()
            elif game.clock>TOUR_LIMIT:
                push_error("Missed final return")
                game.leave()
            return
        # The shortcut includes a full paper flight. Let it land and
        # finish the crossfade before checking the first swing.
        if (returned and game.daydream and not game.in_transit) or game.clock>Course.END/Course.Pace.CRUISE+72.:
            var f=game.flight
            print("Audit ",f.turns," ",f.bonds," ",game.memory.visited," ",game.daydream," ",game.score.strikes,
                " stopped ",game.stopped," drawn ",Engine.get_frames_drawn())
            if returned and f.chapter==0 and f.turns==1 and f.bonds==1 and game.memory.visited and game.daydream and not game.in_transit and game.score.strikes>=16:
                print("EXPORTED_PASS ",game.score.strikes," sound cues, returned from window")
                game.leave()
            else:
                push_error("Incomplete journey")
                game.leave()
        return
    if survey!=null:
        survey.collect(game,self)
        return
    if reel:
        if frame==0 and (start_at>0 or "return-flight" in flags or "lake-flight" in flags or "train-flight" in flags):
            # Advance the same directional inputs with no throttle. Start the
            # clip at the lake without playing every earlier note at once.
            var start:=10 if "train-flight" in flags else 49 if "lake-flight" in flags else 58
            if start_at>0:start=start_at
            for n in start*60:
                tick(game,1./60.)
                if "titles" in flags:
                    game.guide.update(1./60.,game.light,game.dusk,game.menu.visible,false,game.flight.ready)
                if n>(start-1)*60:game.paint()
            var music=game.score
            music.position_at(game.flight)
        tick(game,1./60.)
        # The window mixes cicadas and traffic in its pose update.
        if not mix_only or not game.daydream:draw(game,1./60.)
        # End playback a few audio buffers before the movie writer
        # closes the engine, so Vorbis playbacks can drain cleanly.
        if frame<length-21:
            game.mix_sound(1./60.)
            var fade:=1.-smoothstep(float(length-108),float(length-21),float(frame))
            if fade<1.:
                for voice in game.window.sound+game.score.voices:
                    voice.volume_db=maxf(-80.,voice.volume_db+linear_to_db(maxf(.00001,fade)))
        elif frame==length-21:game.settle_sound()
        frame+=1
        if frame%300==0:print("Movie ",frame," ",game.flight.age," ",game.window.s)

func photo(game):
    if times.is_empty():times=PackedFloat64Array([0,3,11,21,31,40,57,72,85])
    for when in times:
        while game.clock<when-.00001:
            tick(game,1./60.)
            if game.daydream and game.clock>when-.9:game.paint()
            if not game.daydream and game.window.s>=0. and game.window.s<game.window.flight_end:
                game.window.draw_frame(game.window.elapsed,game.window.s)
            game.guide.update(1./60.,game.light,game.dusk,game.menu.visible,false,game.flight.ready)
        draw(game,0.)
        if "hold" in flags:
            game.show_menu()
            if "tab" in flags:game.menu.turn_page(game.menu.SETTINGS)
        for n in 4:await RenderingServer.frame_post_draw
        var im:Image=game.get_viewport().get_texture().get_image()
        var path:=stills+"/frame-%05d.png"%roundi(when*100.)
        if im.save_png(path)!=OK:
            push_error("Could not write "+path)
            game.get_tree().quit(3)
            return
        print("Exposed %.2f  %s  dream %.2f  window %.2f  return %d/%d  "%[when,im.get_size(),game.flight.age,game.window.s,game.flight.turns,game.flight.bonds],game.girl.position)
    game.leave()
