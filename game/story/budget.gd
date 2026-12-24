extends RefCounted
# Wall-clock intervals only. Never drive this with _process(delta): fixed
# captures, slow motion, vsync and the journey's flight clock are unrelated.
# Every entry is bounded by the player's choice, including the highest one.
const FLOOR_WIDTH:=800
const SAMPLE_US:=397000
const WAIT_US:=544000
const START_US:=515000
const UNSTABLE_US:=5200000
var levels:Array[Dictionary]=[]
var index:=0
var active:=true
var lowered:=0
var restored:=0
var since:=0
var count:=0
var previous:=0
var skip:=0
var peak:=0
var slow:=0
var good:=0
var bad:=0
var blocked:=0
var penalty:=0
var raised_at:=-100000000
var rate:=0.
var now:Dictionary:
    get:return levels[index]

func add(size:Vector2i,width:int,aa:int,pixel:bool):
    var scale:=float(width)/size.x
    levels.append({"scale":scale,"pixels":Vector2i(width,roundi(size.y*scale)),"aa":aa,"pixel":pixel})

func configure(size:Vector2i,aa:int,pixel:bool,enabled:bool):
    levels.clear()
    active=enabled
    index=0
    penalty=0
    blocked=0
    previous=0
    lowered=0
    restored=0
    raised_at=-100000000
    restart(START_US)
    add(size,size.x,aa,pixel)
    # A new MSAA sample count can cold-compile several hundred pipelines
    # on the same frame. Reuse the live variant through the first steps.
    # Keep the high-contrast hand rails and hair multisampled at reduced
    # scale, even on a 4K screen. Only a deeper deficit retires MSAA.
    if pixel:add(size,size.x,aa,false)
    var width:=size.x
    var coverage:=aa
    while width>FLOOR_WIDTH:
        width=maxi(FLOOR_WIDTH,roundi(float(width)*.88/32.)*32)
        add(size,width,coverage,false)
        if width<=maxi(1440,roundi(size.x*.62)) and coverage>=2:
            # A single change of pipeline instead of 8x -> 4x -> 2x -> off.
            # MSAA disabled by the user is never promoted to FXAA.
            coverage=1
            add(size,width,coverage,false)

func restart(delay:int):
    skip=delay
    count=0
    since=0
    peak=0
    slow=0
    good=0
    bad=0
    rate=0.

func suspend():
    # Never charge a frame to a menu, a focus change or a sleep interval.
    previous=0
    restart(WAIT_US)

func step(usec:int,sky_camera:=true)->bool:
    if not active:return false
    var dt:=usec-previous
    var first:=previous<=0
    previous=usec
    if first or dt<=0:return false
    if skip>0:
        skip-=dt
        return false
    blocked=maxi(blocked-dt,0)
    # A seek, a shader compile or a wake from OS sleep can be arbitrarily
    # long. One such event must not cause a lower level on its own.
    dt=mini(dt,200000)
    since+=dt
    peak=maxi(peak,dt)
    count+=1
    if dt>=32500:slow+=1
    if since<SAMPLE_US or count<3:return false
    var trimmed:=float(since-peak)/float(count-1)
    var mean:=float(since)/count
    rate=1000000./mean
    var under:=(trimmed>31000. or (mean>33333. and slow>=3 and trimmed>29600.))
    var severe:=trimmed>=46800.
    # A single long frame is discounted above. A whole sample of late
    # frames merits a one-step correction before we lose a second window.
    # After a trial upgrade keep the two-window rule to avoid a cascade.
    var stable:=blocked==0 and usec-raised_at>=UNSTABLE_US
    var sustained:=stable and slow*4>=count*3 and trimmed>=33333.
    var target:=index
    if under:
        good=0
        bad+=since
        if bad>=SAMPLE_US*2 or severe or sustained:
            var drop:=3 if trimmed>=78200. else 2 if severe else 1
            target=mini(levels.size()-1,index+drop)
            if target>index and usec-raised_at<UNSTABLE_US:
                # A tentative upgrade proved too expensive. Avoid a loop
                # between a stable 42 Hz and an expensive 27 Hz setting.
                penalty=mini(penalty+1,4)
                blocked=12500000*penalty
                raised_at=-100000000
    elif index>0 and blocked==0:
        bad=0
        var goal:Dictionary=levels[index-1]
        var cost:=18250. if goal.pixel and not now.pixel else 22900.
        # The paper plane uses its own camera. The sky compositor is
        # idle there, so surplus time cannot establish the cost of its
        # per-pixel pass. Other levels still recover to native resolution.
        var measurable:bool=sky_camera or not goal.pixel
        var ample:=measurable and mean<cost and trimmed<cost and slow<=1
        good=good+since if ample else maxi(0,good-since*2)
        if good>=6650000:
            target=index-1
            raised_at=usec
    else:
        bad=0
        good=0
    since=0
    count=0
    peak=0
    slow=0
    if target==index:return false
    if target>index:lowered+=1
    else:restored+=1
    index=target
    restart(WAIT_US)
    return true
