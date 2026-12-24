extends Node
# The melody is cued by position, not by a 92 s backing track. A change
# in speed changes the rubato, never the pitch or decay of a sounding note.
const Course=preload("res://story/course.gd")
const Movements=preload("res://sound/movements.gd")
const BED:=["wind","shower","shore","lap","pendulum","skim","cataract"]
# Reverberant tails keep playing across several bars. Leave room for
# flight gestures and responses on top of the final clockwork canon.
const POLYPHONY:=64
const BANK:={"wood":[38,45,52,59,66,73,80],"light":[66,74,83],"reed":[38,45,52,59],
    "flute":[57,64,71,78],"bell":[50,57,64,71,78],"glass":[45,52,59,66,73,80],"felt":[38,45,52,59,66,73],
    "upright":[43,50,57,64,71,78],"bellows":[57,62,67,72,77],"pizz":[38,45,52,59,66,73],
    "bar":[50,57,64,71,78],"drum":[43],"cello":[38,43,48,53,58,63],"vowel":[52,57,62,67,72,77],
    "strings":[55,59,62,66,69,72,76,79],"bow":[55,59,62,65,69,72],
    "clar":[53,58,62,65,70,74,77],"bass":[31,36,40,45],
    "harp":[38,45,52,59,65,69,72,76,83],"chime":[79,84,91],
    "xiao":[1,2,3,4,5,6,7,8,9,10]}
# seconds of flight, MIDI pitch, velocity, colour
const SONG:=[
    [.08,50,.66,"wood"],[.71,69,.72,"wood"],[1.88,64,.54,"wood"],[2.62,66,.7,"wood"],
    [4.26,57,.47,"wood"],[4.52,62,.71,"reed"],[7.9,81,.43,"light"],
    [11.61,38,.82,"reed"],[13.16,52,.54,"wood"],[14.19,57,.5,"wood"],
    [15.11,69,.72,"wood"],[16.13,71,.63,"wood"],[17.06,74,.72,"wood"],
    [18.81,66,.72,"wood"],[19.01,45,.64,"reed"],[20.91,76,.63,"light"],
    [21.26,62,.64,"wood"],[23.27,54,.55,"wood"],[25.44,59,.76,"reed"],
    [25.62,47,.51,"wood"],[27.6,69,.67,"wood"],[28.73,66,.39,"wood"],
    [29.5,64,.49,"wood"],[31.62,74,.59,"light"],
    [33.11,43,.87,"reed"],[36.19,71,.46,"wood"],[37.36,69,.58,"wood"],
    [39.14,59,.43,"wood"],[40.99,64,.82,"reed"],[43.61,83,.42,"light"],
    [45.1,40,.86,"reed"],[46.9,57,.51,"wood"],[48.34,62,.56,"wood"],
    [49.49,66,.61,"wood"],[50.72,69,.76,"light"],
    [51.64,38,.89,"reed"],[51.86,57,.63,"reed"],[52.8,74,.64,"wood"],
    [54.41,81,.56,"light"],[56.37,76,.47,"light"],[57.24,78,.53,"wood"],
    [59.22,62,.69,"wood"],[60.83,47,.94,"reed"],[61.46,54,.42,"wood"],
    [62.49,66,.52,"wood"],[64.92,76,.56,"light"],[65.42,69,.44,"light"],
    [67.71,43,.63,"wood"],[68.29,59,.48,"wood"],[70.01,62,.62,"reed"],
    [71.8,69,.68,"wood"],[72.97,71,.63,"wood"],[74.55,76,.59,"wood"],
    [75.04,45,.88,"reed"],[76.74,74,.41,"light"],[80.1,64,.47,"wood"],
    [81.62,66,.51,"wood"],[83.04,50,.59,"wood"],[83.22,57,.47,"wood"],
    [85.91,62,.47,"reed"],[87.21,69,.48,"wood"],[89.66,76,.39,"light"]]
var parts:Array=[Movements.new().roofs(SONG),Movements.new().harbour(),Movements.new().showers(),
    Movements.new().mirror(),Movements.new().galaxies()]
