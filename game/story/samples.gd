extends RefCounted
# Sample wall-clock intervals independently of the fixed playback clock.
# No benchmark-only prewarming. The normal opening reflection is included.
const RUN:=9000
# Historical fixed span for like-for-like measurements. Through-return
# studies run until the paper flight is over plus nine seconds at rest.
const JOURNEY:=31200
const WAIT:=120
var through_return:="through-return" in OS.get_cmdline_user_args()
var finish:=-1
var rows:=[]
var number:=-WAIT
var last:=0
var eye:RID
var lake:RID
var output:=""
var done:=false
var region:=""
var drawing:=0
var was_drawn:=0
var last_frame:=0
var info:FileAccess

func post():
    drawing+=1

func _init(game,path:String):
    output=path
    RenderingServer.frame_post_draw.connect(post)
    info=FileAccess.open(output+".progress",FileAccess.WRITE)
    eye=game.get_viewport().get_viewport_rid()
    lake=game.town.lake.get_viewport_rid()
    RenderingServer.viewport_set_measure_render_time(eye,true)
    RenderingServer.viewport_set_measure_render_time(lake,true)

func band(game)->String:
    if game.in_transit:return "light"
    if not game.daydream:
        if game.window.s<0.:return "window"
        if game.window.s>=24.:return "summits"
        return "roofs"
    var s:float=game.flight.age
    if s<0.:return "swing"
    if s<12.1:return "launch"
    if s<30.6:return "station"
    if s<43.18:return "rain"
    if s<75.1:return "lake"
    return "return"

func collect(game,script):
    if done:return
    var now:=Time.get_ticks_usec()
    if number>0:
        var cost:=RenderingServer.viewport_get_measured_render_time_gpu(eye)
        var second:=RenderingServer.viewport_get_measured_render_time_gpu(lake) if game.town.lake.active else 0.
        var tris:=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
        var calls:=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
        rows.append([region,(now-last)*.001,cost,second,tris,calls,
            int(game.get_window().has_focus()),int(game.get_window().can_draw()),
            Engine.get_frames_drawn()-last_frame,drawing-was_drawn])
    last_frame=Engine.get_frames_drawn()
    was_drawn=drawing
    last=now
    var target_frame:=JOURNEY if script.tour else RUN
    if script.tour and through_return:
        if finish<0 and script.returned and game.daydream and not game.in_transit:
            finish=number+9*60
        if game.clock>script.TOUR_LIMIT:
            push_error("Full flight did not return to the swing")
            game.leave()
            return
        target_frame=finish if finish>=0 else number+1
    if number>=target_frame:
        var size:Vector2i=game.get_viewport().get_texture().get_size()
        var report:={"cap":Engine.max_fps,"vsync":DisplayServer.window_get_vsync_mode(),"device":RenderingServer.get_video_adapter_name(),
            "driver":RenderingServer.get_current_rendering_driver_name(),
            "mode":RenderingServer.get_current_rendering_method(),
            "engine":Engine.get_version_info().string,"samples":rows,"warmup":WAIT,
            "pixels":[size.x,size.y],"returns":game.flight.turns,"bonds":game.flight.bonds,
            "msaa":game.get_window().msaa_3d,"fxaa":game.get_window().screen_space_aa,
            "pixel_clouds":game.memory.pixel_clouds,"cloud_extent":[game.airlight.active_size.x,game.airlight.active_size.y],
            "window":[game.get_window().size.x,game.get_window().size.y],
            "current_frame_clouds":game.town.scene_film.get_shader_parameter("integrated")==true,
            "at_swing":game.daydream and not game.in_transit and not game.flight.busy,
            "at_window":game.memory.visited,"sound_cues":game.score.strikes,"responses":game.score.replies}
        var target:=FileAccess.open(output,FileAccess.WRITE)
        if target==null:
            push_error("Could not save benchmark")
            game.get_tree().quit(2)
            return
        target.store_string(JSON.stringify(report))
        target.close()
        done=true
        print("Native samples ",rows.size()," ",size," returned ",report.at_swing)
        game.leave()
        return
    if number>=0:
        script.tick(game,1./60.)
        script.draw(game,1./60.)
        game.mix_sound(1./60.)
        region=band(game)
        if script.tour:
            region="transition" if game.in_transit else ("06" if not game.daydream else "0"+str(game.flight.chapter+1))
        if number%600==0:
            if info:
                info.store_line("%d %s %.3f visible %s focus %s draws %d engine %d"%[number,region,now*.000001,
                    game.get_window().can_draw(),game.get_window().has_focus(),drawing,last_frame])
                info.flush()
            print("Measuring ",number," ",region," drawn ",drawing)
    number+=1
