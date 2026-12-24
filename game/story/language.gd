extends RefCounted
# Keep a preference, not just the resolved locale. A save set to follow the
# system should still follow it after a move or a change in System Settings.
const CHOICES:=["auto","zh","en","ja"]
const NAMES:=["天堂之跃","Leap of Heaven","天への跳躍"]
const TITLES:=[
    ["天堂秋千","海上列车","风之峡谷","镜海","星河","午后的风"],
    ["Heaven’s Swing","The Sea Train","Valley of the Wind","Sea of Mirrors","River of Stars","Afternoon Breeze"],
    ["天国のブランコ","海上列車","風の峡谷","鏡の海","星の河","午後の風"]]
const PLACES:=[
    ["南山茶室","望潮站","听雨峡","望月台","拾光观星台","儿时的南国小城"],
    ["Nanshan Teahouse","Tidewatch Station","Rainfall Gorge","Moon Terrace","Starlight Observatory","A southern town from childhood"],
    ["南山の茶屋","潮見駅","雨音の峡谷","月見台","星拾いの天文台","幼い日の南の町"]]
const SUB:=[
    ["茶馆刚亮灯，云龙从楼下升起","末班列车向山雨驶去","河流穿过草甸，风掠过花海","月亮落进河里，水灯一盏盏醒来","天亮前，星星折成一架纸飞机","儿时的南国小城"],
    ["A cloud dragon stirs below the teahouse.","The last train heads for the rain.","Rivers wind through meadows in bloom.","Lanterns wake in the moon’s reflection.","Stars fold into a paper plane before dawn.","A southern town from childhood"],
    ["茶屋に灯がともり、雲の龍が目を覚ます","潮見駅の最終列車は山の雨へ","川沿いの草原に、花の波が走る","月が水に宿り、灯籠が目を覚ます","夜明け前に、星が紙飛行機になる","幼い日の南の町"]]
const FLIGHT:=[
    ["← → 跟着云背，风会托起你　　空格 横滚　　按住左键环视",
     "跟着风慢慢飞，窗边有人向你招手","跟着云背穿过峰林，风会托你升高","贴近月影，让水灯随你醒来","乘风穿过星轨，听星星依次响起"],
    ["← →  Follow the cloud and let the wind lift you.      Space  Roll      Drag  Look around",
     "Drift beside the train. Someone is waving.","Ride the cloud through the peaks. The wind will lift you.",
     "Skim the moonlight to wake the lanterns.","Glide through the orbits and listen to the stars."],
    ["← →  雲の背を追えば、風に乗れる　　スペースで横回転　　ドラッグで見回す","風に乗って列車のそばへ。窓辺から手を振る人がいる","雲の背を追って峰の間へ。風が高く運んでくれる","月の影をかすめて、水に浮かぶ灯籠をともす","星の軌道をくぐり、ひとつずつ響く音に耳を澄ます"]]
