extends RefCounted
# Every cue is scheduled in flight seconds. Slow flight opens more space
# between attacks. Tails are heard in real time and never time-stretched.
var notes:Array=[]

func line(voice:String,first:float,unit:float,keys:Array,gain:float):
    var offset:=0.
    for event in keys:
        var key:int=event[0] if event is Array else event
        var duration:float=event[1] if event is Array else 1.
        var touch:float=event[2] if event is Array and event.size()>2 else 1.
        if key>0:notes.append([first+offset*unit,key,gain*touch,voice])
        offset+=duration

func compile()->Array:
    notes.sort_custom(func(a,b):return a[0]<b[0])
    return notes

func roofs(theme:Array)->Array:
    # D, A, E, F#. Four keys at the window, also heard on the way back.
    # A quiet answering viola over the washing lines. Restrict the bell
    # to the sunset and let the piano phrase breathe at the stations.
    for row in theme:
        var colour:String=row[3]
        if colour=="wood":colour="upright"
        if colour=="reed":colour="cello"
        var touch:float=row[2]
        if colour=="cello":touch*=.741
        if colour=="light":touch*=.62
        notes.append([row[0],row[1],touch,colour])
    line("upright",4.72,.64,[57,62,[66,1.,.77],0,64,57,52],.429)
    line("bow",7.46,3.73,[66,64,62,0,59,57,0,55,57,59,0,62],.47)
    line("upright",18.95,.72,[57,62,69,[71,1.,.83],0,64],.473)
    line("strings",31.58,5.38,[74,71,69,0,66,69,71,74,76],.388)
    line("upright",44.63,.52,[52,55,59,64,0,59],.472)
    line("bow",49.74,3.26,[62,64,66,69,0,66,62,59],.563)
    line("upright",60.98,.59,[59,62,66,71,0,62,59,54],.482)
    line("upright",71.52,.92,[62,69,64,66,0,0,62,57],.469)
    line("clar",80.81,1.43,[57,62,0,64,62],.316)
    return compile()

func harbour()->Array:
    # A deck waltz in G. The bow is put away: a bass on one, light
    # offbeat plucks on two and three, and a clarinet above the free reeds.
    # The driver has the downbeat at the two whistle exchanges.
    var beat:=.617
    var harmony:=[
        [31,59,62],[38,57,66],[40,55,64],[36,55,64],
        [31,59,62],[35,57,62],[36,55,64],[38,57,66],
        [40,55,59],[35,54,62],[36,55,64],[38,57,62],
        [31,55,59],[38,54,62],[40,55,59],[45,55,60],
        [36,55,64],[31,59,62],[38,57,66],[31,55,62]]
    for i in harmony.size():
        var bar:float=.19+i*6.*beat
        var chord:Array=harmony[i]
        if i in [4,12]:
            line("bellows",bar,1.,[chord[1]],.394)
            continue
        line("bass",bar,beat,[[chord[0],3.],[chord[0]+7,3.,.649]],.664)
        for j in 2:
            var down:=bar+j*3.*beat
            line("pizz",down+beat+.024,beat,[chord[1],[chord[2],1.,.706]],.577)
            line("pizz",down+beat+.046,beat,[chord[2]],.347)
        if i%2==0:
            line("bellows",bar+.58,3.*beat,[chord[1],chord[2]],.438)
    line("clar",.245,beat,[[71,2.],69,[67,2.],62,[66,2.],69,0,66,62],.861)
    line("clar",7.59,beat,[64,[67,2.],71,72,71,[67,2.],64,0,62],.799)
    line("bellows",18.73,beat,[[62,2.],59,0,62,64,67,69,[72,2.],71],.673)
    line("clar",25.99,beat,[69,62,[66,2.],69,71,[76,2.],74,71,67,64],.854)
    line("pizz",33.51,beat,[62,66,69,74,[71,2.],67,64,[62,2.],64],.681)
    line("clar",40.98,beat,[[69,2.],66,62,64,66,[67,2.],71,74,71],.847)
    line("bellows",48.32,beat,[66,0,62,57,[59,2.],64,67,71,0,69,67],.693)
    line("clar",55.72,beat,[[64,2.],67,72,71,69,[67,2.],64,0,62,60],.853)
    line("clar",63.16,beat,[59,62,67,69,71,74,[69,2.],66,0,62,57],.736)
    line("clar",70.51,beat,[59,62,[67,2.],0,62],.635)
    # The whistle leaves a single wood note behind, then the valley
    # takes over with a low, sustained breath.
    line("bar",74.12,1.,[57],.224)
    line("flute",77.94,4.1,[62,67,62],.404)
    return compile()

