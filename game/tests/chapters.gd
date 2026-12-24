extends SceneTree
const Course=preload("res://story/course.gd")
var game

func _initialize():
    game=load("res://journey.tscn").instantiate()
    root.add_child(game)
    call_deferred("journey")

func key(code:int,down:bool):
    var e:=InputEventKey.new()
    e.keycode=code
    e.pressed=down
    root.push_input(e,true)

func tap(code:int):
    key(code,true)
    key(code,false)

func resume_finale(j:Course):
    # The opening menu preselects 6 on a saved finale. Accepting that
    # chapter, or explicitly picking it again, must keep the bookmark.
    var path:="user://arrival-%d.cfg"%OS.get_process_id()
    for code in [KEY_ENTER,KEY_6]:
        tap(KEY_H)
        assert(game.menu.selected==Course.HOME)
        tap(code)
        assert(not game.daydream and not game.menu.visible and game.window.s<0.)
        assert(game.homecoming and game.memory.at_window)
        game.memory.store(j,false,path)
        var loaded:=preload("res://story/memento.gd").new()
        var route:=Course.new(j.paths)
        loaded.restore(route,path)
        assert(loaded.at_window and route.turns==5 and route.chapter==Course.STARS)
    DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
    print("RESUME_PASS persisted finale after Enter and 6")

func deliver(j:Course):
    # Watch the selected side survive the climb, an open menu
    # and the return to a different chapter. No extra completion is paid.
    var paper:MeshInstance3D=game.letters.letter
    for side in [-1,1]:
        game.select_chapter(Course.ISLES)
        game.select_chapter(Course.HOME)
        for i in 163:game.advance(1./60.)
        tap(KEY_SPACE)
        var control:=KEY_RIGHT if side>0 else KEY_LEFT
        for i in 3100:
            if game.ending:break
            if i==448:key(control,true)
            if i==496:key(control,false)
            game.advance(1./60.)
            if i%9==0:game.paint()
        assert(game.ending and game.window.return_side==side)
        tap(KEY_ENTER if side>0 else KEY_TAB)
        assert(game.homecoming and not game.daydream)
        for i in 106:
            game.advance(1./60.)
            game.paint()
            game.mix_sound(1./60.)
        assert(j.letter_side==side and j.chapter==0 and game.daydream and paper.visible)
        var seen:=0
        var last:=paper.position
        for i in 390:
            game.advance(1./60.)
            game.paint()
            game.mix_sound(1./60.)
            if i==91:
                var pose:=paper.transform
                tap(KEY_ESCAPE)
                game.menu.selected=Course.STARS
                game.menu.stroll(.46)
                game.paint()
                tap(KEY_H)
                assert(pose.is_equal_approx(paper.transform))
            if paper.visible:
                var uv:Vector2=game.lens.unproject_position(paper.position)/root.get_visible_rect().size
                assert(uv.x>.1 and uv.x<.9 and uv.y>.08 and uv.y<.96)
                if j.letter_time<3.:assert(signf(paper.position.x)==side)
                assert(paper.position.z<last.z)
                last=paper.position
                seen+=1
        assert(seen>=340 and not paper.visible and game.score.cadence==4)
        assert(j.turns==5 and j.bonds==5 and game.memory.visited)
    # Explicitly choosing a destination at the end always wins over the
    # window's invitation. An unflown visit returns to its own swing too.
    game.select_chapter(Course.HOME)
    for i in 177:game.advance(1./60.)
    tap(KEY_SPACE)
    for i in 3100:
        game.advance(1./60.)
        if game.ending:break
    assert(game.ending)
    tap(KEY_ESCAPE)
    tap(KEY_4)
    for i in 177:game.advance(1./60.)
    assert(game.daydream and j.chapter==Course.MIRROR and j.letter_time<0.)
    tap(KEY_TAB)
    for i in 177:game.advance(1./60.)
    tap(KEY_TAB)
    for i in 177:game.advance(1./60.)
    assert(game.daydream and j.chapter==Course.MIRROR and j.letter_time<0.)
    print("LETTER_PASS 2 approaches, 4 notes, interrupt and explicit destination")

func interrupted(j:Course):
    # Paused selections leave the bloom in mid-air.
    # Its orientation, size and elevation should stay on the same beat.
    game.paint()
    var before:=j.age
    var seen:=j.strike_times.duplicate()
    var movement:="rise" if j.chapter==Course.MIRROR else "meridian"
    var frames:={}
    for row in game.town.coast.districts[j.chapter-1][1]:
        if row[3]==movement and int(row[4])==0 and row[0].visible:
            frames[row[0]]=row[0].transform
    assert(seen[0]>0. and not frames.is_empty())
    key(KEY_B,true)
    key(KEY_B,false)
    game.menu.selected=Course.ISLES
    game.menu.stroll(.37)
    game.paint()
    assert(game.town.coast.active==j.chapter)
    key(KEY_ESCAPE,true)
    key(KEY_ESCAPE,false)
    assert(j.age==before and seen==j.strike_times and not game.menu.visible)
    for node in frames:
        assert(node.visible and frames[node].is_equal_approx(node.transform))