const TEXT:={
    "resume_keys":["回车  继续　　↑ ↓  选章　　1 – 6  直达","Enter  Resume     ↑ ↓  Choose     1 – 6  Jump","Enter  再開　　↑ ↓  章の選択　　1 – 6  移動"],
    "wind_ahead":["风在前面等你，松开减速就好。","The wind is waiting. Ease off the brake.","風が待っている。減速のキーを離そう。"],
    "wind_left":["往左一点，风会接住你。　A / ←","Drift left. The wind will catch you.    A / ←","少し左へ。風が受けとめてくれる。　A / ←"],
    "wind_right":["往右一点，风会接住你。　D / →","Drift right. The wind will catch you.    D / →","少し右へ。風が受けとめてくれる。　D / →"],
    "restart_keys":["↑ ↓  选择　 回车  从章首开始　 1 – 6  直达","↑ ↓  Select    Enter  Start chapter    1 – 6  Jump","↑ ↓  選択　 Enter  章の初めから　 1 – 6  移動"],
    "option_back":["Tab  版权　　Esc / H  继续飞行","Tab  Credits     Esc / H  Resume","Tab  クレジット　　Esc / H  再開"],
    "pause_back":["Tab  选项　　Esc / H  继续飞行","Tab  Options     Esc / H  Resume","Tab  設定　　Esc / H  再開"],
    "continue":["继续飞行","Resume","つづける"],
    "chapters":["章节","Chapters","章を選ぶ"],
    "settings":["选项与操作","Options & controls","設定と操作"],
    "credits":["版权","Credits","クレジット"],
    "author":["simon的白日梦","Simon Shengyu Meng","Simon Shengyu Meng"],
    "repository":["项目地址","Project on GitHub","プロジェクトの GitHub"],
    "homepage":["个人网站","Website","ウェブサイト"],
    "email":["邮箱","Email","メール"],
    "thanks":["引擎与素材鸣谢","Engine & assets","エンジンと素材協力"],
    "copy":["复制","Copy","コピー"],
    "copied":["已复制","Copied","コピー済み"],
    "copy_error":["无法复制","Copy failed","コピー不可"],
    "open_error":["无法打开链接，请复制地址。","Couldn’t open the link. Try copying it.","開けませんでした。アドレスをコピーしてください。"],
    "credit_keys":["↑ ↓  选择　　回车  打开　　C  复制地址","↑ ↓  Select      Enter  Open      C  Copy address","↑ ↓  選択　　Enter  開く　　C  アドレスをコピー"],
    "credit_back":["Tab  章节　　Esc / H  继续飞行","Tab  Chapters     Esc / H  Resume","Tab  章を選ぶ　　Esc / H  再開"],
    "credit_close":["Tab  章节　　Esc / H  返回","Tab  Chapters     Esc / H  Back","Tab  章を選ぶ　　Esc / H  戻る"],
    "language":["语言","Language","言語"],
    "auto":["跟随系统","System","自動"],
    "resolution":["分辨率","Resolution","解像度"],
    "aa":["抗锯齿","Anti-aliasing","アンチエイリアス"],
    "clouds":["云雾精度","Cloud detail","雲の精細度"],
    "balanced":["均衡","Balanced","バランス"],
    "pixel":["逐像素","Per pixel","ピクセル単位"],
    "precision_note":["逐像素能看清云边细纹，帧率会降低。","Per-pixel clouds show finer detail at a lower frame rate.","ピクセル単位では雲の細部が鮮明になり、描画負荷が上がります。"],
    "adaptive":["动态画质","Adaptive quality","自動画質調整"],
    "adaptive_on":["自动 · 30 帧优先","Auto · 30 fps target","自動 · 30 fps 優先"],
    "adaptive_off":["固定画质","Fixed quality","固定画質"],
    "adaptive_note":["帧率持续偏低时，逐步调低画质。流畅后自动恢复。","If frame rate stays low, quality drops and recovers gradually.","負荷に応じて少しずつ画質を下げ、余裕が戻れば元に戻します。"],
    "fixed_note":["始终使用所选画质，帧率可能低于 30 帧。","Keep these settings even below 30 fps.","30 fps を下回っても選んだ画質を維持します。"],
    "effective":["当前渲染","Rendering at","描画中"],
    "vsync":["垂直同步","VSync","垂直同期"],
    "sync_note":["关闭后仍限 60 帧。画面撕裂时请开启。","The 60 fps cap stays on. Enable VSync if you see tearing.","オフでも上限は 60 fps です。映像が横にずれるときはオンに。"],
    "off":["关闭","Off","オフ"],
    "on":["开启","On","オン"],
    "sound":["声音","Sound","サウンド"],
    "fullscreen":["全屏","Full screen","全画面"],
    "menu_keys":["↑ ↓  选择　　回车  进入　　1 – 6  直达","↑ ↓  Select      Enter  Start      1 – 6  Jump","↑ ↓  選択　　Enter  決定　　1 – 6  直接移動"],
    "menu_back":["Tab  选项　　Esc / H  返回","Tab  Options      Esc / H  Back","Tab  設定　　Esc / H  戻る"],
    "settings_keys":["↑ ↓  选择　　← →  调整　　回车  切换","↑ ↓  Select     ← →  Adjust     Enter  Change","↑ ↓  選択　　← →  調整　　Enter  切替"],
    "settings_back":["Tab  版权　　Esc / H  返回","Tab  Credits      Esc / H  Back","Tab  クレジット　　Esc / H  戻る"],
    "history":["归来 %d 次　　与龙同行 %d 次","Returns  %d       Flights with the dragon  %d","帰ってきた回数  %d　　龍と飛んだ回数  %d"],
    "erase":["退格键  重置回忆","Backspace  Reset memories","Backspace  思い出を消す"],
    "confirm":["回车清除归来和同行记录　　其他键取消","Enter to clear both counts. Any other key cancels.","Enter で両方の記録を消去　ほかのキーでキャンセル"],
    "control_title":["飞行","Flight","空の旅"],
    "window_title":["窗前","At the window","窓辺で"],
    "swing":["按住空格或左键蓄势，向前荡时松手，借力飞出","Hold Space or left click to build momentum. Release to fly.","スペースか左ボタンを長く押して勢いをつけ、離して飛ぶ"],
    "steer":["A D / ← →   转向　　 W S / ↑ ↓   加速、减速","A D / ← →  Steer     W S / ↑ ↓  Speed up, slow down","A D / ← →  左右　　W S / ↑ ↓  加速・減速"],
    "speed":["轻按 Q 抬升，E 下探　　 空格 横滚","Tap Q to rise or E to dip.     Space  Roll","Q で少し上へ　 E で少し下へ　 スペース  横回転"],
    "camera":["左键环视　 滚轮缩放　 C 或右键回正","Drag  Look     Wheel  Zoom     C / right click  Reset view","ドラッグ  見回す　ホイール  ズーム　C / 右クリック  視点を戻す"],
    "paper":["轻点或空格放飞，拖动向窗外看","Click or press Space to launch. Drag to look outside.","クリックかスペースで紙飛行機を飛ばす。ドラッグで窓の外を見る"],
    "plane":["A D 转向　 Q E 微调高度　 W S 变速　 也可拖动","A D  Turn    Q E  Trim    W S  Speed    Or drag to steer","A D  左右　 Q E  高度の微調整　 W S  速度　 ドラッグも可"],
    "home":["Tab  去窗前或返回　　N  切换秋千","Tab  Window or swing        N  Next swing","Tab  窓辺とブランコを行き来する　　N  次のブランコ"],
    "view":["V  远近　 M  声音　 F  全屏","V  Near / far        M  Sound        F  Full screen","V  視点切替　M  サウンド　F  全画面"],
    "pause":["Esc / H  暂停与选章　 P  暂停　 R  重来","Esc / H  Pause & chapters     P  Pause     R  Restart","Esc / H  一時停止と章の選択　P  一時停止　R  やり直す"],
    "paused":["已 暂 停","Paused","一時停止"],
    "resume":["P  继续　　Esc / H  章节与选项","P  Resume      Esc / H  Chapters & options","P  再開　　Esc / H  章の選択と設定"],
    "muted":["已静音","Sound off","音を消しました"],
    "unmuted":["声音已打开","Sound on","音を戻しました"],
    "armed":["向前荡时松手，风会送你更远","Let go on the forward swing to fly farther.","前にこぎ出すときに手を離すと、もっと遠くへ"],
    "launch":["按住空格或左键荡高，松开起飞　　Esc / H  菜单","Hold Space or left click to swing higher. Release to fly.      Esc / H  Menu","スペースか左ボタンを長押しし、勢いをつけて飛び立つ　　Esc / H  メニュー"],
    "again":["长按空格或左键，松开起飞","Hold Space or left click. Release to fly.","スペースか左ボタンを長押しして、離すと飛び立ちます"],
    "next":["长按空格，再次起飞　　Esc / H  选章","Hold Space to fly again.      Esc / H  Chapters","スペースを長押しして、もう一度空へ　　Esc / H  章を選ぶ"],
    "sink":["下沉时，向龙背的云靠近，直到指尖重新起风","Glide back into the cloud until your fingertips catch the wind.","沈み始めたら、指先に風が戻るまで龍の背の雲に近づこう"],
    "terns":["跟着白鸟回到云背，指尖的风会再亮起来","Follow the white birds. When your hands leave trails, the wind has caught you.","白い鳥を追って雲の背へ。指先に風の跡が戻ります"],
    "window":["轻点或空格，放飞纸飞机　　 拖动望向窗外　　 V  近看","Click or press Space to launch.      Drag to look outside.      V  Closer","クリックかスペースで紙飛行機を飛ばす　　ドラッグで窓の外を見る　　V  ズーム"],
    "release":["轻点或空格，放飞纸飞机","Click or press Space to launch the paper plane.","クリックかスペースで紙飛行機を飛ばす"],
    "rise":["随飞鸟转向，借上升的风越过山脊","Follow the swifts. Ride the rising air over the hills.","ツバメを追い、上昇気流に乗って尾根を越える"],
    "coda":["尾 声","Epilogue","終章"]
}
var system:=OS.get_locale_language()
var preference:="auto"
var index:int:
    get:return CHOICES.find(resolved())-1

