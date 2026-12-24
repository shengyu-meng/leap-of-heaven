extends SceneTree
# Test the same input queue used by the native player. The save in this
# test is separate from returns.cfg, including when launched in the editor.
const Pace=preload("res://story/pace.gd")
const Course=preload("res://story/course.gd")
const Memory=preload("res://story/memento.gd")
const Text=preload("res://story/language.gd")
var game
var path:=""

func _initialize():
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("proof="):path=arg.substr(6).path_join("locale.cfg")
    assert(path.is_absolute_path())
    game=load("res://journey.tscn").instantiate()
    root.add_child(game)
    call_deferred("run")

func tap(key:int):
    for on in [true,false]:
        var e:=InputEventKey.new()
        e.keycode=key
        e.pressed=on
        root.push_input(e,true)
    assert(not game.leaving)

func click(rect:Rect2):
    for on in [true,false]:
        var e:=InputEventMouseButton.new()
        e.button_index=MOUSE_BUTTON_LEFT
        e.pressed=on
        e.position=rect.get_center()
        root.push_input(e,true)

func advance(n:int):
    for i in n:game.advance(1./60.)
    game.paint()

func run():
    game.set_process(false)
    var text:Text=game.memory.language
    var j:Course=game.flight
    var menu=game.menu
    assert(game.testing)
    for locale in ["zh","zh_TW","zh_Hant_HK","zh-CN","ZH-hans","en_US","en_CN","fr","ja_JP","ja-JP","JA","jam",""]:
        text.system=locale
        assert(text.preference=="auto" and text.index==(0 if locale.to_lower().begins_with("zh") else 2 if locale in ["ja_JP","ja-JP","JA"] else 1))
    for k in Text.TEXT:
        assert(Text.TEXT[k].size()==3)
        for entry in Text.TEXT[k]:assert(entry.length()>0)
    var config:=ConfigFile.new()
    config.set_value("swing","returns",3)
    config.set_value("swing","company",1)
    config.set_value("display","aa",3)
    for legacy in [true,false]:
        if not legacy:config.set_value("display","language","bad")
        assert(config.save(path)==OK)
        var restored:=Memory.new()
        var old:=Course.new(j.paths)
        restored.restore(old,path)
        assert(restored.language.preference=="auto" and old.turns==3 and old.bonds==1 and restored.aa==3 and restored.automatic)
    var jumps:=0
    for lang in [0,1,2]:
        text.system="en" if lang==0 else "zh"
        tap(KEY_H)
        click(menu.tab(1))
        assert(menu.visible and menu.options)
        click(menu.language_button(1+lang))
        assert(text.index==lang and text.preference==["zh","en","ja"][lang])
        assert(root.title==["天堂之跃","Leap of Heaven","天への跳躍"][lang])
        assert(text.title(0)==["天堂秋千","Heaven’s Swing","天国のブランコ"][lang])
        assert(text.title(5)==["午后的风","Afternoon Breeze","午後の風"][lang])
        assert(text.folio(5).ends_with(Text.PLACES[lang][5]))
        var option:int=menu.OPTIONS.find("adaptive")
        assert(option>=0 and game.memory.automatic and menu.option_value(option)==text.label("adaptive_on"))
        click(menu.option_row(option))
        assert(not game.memory.automatic and menu.option_value(option)==text.label("adaptive_off"))
        game.memory.store(j,true,path)
        var saved:=Memory.new()
        saved.language.system=text.system
        saved.restore(Course.new(j.paths),path)
        assert(saved.language.index==lang and saved.muted and saved.language.preference==text.preference)
        assert(not saved.automatic)
        tap(KEY_LEFT)
        assert(game.memory.automatic)
        click(menu.language_button(0))
        assert(text.index!=lang and text.preference=="auto")
        if lang==1:tap(KEY_RIGHT)
        tap(KEY_RIGHT if lang<2 else KEY_LEFT)
        assert(text.index==lang and text.preference==saved.language.preference)
        click(menu.tab(0))
        assert(not menu.options and menu.visible)
        tap(KEY_ESCAPE)
        for opener in [KEY_ESCAPE,KEY_H]:
            for chapter in [2,5,3,4,1,0]:
                tap(opener)
                assert(menu.visible and not menu.options)
                if chapter==3:tap(KEY_TAB)
                tap(KEY_1+chapter)
                advance(162)
                assert(not menu.visible and not game.in_transit and not game.suspended)
                assert(game.daydream==(chapter!=5))
                if game.daydream:assert(j.chapter==chapter and not j.busy)
                assert(game.guide.location.text==text.title(chapter))
                assert(game.guide.folio.text==text.folio(chapter))
                assert(j.turns==0 and j.bonds==0)
                jumps+=1
        # The resume key works from both tabs, even over a quick pause.
        tap(KEY_P)
        tap(KEY_H)
        tap(KEY_TAB)
        tap(KEY_ESCAPE)
        game._process(.032)
        assert(not game.suspended and not menu.visible and not game.guide.postcard.visible)
        tap(KEY_ESCAPE)
        tap(KEY_3)
        assert(not game.suspended and j.chapter==2)
        j.launch()
        advance(600)
        var age:=j.age
        tap(KEY_ESCAPE)
        tap(KEY_DOWN)
        for i in 9:game._process(.044)
        assert(j.age==age and menu.scene==2 and menu.selected==2 and not menu.resume_focus)
        tap(KEY_H)
        assert(not menu.visible and j.flying and j.age==age)
        tap(KEY_H)
        tap(KEY_6)
        advance(15)
        var cross:float=game.navigation
        tap(KEY_ESCAPE)
        game._process(.04)
        assert(game.in_transit and game.navigation==cross)
        tap(KEY_H)
        advance(74)
        assert(not game.daydream and game.in_transit)
        tap(KEY_H)
        tap(KEY_2)
        advance(155)
        assert(game.daydream and j.chapter==Course.SEA and not game.in_transit)
        tap(KEY_TAB)
        advance(24)
        tap(KEY_H)
        tap(KEY_3)
        advance(177)
        assert(game.daydream and j.chapter==Course.ISLES and not game.in_transit)
        tap(KEY_ESCAPE)
        click(menu.row(5))
        advance(199)
        tap(KEY_SPACE)
        # Stay inside a 1-frame window around the intended 5.5-second
        # position, even when the shared cruise pace changes.
        advance(ceili(5.5*60./Pace.CRUISE))
        var stamp:float=game.window.s
        assert(stamp>=5.5-.0001 and stamp<5.5+1./60.)
        tap(KEY_ESCAPE)
        tap(KEY_UP)
        for i in 10:game._process(.055)
        tap(KEY_H)
        assert(game.window.s==stamp and game.window.visible)
        tap(KEY_ESCAPE)
        tap(KEY_1)
        advance(157)
        assert(game.daydream and j.chapter==0 and not game.ending)
    print("MENU_PASS ",jumps," chapter jumps, 13 locales, 2 legacy saves, pause and both halves of crossings")
    game.leave()