func reunion(j:Course):
    # Use the real idle pose and loaded skeleton in all five worlds.
    for chapter in Course.HOME:
        game.select_chapter(chapter)
        for i in 1218:
            game.advance(1./60.)
            if i%40==0:game.paint()
        game.paint()
        assert(j.hello>.999 and game.keeper.invitation>.999)
        var tip:Vector3=game.girl.hand(game.girl.fingertip)
        assert(game.keeper.contact.distance_to(tip)<.001)
        var crest:MeshInstance3D=game.vapor.crest
        var local:Vector3=crest.transform.affine_inverse()*tip
        # The camera must see the side of the nose and the hand together.
        # A head filling the entire frustum reads as a veil of grey.
        var eye:Vector3=game.lens.position
        assert((crest.transform.affine_inverse()*eye).length()>1.6)
        var focus:Vector2=game.lens.unproject_position(tip)/root.get_visible_rect().size
        print("CONTACT ",chapter+1," at ",focus)
        assert(focus.x>.26 and focus.x<.56 and focus.y>.21 and focus.y<.71)
        assert(local.distance_to(game.vapor.sky.get_shader_parameter("fingertip"))<.001)
        assert(local.z>.78 and local.z<.97)
        # It remains possible to swing away during contact.
        key(KEY_SPACE,true)
        for i in 57:game.advance(1./60.)
        key(KEY_SPACE,false)
        for i in 60:game.advance(1./60.)
        game.paint()
        assert(j.flying and j.hello<.01 and game.keeper.invitation<.01 and j.turns==5)
    print("REUNION_PASS five perches, hand contact and early take-off")

func pause_in_crossing(j:Course):
    var age:=j.age
    var turns:=j.turns
    var side:=j.district
    var before:Transform3D=game.lens.transform
    var body:Vector3=game.girl.position
    tap(KEY_P)
    for i in 7:game._process(.05)
    assert(game.suspended and j.age==age and j.turns==turns)
    tap(KEY_H)
    assert(game.menu.selected==side and not game.menu.can_clear)
    # Hover over the window without replacing the current view.
    game.menu.selected=Course.HOME
    for i in 10:game._process(.05)
    assert(game.menu.scene==j.district and game.lens.current)
    tap(KEY_ESCAPE)
    assert(not game.suspended and not game.menu.visible and game.lens.current)
    assert(game.lens.transform.is_equal_approx(before) and game.girl.position.is_equal_approx(body))
    assert(not game.suspended and j.age==age and j.turns==turns and j.district==side)
    assert(game.light==0. and not game.memory.at_window)
    print("HELD ",j.chapter+1," destination ",side+1," dock ",int(j.docking)," at ",age)

func retry_in_crossing(j:Course):
    for source in Course.STARS:
        game.select_chapter(source)
        var count:=j.turns
        var bonds:=j.bonds
        key(KEY_SPACE,true)
        for i in 58:game.advance(1./60.)
        key(KEY_SPACE,false)
        for i in 7200:
            if j.flying:
                var dx:=j.current(j.age+.27).x-j.lateral.goal
                for pair in [[KEY_RIGHT,dx>.35],[KEY_LEFT,dx<-.35]]:
                    if game.keys.down.has(pair[0])!=pair[1]:key(pair[0],pair[1])
            game.advance(1./60.)
            if j.age>=87.:break
        game.paint()
        assert(j.docking and game.board.visible and game.town.coast.active==source+1)
        tap(KEY_R)
        game._process(.016)
        assert(j.chapter==source and j.district==source and not j.busy and game.board.visible)
        assert(game.light==0. and j.turns==count and j.bonds==bonds and not game.memory.at_window)
        assert(game.town.coast.visible==(source!=Course.CITY))
        if source!=Course.CITY:assert(game.town.coast.active==source)
        print("RETRY ",source+1," from ",source+2," without counting")