var current:=-1
var confirmed:=0
var whistles:=0
var replies:=0
var samples:Dictionary={}
var voices:Array[AudioStreamPlayer]=[]
var gains:Array[float]=[]
var last:=-1.
var next:=0
var angular:=0.
var calling:=false
var replying:=false
var together:=0.
var answered:=false
var touch:=0.
var last_wood:=-5.
var last_chime:=-18.
var standby:=false
var paused:=false
var strikes:=0
var dropped:=0
var cadence:=0
var on_wing:=0
var foothill:=0
const RIDGES:=[[15.62,50,.36],[19.53,69,.45],[24.23,64,.39],[28.84,66,.42],
    [33.51,57,.329],[36.01,62,.35],[39.47,69,.289]]
const ANSWERS:=["upright","pizz","glass","glass","chime"]
const SONG_ABOVE:=[62,69,71,76,81]
const HOME_NOTES:=[[.87,50,.36,"upright"],[1.68,69,.47,"upright"],[3.23,64,.33,"upright"],[4.16,66,.29,"upright"]]

func fetch(id:String)->AudioStreamOggVorbis:
    if not samples.has(id):samples[id]=load("res://sound/"+id+".ogg")
    return samples[id]

func _ready():
    for title in BANK:
        for pitch in BANK[title]:fetch(title+str(pitch))
    for id in ["wind","shower","wheels","rope","reply","whistle"]:fetch(id)
    for i in BED.size()+POLYPHONY:
        var player:=AudioStreamPlayer.new()
        add_child(player)
        player.volume_db=-76.
        voices.append(player)
        gains.append(0.)
    for n in BED.size():
        var ambient:=fetch(BED[n])
        ambient.loop=true
        voices[n].stream=ambient
        voices[n].play()

func gain(amplitude:float)->float:
    return linear_to_db(maxf(.00016,amplitude))

func strike(id:String,volume:float,pitch:=1.):
    for i in range(BED.size(),voices.size()):
        if voices[i].playing:continue
        gains[i]=volume
        voices[i].stream=fetch(id)
        voices[i].volume_db=-76.
        voices[i].pitch_scale=pitch
        voices[i].play()
        strikes+=1
        return
    dropped+=1

func note(key:int,volume:float,color:String):
    var nearest:=999
    for pitch in BANK[color]:
        if absi(key-int(pitch))<absi(key-nearest):nearest=int(pitch)
    strike(color+str(nearest),volume,pow(2.,(key-nearest)/12.))

func pause(on:bool):
    if paused==on:return
    paused=on
    for i in voices.size():voices[i].stream_paused=on or (standby and i<BED.size())

func damp():
    cadence=0
    foothill=0
    on_wing=0
    for i in range(BED.size(),voices.size()):
        voices[i].stop()
    next=0
    confirmed=0
    replying=false
    calling=false
    last=-1.
    together=0.
    answered=false

# Nothing plays over the childhood room. The motor hum of the town dies
# out as a high, unmetered phrase comes in on thermals actually caught.
func over_hills(s:float,pressure:float,hits:int,level:float):
    if s<0.:
        on_wing=0
        foothill=0
        voices[0].stream_paused=true
        return
    var amount:=smoothstep(9.3,21.6,s)
    voices[0].stream_paused=amount<=0.
    voices[0].volume_db=gain(level*amount*(.487+.362*pressure))
    voices[0].pitch_scale=.84+.194*amount+.116*pressure
    while foothill<RIDGES.size() and s>=RIDGES[foothill][0]:
        var key:Array=RIDGES[foothill]
        note(key[1],key[2],"upright")
        foothill+=1
    var fresh:=hits&~on_wing
    on_wing=hits
    for i in 5:
        if fresh&(1<<i):
            note(SONG_ABOVE[i],.39 if i<3 else .337,"glass" if i%2 else "upright")
            if i==2 or i==4:note(SONG_ABOVE[i]-19,.244,"glass")
    for i in range(BED.size(),voices.size()):
        if voices[i].playing:voices[i].volume_db=gain(level*gains[i]*(1.-smoothstep(40.27,43.31,s)))