func resolved()->String:
    var tag:=system.to_lower().replace("-","_").get_slice("_",0) if preference=="auto" else preference
    return tag if tag in ["zh","ja"] else "en"

func fonts(serif:bool)->PackedStringArray:
    var roman:=["Georgia"] if serif else ["Helvetica Neue"]
    var chinese:=["Songti SC","STSong","Noto Serif CJK SC"] if serif else ["PingFang SC","Noto Sans CJK SC"]
    var japanese:=["Hiragino Mincho ProN","Yu Mincho","Noto Serif CJK JP"] if serif else ["Hiragino Sans","Yu Gothic","Noto Sans CJK JP"]
    # Select the script face directly. A Latin-first fallback otherwise
    # changes the same title when the OS language changes.
    if index==2:return PackedStringArray(japanese+roman+chinese)
    if index==0:return PackedStringArray(chinese+roman+japanese)
    return PackedStringArray(roman+chinese+japanese)

func label(key:String)->String:
    return TEXT[key][index] if not key.is_empty() else ""

func title(i:int)->String:
    return TITLES[index][i]

func folio(i:int)->String:
    var chapter:=label("coda")
    if i<5:
        chapter="Chapter %d"%(i+1) if index==1 else "第"+["一","二","三","四","五"][i]+"章"
    return chapter+"    /    "+PLACES[index][i]

func hint(key:String)->String:
    if key.begins_with("flight_"):return FLIGHT[index][key.get_slice("_",1).to_int()]
    return label(key)
