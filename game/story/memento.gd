extends RefCounted
# A decision to abandon a flight never increments the counters.
const Course=preload("res://story/course.gd")
const SAVE:="user://returns.cfg"
const Language=preload("res://story/language.gd")
var language:=Language.new()
var visited:=false
var at_window:=false
var muted:=false
const SIZES:=[Vector2i(1920,1080),Vector2i(2560,1440),Vector2i(3840,2160)]
const MODES:=["关闭","FXAA","MSAA 2×","MSAA 4×","MSAA 4× + FXAA","MSAA 8×"]
var resolution:=0
var aa:=4
var pixel_clouds:=false
var automatic:=true
var vsync:=OS.get_name()!="macOS"

# Start at the physical display's detail level, with a 1440p ceiling for
# an unmeasured desktop. User preferences, including a 4K choice, win.
func suggest(display:Vector2i,portable:bool):
    resolution=1 if not portable and display.x>=SIZES[1].x and display.y>=SIZES[1].y else 0

func restore(j:Course,path:=SAVE):
    var f:=ConfigFile.new()
    if f.load(path)!=OK:
        # First launch under the new title. Never modify the original save.
        if path!=SAVE or FileAccess.file_exists(path):return
        var old:=OS.get_user_data_dir().get_base_dir().path_join("天堂秋千/returns.cfg")
        if f.load(old)!=OK:return
    var locale:=str(f.get_value("display","language","auto"))
    language.preference=locale if locale in Language.CHOICES else "auto"
    resolution=clampi(int(f.get_value("display","resolution",resolution)),0,SIZES.size()-1)
    aa=clampi(int(f.get_value("display","aa",4)),0,MODES.size()-1)
    pixel_clouds=bool(f.get_value("display","pixel_clouds",false))
    automatic=bool(f.get_value("display","automatic",true))
    vsync=bool(f.get_value("display","vsync",vsync))
    j.turns=clampi(int(f.get_value("swing","returns",0)),0,99999999)
    j.bonds=clampi(int(f.get_value("swing","company",0)),0,j.turns)
    var old_chapter:=int(bool(f.get_value("swing","express",j.turns%2==1)))
    j.chapter=clampi(int(f.get_value("swing","chapter",old_chapter)),0,Course.STARS)
    j.side=-1 if j.bonds%2 else 1
    at_window=bool(f.get_value("window","finale",false))
    visited=bool(f.get_value("window","returned",false))
    muted=bool(f.get_value("room","muted",false))

func store(j:Course,silence:bool,path:=SAVE):
    var f:=ConfigFile.new()
    f.set_value("swing","chapter",j.chapter)
    f.set_value("swing","returns",j.turns)
    f.set_value("swing","company",j.bonds)
    f.set_value("window","returned",visited)
    f.set_value("window","finale",at_window)
    f.set_value("room","muted",silence)
    f.set_value("display","language",language.preference)
    f.set_value("display","resolution",resolution)
    f.set_value("display","aa",aa)
    f.set_value("display","pixel_clouds",pixel_clouds)
    f.set_value("display","vsync",vsync)
    f.set_value("display","automatic",automatic)
    if f.save(path)!=OK:push_warning("无法保存归来记录")