func position_at(j:Course):
    current=j.chapter
    next=0
    last=j.age
    replying=j.riding
    answered=true
    confirmed=flags(j)
    for cue in parts[current]:
        if cue[0]<=last:next+=1

func flags(j:Course)->int:
    if j.express:return j.lit_trains
    if j.chapter==Course.ISLES:return j.cleared
    return j.echoes if j.chapter>=Course.MIRROR else 0

func answer(j:Course):
    var fresh:=flags(j)&~confirmed
    if fresh==0:return
    confirmed|=fresh
    for i in j.moments.size():
        if not fresh&(1<<i):continue
        replies+=1
        match j.chapter:
            Course.SEA:note([74,71,76,69][i],.568,"pizz")
            Course.ISLES:note([62,67,69,74][i],.307,"glass")
            Course.MIRROR:
                note([76,74,79,81][i],.201,"harp")
                note([55,52,59,57][i],.422,"glass")
            Course.STARS:
                note([71,74,76,81,86][i],.551,"chime")
                note([59,62,64,69,74][i],.5,"vowel")

func greet(j:Course):
    # Each passing driver answers at most once. Leave the middle
    # and closing phrases to the handkerchief and the piano.
    if j.train_leg in [0,2] and j.train_light>=.27 and j.train_phase<.69 and not (whistles & (1<<j.train_leg)):
        strike("whistle",.64 if j.train_leg==0 else .54,1. if j.train_leg==0 else .89)
        whistles|=1<<j.train_leg