func journey():
    game.set_process(false)
    var j:Course=game.flight
    game.show_menu()
    key(KEY_1,true)
    key(KEY_1,false)
    for chapter in Course.HOME:
        assert(j.chapter==chapter and game.daydream and not j.busy)
        game.paint()
        assert(game.town.coast.visible==(chapter>0))
        assert(game.town.blocks[0][0].visible==(chapter==0))
        key(KEY_SPACE,true)
        for i in 58:game.advance(1./60.)
        key(KEY_SPACE,false)
        var checked:=false
        var samples:=0
        var closest:=1e6
        var last_plane:=Vector2.ZERO
        var before:=Vector3.ZERO
        var was_here:=false
        var held:=0
        for i in 7200:
            if j.flying:
                var gap:=j.current(j.age+.27)-Vector2(j.lateral.goal,j.vertical.goal)
                for pair in [[KEY_RIGHT,gap.x>.35],[KEY_LEFT,gap.x<-.35]]:
                    if game.keys.down.has(pair[0])!=pair[1]:key(pair[0],pair[1])
            game.advance(1./60.)
            var closing:=j.flying and j.age>Course.SADDLE-1.
            if closing or i%60==0:game.paint()
            if closing:
                samples+=1
                assert(game.light==0. and game.daydream and not game.in_transit)
                if chapter<Course.STARS and ((held==0 and not j.docking) or (held==1 and j.age>=83.6)):
                    pause_in_crossing(j)
                    held+=1
                if chapter<Course.STARS and not j.docking and j.age>Course.SADDLE-.18:
                    # A distant cloud cannot conceal foreground objects.
                    # Finish their motion before the bank changes.
                    for strand in game.town.breeze.threads:assert(not strand.visible)
                    if chapter==Course.MIRROR:assert(game.town.coast.flowers.is_empty())
                if j.docking:
                    # The visible world and the live save change at different
                    # times. A failed approach must not advance the save.
                    assert(game.board.visible and j.chapter==chapter and j.turns==chapter)
                    assert(game.shore(j).chapter==chapter+1 and game.town.coast.active==chapter+1)
                    var gap:float=game.girl.position.distance_to(game.board.transform*(Vector3.DOWN*Course.R))
                    closest=minf(closest,gap)
                    before=game.girl.position
                    if not was_here:
                        assert(j.pass_cloud>.99)
                        was_here=true
                else:assert(not game.board.visible)
                if chapter==Course.STARS and j.age>Course.END-1.:
                    var paper:MeshInstance3D=game.letters.letter
                    assert(game.passage.visible and paper.visible and not game.lens.is_position_behind(paper.position))
                    last_plane=game.lens.unproject_position(paper.position)/root.get_visible_rect().size
                    assert(last_plane.distance_to(Vector2(.5,.5))<.25)
            if not checked and chapter>=Course.MIRROR and j.age>j.moments[0]+.65:
                interrupted(j)
                checked=true
            if j.turns==chapter+1:break
        assert(j.turns==chapter+1 and game.daydream==(chapter!=Course.STARS))
        assert(samples>690)
        game.paint()
        if chapter<Course.STARS:
            var step:float=before.distance_to(game.girl.position)
            assert(held==2 and was_here and game.light==0. and not game.in_transit)
            assert(j.chapter==chapter+1 and game.board.visible and closest<.005 and step<.043)
            print("LANDED ",chapter+1," ",samples," frames, step ",step)
        if chapter==Course.STARS:
            # Old builds stayed on the fifth swing if *any* input arrived.
            tap(KEY_D)
            tap(KEY_V)
            assert(game.in_transit and game.memory.at_window and game.sill_gate and game.light==0.)
            game.paint()
            assert(game.passage.visible and game.window.plane.visible)
            assert(game.letters.letter.mesh==game.window.plane.mesh)
            var now:Vector2=game.window.eye.unproject_position(game.window.plane.position)/root.get_visible_rect().size
            print("DAWN ",samples," frames, step ",last_plane.distance_to(now))
            assert(last_plane.distance_to(now)<.01)
        if chapter>=Course.MIRROR:assert(checked)
        for i in 420:
            if chapter==Course.STARS and game.daydream:assert(j.night<.11)
            game.advance(1./60.)
    assert(not game.daydream and not game.in_transit)
    assert(game.homecoming and game.window.s<0.)
    resume_finale(j)
    key(KEY_SPACE,true)
    key(KEY_SPACE,false)
    for i in 3200:
        game.advance(1./60.)
        if game.ending:break
    assert(game.ending and game.memory.visited)
    for i in 35:game.advance(1./60.)
    tap(KEY_ESCAPE)
    var mark:float=game.farewell
    for i in 60:game._process(.05)
    assert(game.farewell==mark and game.menu.selected==Course.HOME)
    tap(KEY_H)
    for i in 360:game.advance(1./60.)
    assert(not game.memory.at_window and j.letter_time>0. and not game.in_transit)
    assert(game.daydream and j.chapter==Course.CITY and not j.busy and j.turns==5)
    deliver(j)
    reunion(j)
    retry_in_crossing(j)
    print("CHAPTER_PASS 1 -> 2 -> 3 -> 4 -> 5 -> Afternoon Breeze -> 1")
    game.leave()