func showers()->Array:
    # Each index selects one complete, unbroken xiao phrase. Even at
    # maximum speed a breath finishes before the next player cue.
    var times:=[.37,8.12,15.68,23.64,31.49,39.95,47.78,56.24,64.21,71.93]
    var volume:=[.88,.827,.917,.838,.737,.852,.948,.841,.786,.704]
    for i in times.size():line("xiao",times[i],1.,[i+1],volume[i])
    # Only the clearings answer. Leave the falls and the space between
    # the two summits unaccompanied.
    line("reed",.17,15.68,[38,43,45,38,38],.414)
    line("bow",8.67,15.73,[57,55,0,59,59],.282)
    line("glass",14.32,15.87,[62,57,69,62],.294)
    line("glass",76.78,4.38,[64,59,52],.465)
    line("cello",82.11,1.,[40],.376)
    return compile()

func mirror()->Array:
    # The low bow is the lead. A few widely spaced harp harmonics
    # let the notes from the passing boats hang in the air.
    line("cello",.11,5.64,[40,47,52,50,43,0,45,48,47,0,43,50,40,47,52],.827)
    line("bow",3.17,5.64,[59,0,64,62,0,59,0,60,59,0,62,0,59,0],.499)
    line("glass",.24,7.94,[71,0,64,59,52,0,67,0,62,0,64],.498)
    line("harp",2.14,.812,[47,59,[64,2.],71],.322)
    line("harp",13.41,1.16,[71,67,59],.282)
    line("harp",24.31,.875,[50,59,62,[71,2.,.64]],.337)
    line("harp",37.76,1.13,[52,60,69],.291)
    line("harp",48.01,.91,[71,66,59],.286)
    line("harp",58.24,.743,[50,55,[62,2.],67],.328)
    line("harp",69.12,1.21,[64,59,52],.254)
    line("chime",77.37,3.72,[79,83,88],.251)
    line("vowel",81.01,4.6,[59,62],.396)
    return compile()

func galaxies()->Array:
    # Five small gears against a moving choir. Reverse the arpeggio in
    # the second orbit. The paper plane arrives as the ensemble recedes.
    var roots:=[40,43,38,47,45,43,40,38,43,47,45,38]
    var high:=[67,71,69,74,76,71,67,69,71,74,76,78]
    line("vowel",.08,5.26,[59,62,59,57,59,62,64,66,67,66,64,62],.706)
    line("strings",.26,5.26,[67,71,69,71,69,67,71,74,79,78,76,74],.611)
    line("chime",.57,.542,[83,86,88,0,90],.529)
    for i in roots.size():
        var at:=2.93+5.18*i
        var root:int=roots[i]
        var top:int=high[i]
        var rise:=smoothstep(1.,10.,i)
        line("reed",at,1.,[root],.536+.148*rise)
        var gear:=[root+12,root+19,top-12,top,root+19]
        if i%2:gear.reverse()
        line("felt",at,.518,gear,.426)
        line("felt",at+2.59,.518,gear,.396)
        if i>=2:
            line("vowel",at-.297,1.,[top],.513+.318*rise)
            line("chime",at+.259,.518,[top+12,0,[root+31,1.,.61],0,0,top+7],.437)
        if i>=5:
            line("vowel",at-.36,1.,[root+19],.441+.147*rise)
            line("bow",at+.09,1.,[root+24],.416+.157*rise)
    line("light",8.27,1.32,[[59,2.],62,64,[69,2.],66,64,62],.409)
    line("glass",20.512,2.64,[66,69,71,74],.433)
    line("chime",48.426,.518,[83,86,88,93,90,88,86,83,81,83,86,88,93,95,98,100],.351)
    line("upright",65.12,1.68,[50,69,[64,2.],66,62,[57,3.],64],.56)
    line("upright",84.92,1.,[62],.397)
    return compile()