func update(j:Course,dt:float,level:float,at_window:bool):
    if standby!=at_window:
        standby=at_window
        damp()
        for i in BED.size():voices[i].stream_paused=standby
    if standby:return
    if current!=j.chapter:
        damp()
        current=j.chapter
        last_chime=j.t-24.
    var s:=j.age
    var score:Array=parts[current]
    var lift:=j.gate(s,.1,4.17,83.47,91.84)
    var slip:=absf(j.angular)*(1.-smoothstep(.02,.91,s))
    var rush:=j.carry*j.gate(s,0.,.68,.82,3.23)*(.42+.58*smoothstep(0.,3.4,j.start.z))
    gains[0]=(.46+lift*(.51+.101*j.pace)+slip*.91+rush*.47)*smoothstep(0.,1.86,j.t)
    var drift:=j.gate(s,4.,7.,68.,73.)
    gains[0]*=lerpf(1.,.57+.63*j.wake,drift)
    voices[0].pitch_scale=1.+drift*(.09*j.wake-.13*(1.-j.breath))+.17*slip+.104*rush
    gains[0]*=[1.,.765,.771,.427,.61][current]
    gains[1]=(.644 if current==Course.ISLES else .93)*j.rain
    gains[2]=.0
    gains[3]=.0
    gains[4]=.0
    gains[5]=j.wash.pressure*(.73+.22*absf(j.bank))
    gains[6]=0.
    voices[5].pitch_scale=.87+.22*minf(1.,j.wash.speed/10.)
    match current:
        Course.SEA:gains[2]=.537+.43*j.gate(s,9.,19.,71.,79.)
        Course.ISLES:
            gains[3]=.164+.413*j.shelter
            var inlet:=absf(wrapf(j.distance,-Course.WIDTH*.5,Course.WIDTH*.5))
            var waterwall:=1.-smoothstep(13.,56.,inlet)
            gains[6]=.12+.71*waterwall+.19*j.gate(s,1.32,2.13,4.47,7.12)+.24*j.shelter
            voices[6].pitch_scale=.89+.13*waterwall
        Course.MIRROR:
            gains[3]=.28+.27*j.gate(s,11.,21.,63.,76.)+.094*j.response
            gains[5]*=.624
        Course.STARS:gains[4]=.711*(1.-smoothstep(68.,81.,s))
    if current<Course.STARS and s>70.:
        # The ocean, falls, chimes and glass arrive before the seat does.
        var near:=smoothstep(70.,84.,s)
        gains[2]=lerpf(gains[2],.537 if current==Course.CITY else 0.,near)
        gains[3]=lerpf(gains[3],.164 if current==Course.SEA else .28 if current==Course.ISLES else 0.,near)
        gains[4]=lerpf(gains[4],.711 if current==Course.MIRROR else 0.,near)
        gains[6]=lerpf(gains[6],.12+.71*smoothstep(71.,87.,s) if current==Course.SEA else 0.,near)
    if current>0 and s<0. and not j.sunrise:
        # While waiting, one short signature every half minute. The
        # opening menu and the final return remain absolutely still.
        if j.t-last_chime>29. and not j.busy and j.hello<.01:
            note([62,69,62,52,71][current],.421,["upright","clar","flute","cello","vowel"][current])
            last_chime=j.t
    # The opening four notes return at the pace of the glider. A new
    # launch hands the phrase back to the regular flight score.
    if j.letter_time>=0. and not j.busy:
        while cadence<HOME_NOTES.size() and j.letter_time>=HOME_NOTES[cadence][0]:
            var cue:Array=HOME_NOTES[cadence]
            note(cue[1],cue[2],cue[3])
            cadence+=1
    if s>=0.:
        if j.flourish>.38 and not calling:note(74,.36,ANSWERS[current])
        calling=j.flourish>.38
        if j.riding and not replying:
            strike("reply",.48,1.08)
            note([81,71,74,71,81][current],.493,ANSWERS[current])
        replying=j.riding
        if last<0.:
            confirmed=0
            whistles=0
            next=0
            answered=false
            together=0.
        while next<score.size() and score[next][0]<=s:
            var row:Array=score[next]
            var addition:=0
            if current==Course.CITY and j.turns%3==2 and row[3]=="light":addition=-12
            var weight:float=row[2]
            if row[3]=="upright" and row[1]>=62:weight*=1.26
            note(row[1]+addition,weight,row[3])
            next+=1
        answer(j)
        if current==Course.CITY:
            if last<12.31 and s>=12.31:strike("wheels",.841)
            if last<34.5 and s>=34.5:strike("wheels",.661,.89)
        if j.express:
            greet(j)
            for i in j.train_times.size():
                var elapsed:float=j.train_times[i]
                var rolling:float=3.56+28./Course.crossings[i].speed
                if elapsed>=rolling and elapsed-dt*Course.Pace.CRUISE<rolling:strike("wheels",.574,.83+.061*i)
            for mark in [1.63,18.32,30.94,43.37,55.62]:
                if last<mark and s>=mark:strike("wheels",.863,1.04)
        if last<30.8 and s>=30.8:strike("reply",.62)
        if last<63.6 and s>=63.6:strike("reply",.552,1.121)
        if not answered and j.together>=3.2:
            answered=true
            note([81,74,77,76,81][current],.418,ANSWERS[current])
        if j.wake>.64:together+=dt
        var calm:=current==Course.ISLES or current==Course.MIRROR
        if together>=(12.4 if calm else 7.):
            together=0.
            var pitch:int=[76,71,72,71,76][current] if j.target>0. else [74,69,69,67,74][current]
            note(pitch,.267 if calm else .37,ANSWERS[current])
    else:
        replying=false
        calling=false
        if signf(angular)!=signf(j.angular) and j.t-last_wood>1.32:
            var load:=minf(1.,absf(j.swing)/.25)
            strike("rope",.37+.59*load,.822+.153*sin(j.t*4.7)+.085*load)
            last_wood=j.t
        if current==Course.CITY and j.t-last_chime>29. and not j.busy and j.hello<.01:
            note(76 if sin(j.t*.31)>0. else 69,.297,"light")
            last_chime=j.t
        if j.hello>.17 and touch<=.17:strike("reply",.62,.88)
        if j.hello>.832 and touch<=.832:note(74,.61,"light")
    angular=j.angular
    touch=j.hello
    last=s
    # The rail pulse, the flute and the upper strings respond to
    # lift. No pitch bends or sudden muting when the glider loses contact.
    var colour:=lerpf(.78,1.04,j.wake) if drift>0. else 1.
    for i in voices.size():
        if i<BED.size() or voices[i].playing:
            var pulse:=1. if i<BED.size() else lerpf(1.,colour,drift)
            voices[i].volume_db=gain(gains[i]*level*pulse)
