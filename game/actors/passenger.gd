extends MeshInstance3D
# The open window is a real recess, one mesh with five joints. The lower
# body stays in the carriage while the head and sleeve clear the sash.
const Dress=preload("res://actors/neighbour.gd")
var coat_tone:=0x1a5565
var dark_tone:=0x133849
const TRIM:=0xffc069
const BLUSH:=0xffc29a
const SHADE:=0xce714c
var midnight_tone:=0x29202d
var hair_tone:=0x3c2830
const STRAW:=0xf5c574
var linen_tone:=0xffebc7
const NECK:=Vector3(.122,2.608,.02)
const HEAD:=Vector3(.124,2.708,.114)
const PIVOT:=Vector3(-.189,2.222,.221)
const WRIST:=Vector3(-.276,2.526,.367)
var wind:=ShaderMaterial.new()

# One mesh is drawn at a time. Bake each silhouette before the train arrives.
var travellers:Array[ArrayMesh]=[]
var traveller:=-1
func _init():
    name="车窗边"
    cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    for style in 4:
        coat_tone=[0x1a5565,0xbc4031,0x315282,0x438368][style]
        dark_tone=[0x133849,0x632438,0x222841,0x21493a][style]
        hair_tone=[0x3c2830,0x703526,0x292333,0xc7b7a4][style]
        midnight_tone=[0x29202d,0x48201e,0x19162a,0x81777a][style]
        linen_tone=[0xffebc7,0xffc78c,0xd7eee6,0xeee4d1][style]
        previous=Vector3.ZERO
        var d:=Dress.new()
        d.st.begin(Mesh.PRIMITIVE_TRIANGLES)
        jacket(d)
        portrait(d)
        match style:
            0:straw_hat(d)
            1:
                # Ribbon-tied bunches either side of the window.
                for k in [-1.,1.]:
                    var tie:=HEAD+Vector3(k*.123,.012,-.069)
                    d.orb(tie,Vector3(.035,.032,.041),0xffab36,-2)
                    d.orb(tie+Vector3(.031*k,-.057,-.024),Vector3(.061,.092,.057),hair_tone,-2)
            2:
                d.orb(HEAD+Vector3(0,.085,-.025),Vector3(.146,.077,.154),coat_tone,-2,0.,22)
                d.orb(HEAD+Vector3(0,.077,.116),Vector3(.132,.013,.096),dark_tone,-2,0.,18)
                d.orb(HEAD+Vector3(0,.12,.103),Vector3(.019,.021,.012),TRIM,-2)
            3:
                d.orb(HEAD+Vector3(0,.098,-.129),Vector3(.085,.077,.082),hair_tone,-2,0.,14)
                for k in [-1.,1.]:
                    var eye:=HEAD+Vector3(k*.045,-.014,.108)
                    for i in 16:
                        var a:=TAU*i/16.
                        var b:=a+TAU/16.
                        d.pipe(eye+Vector3(cos(a),sin(a),0)*.039,eye+Vector3(cos(b),sin(b),0)*.039,.003,.003,0x482829,-2)
                d.pipe(HEAD+Vector3(-.011,-.014,.108),HEAD+Vector3(.011,-.014,.108),.003,.003,0x482829,-2)
        grip(d)
        if style in [0,1]:cotton(d)
        d.st.index()
        travellers.append(d.st.commit())
    mesh=travellers[0]
    custom_aabb=AABB(Vector3(-1.45,1.8,-1.27),Vector3(2.12,1.65,2.53))
    wind.shader=preload("res://sky/passenger.gdshader")
    material_override=wind
    visible=false

func jacket(d):
    # The spine leans forward while the hem stays behind the sill.
    for row in [
        [Vector3(.181,1.998,.116),-.219],[Vector3(.172,2.147,.13),-.187],
        [Vector3(.187,2.293,.151),-.079],[Vector3(.208,2.413,.157),-.028],
        [Vector3(.213,2.473,.135),-.014],[Vector3(.176,2.51,.114),.005],
        [Vector3(.067,2.54,.076),.013]]:
        coat_row(d,row[0],row[1])
    d.pipe(NECK+Vector3(0,-.109,-.016),NECK+Vector3(-.003,.042,.083),.049,.043,BLUSH,0)
    d.ring(NECK+Vector3(0.,-.069,.012),[Vector3(.091,-.012,.083),
        Vector3(.078,.001,.071),Vector3(.063,.018,.06)],linen_tone,0,0.,19)
    var point:=Vector3(.121,2.42,.154)
    for i in [-1.,1.]:
        var k:float=i
        var top:=Vector3(.121+k*.049,2.55,.088)
        var tip:=Vector3(.121+k*.114,2.43,.144)
        var back:=Vector3(.121+k*.141,2.515,.088)
        var mid:=Vector3(.121+k*.028,2.48,.145)
        var border:=back.lerp(tip,.45)+Vector3(0.,0.,.017)
        cloth_panel(d,point,mid,tip,linen_tone)
        cloth_panel(d,mid,border,tip,linen_tone)
        cloth_panel(d,border,mid,top,linen_tone)
        cloth_panel(d,back,border,top,linen_tone)
        d.pipe(point,tip,.003,.004,TRIM,0)
        d.pipe(back,border,.003,.003,TRIM,0)
        d.pipe(border,tip,.003,.003,TRIM,0)
        d.pipe(top,mid,.005,.009,0xbd3524,0)
        d.pipe(mid,point,.009,.012,0xe64227,0)
        d.orb(mid,Vector3(.009,.009,.009),0xd13b1e,0)
    d.orb(point+Vector3(0,.006,.014),Vector3(.028,.024,.019),0xcf4429,0,0.,10)
    cloth_panel(d,point+Vector3(0,0,.014),Vector3(.055,2.277,.088),Vector3(.108,2.303,.111),0xbd3524)
    cloth_panel(d,point+Vector3(.009,0,.017),Vector3(.18,2.339,.114),Vector3(.154,2.315,.117),0xf35031)
    d.orb(point+Vector3(0,.012,.035),Vector3(.009,.009,.004),TRIM,0)
    for h in [Vector3(.121,2.383,.129),Vector3(.121,2.322,.098),Vector3(.121,2.255,.059)]:
        d.orb(h,Vector3(.009,.01,.008),TRIM,0)
    # Left arm on the sill, fingers bent over the bead at its edge.
    var shoulder:=Vector3(.303,2.424,-.006)
    var elbow:=Vector3(.384,2.207,-.018)
    var palm:=Vector3(.281,2.169,.104)
    d.sweep([[shoulder+Vector3(-.044,.057,0.),.028],
        [shoulder+Vector3(-.011,.025,0.),.071],[shoulder,.078],
        [shoulder.lerp(elbow,.34),.077],[shoulder.lerp(elbow,.72),.064],
        [elbow.lerp(shoulder,.125),.07],[elbow,.065],[elbow.lerp(palm,.31),.054]],linen_tone,0,0.,15)
    d.sweep([[elbow.lerp(palm,.18),.049],[elbow.lerp(palm,.52),.043],
        [elbow.lerp(palm,.79),.029],[palm,.031]],BLUSH,0,0.,13)
    d.sweep([[elbow.lerp(palm,.11),.07],[elbow.lerp(palm,.27),.07],
        [elbow.lerp(palm,.48),.059],[elbow.lerp(palm,.51),.045]],coat_tone,0,0.,14)
    d.pipe(elbow.lerp(palm,.31),elbow.lerp(palm,.374),.069,.067,TRIM,0,0.,14)
    d.orb(palm,Vector3(.048,.029,.048),BLUSH,0,0.,11)
    for j in 4:
        var a:=palm+Vector3((j-1.5)*.021,.003,.026)
        var b:=a+Vector3(-.004,-.047+.004*absf(j-1.5),.024)
        d.pipe(a,b,.012,.01,BLUSH,0)
        d.orb(b,Vector3(.01,.012,.009),BLUSH,0)
    # Right arm and rolled sleeve, with piping on the fold.
    shoulder=Vector3(-.071,2.424,.012)
    d.sweep([[shoulder+Vector3(.049,.056,0.),.034],
        [shoulder+Vector3(.006,.018,0.),.077],[shoulder.lerp(PIVOT,.14),.08],
        [shoulder.lerp(PIVOT,.44),.073],[shoulder.lerp(PIVOT,.78),.069],
        [PIVOT,.058]],linen_tone,0,0.,15)
    d.orb(PIVOT,Vector3(.061,.065,.067),linen_tone,0,0.,14)
    d.sweep([[PIVOT,.063],[PIVOT.lerp(WRIST,.17),.067],
        [PIVOT.lerp(WRIST,.24),.062],[PIVOT.lerp(WRIST,.32),.058]],linen_tone,1,0.,15)
    d.sweep([[PIVOT.lerp(WRIST,.186),.064],[PIVOT.lerp(WRIST,.21),.067],
        [PIVOT.lerp(WRIST,.324),.064],[PIVOT.lerp(WRIST,.353),.061],
        [PIVOT.lerp(WRIST,.36),.038]],coat_tone,1,0.,16)
    d.pipe(PIVOT.lerp(WRIST,.284),PIVOT.lerp(WRIST,.302),.066,.066,TRIM,1,0.,16)
    d.sweep([[PIVOT.lerp(WRIST,.267),.044],[PIVOT.lerp(WRIST,.37),.046],
        [PIVOT.lerp(WRIST,.485),.043],[PIVOT.lerp(WRIST,.711),.033],
        [PIVOT.lerp(WRIST,.86),.026],[WRIST,.024],[WRIST+Vector3(0.,.022,.009),.026]],BLUSH,1,0.,15)

var previous:=Vector3.ZERO
var offset:=0.
func coat_row(d,row:Vector3,z:float):
    if previous.y>0.:
        for i in 20:
            for corner in [0,3,2,0,1,3]:
                var size:=row if corner>1 else previous
                var a:float=(i+corner%2)*TAU/20.
                var n:=Vector3(cos(a),0.,sin(a))
                var p:=Vector3(NECK.x,size.y,z if corner>1 else offset)+n*size
                n.y=(previous.x-row.x+previous.z-row.z)*.5/(row.y-previous.y)
                d.vertex(p,n,coat_tone if p.y>2.2 else dark_tone,0,0.)
    previous=row
    offset=z

func cloth_panel(d,a:Vector3,b:Vector3,c:Vector3,tint:int):
    for p in [a,b,c]:d.vertex(p,Vector3(.1,.36,1.),tint,0,0.)

func portrait(d):
    # The face is round at the cheekbones, tapering under the chin.
    # UV.x -1 carries the ink and blush in passenger.gdshader.
    d.ring(HEAD,[Vector3(.003,-.119,.026),Vector3(.023,-.115,.043),Vector3(.049,-.103,.065),
        Vector3(.078,-.082,.083),Vector3(.094,-.065,.095),Vector3(.104,-.042,.101),Vector3(.108,-.02,.106),
        Vector3(.109,.029,.108),Vector3(.101,.071,.099),Vector3(.078,.095,.082),
        Vector3(.02,.111,.034)],BLUSH,-1,0.,32)
    d.orb(HEAD+Vector3(0,.015,-.061),Vector3(.132,.151,.123),midnight_tone,-2,0.,22)
    for i in [-1.,1.]:
        var k:float=i
        d.orb(HEAD+Vector3(k*.105,-.027,.019),Vector3(.019,.028,.021),BLUSH,-2,0.,11)
        d.orb(HEAD+Vector3(k*.111,-.027,.036),Vector3(.009,.016,.007),SHADE,-2)
        d.orb(HEAD+Vector3(k*.101,-.049,.036),Vector3(.006,.007,.007),TRIM,-2)
        for j in 5:
            var start:=HEAD+Vector3(k*(.099-.009*j),.084,-.094+j*.027)
            var mid:=HEAD+Vector3(k*(.106+.003*j),-.03,-.118+j*.034)
            var end:=HEAD+Vector3(k*(.075+.015*j),-.129-.016*sin(j*3.),-.083+.021*j)
            strand(d,start,mid,end,.034 if j<4 else .022,midnight_tone if j%2==0 else hair_tone)
        strand(d,HEAD+Vector3(k*.069,.089,.039),HEAD+Vector3(k*.117,.008,.058),HEAD+Vector3(k*.085,-.083,.061),.023,hair_tone)
    for j in 11:
        var x:float=(j-5)*.017
        var p:=HEAD+Vector3(x+.019,.087,.106-4.78*x*x)
        var q:=p+Vector3(-.009,-.017,.014)
        var r:=p+Vector3(-.032+.014*cos(j*1.2),-.063+.008*sin(4.*j),.014)
        strand(d,p,q,r,.017,hair_tone if j in [1,4,7] else midnight_tone)

func strand(d,p:Vector3,q:Vector3,r:Vector3,width:float,tint:int):
    var last:=p
    for i in 4:
        var u:=(i+1)*.25
        var tip:=p.lerp(q,u).lerp(q.lerp(r,u),u)
        d.pipe(last,tip,width*(1.-float(i)*i*.0625),maxf(.0006,width*(1.-u*u)),tint,-2,0.,6)
        last=tip

func straw_hat(d):
    var origin:=HEAD+Vector3(0.,.063,-.005)
    d.ring(origin,[Vector3(.096,.002,.099),Vector3(.181,-.005,.171),
        Vector3(.208,-.015,.196),Vector3(.211,-.009,.199),
        Vector3(.184,.002,.178),Vector3(.141,.017,.135),
        Vector3(.135,.038,.131),Vector3(.124,.078,.119),
        Vector3(.097,.096,.095),Vector3(.064,.103,.064),
        Vector3(0.,.104,0.)],STRAW,-2,0.,34)
    d.ring(origin,[Vector3(.144,.011,.14),Vector3(.14,.029,.135),
        Vector3(.138,.039,.133)],dark_tone,-2,0.,34)
    d.ring(origin,[Vector3(.14,.03,.136),Vector3(.14,.034,.136)],TRIM,-2,0.,32)
    d.ring(origin,[Vector3(.209,-.016,.197),Vector3(.213,-.012,.201),
        Vector3(.211,-.007,.199)],linen_tone,-2,0.,34)
    var pin:=origin+Vector3(.106,.03,.099)
    for i in 6:
        var a:=TAU*i/6.
        d.orb(pin+Vector3(cos(a)*.021,sin(a)*.019,-.009*cos(a)),Vector3(.012,.015,.009),0xe84424,-2)
    d.orb(pin+Vector3(.006,.001,.006),Vector3(.011,.011,.009),0xffdb7e,-2)

func grip(d):
    # A curled thumb and index finger catch the narrow end of the kerchief.
    d.orb(WRIST+Vector3(-.003,.043,.012),Vector3(.042,.057,.028),BLUSH,2,0.,12)
    var thumb:=WRIST+Vector3(.022,.033,.023)
    var joint:=thumb+Vector3(.029,.035,.012)
    var pinch:=thumb+Vector3(-.009,.053,.026)
    d.pipe(thumb,joint,.018,.013,BLUSH,2)
    d.pipe(joint,pinch,.013,.01,BLUSH,2)
    d.orb(pinch,Vector3(.012,.013,.011),BLUSH,2)
    for k in 4:
        var a:=WRIST+Vector3((k-1.65)*.019,.078,.018)
        var b:=a+Vector3(.009*(k-2.),.037-.005*absf(k-2.),-.005)
        var c:=b+Vector3(.008*(k-2.),.039-.009*absf(k-2.),.015)
        if k==3:
            b=a+Vector3(.003,.036,.021)
            c=pinch+Vector3(.002,.013,.007)
        d.pipe(a,b,.0115,.01,BLUSH,2,0.,8)
        d.pipe(b,c,.0104,.0078,BLUSH,2,0.,8)
        d.orb(c,Vector3(.008,.01,.008),BLUSH,2)
    d.pipe(WRIST-Vector3.UP*.022,WRIST-Vector3.UP*.009,.028,.029,0x872e21,1,0.,12)
    d.orb(WRIST+Vector3(0.,-.015,.029),Vector3(.008,.008,.006),TRIM,1)

func cotton(d):
    for i in 33:
        for j in 11:
            for v in [Vector2(0,0),Vector2(0,1),Vector2(1,0),Vector2(0,1),Vector2(1,1),Vector2(1,0)]:
                var u:float=(i+v.x)/33.
                var a:float=(j+v.y)/11.
                var point:=WRIST+Vector3(.012-u*.734,.088-u*(.055+.279*a),.061+u*(.224-.101*a))
                d.st.set_color(Color.WHITE)
                d.st.set_uv(Vector2(3.+a,u))
                d.st.set_normal(Vector3.BACK)
                d.st.add_vertex(point)

func wave(side:float,amount:float,t:float,route:int):
    visible=amount>.003
    if not visible:return
    if traveller!=route:
        traveller=route
        mesh=travellers[route]
        wind.set_shader_parameter("style",float(route))
    # Wait until the lower sash is above the brim. The hand reaches
    # through the gap a little earlier, the fabric opens on the outside.
    position=Vector3(1.14,0.,(1.091+.34*smoothstep(.731,.965,amount))*side)
    scale=Vector3(1.,1.,side)
    wind.set_shader_parameter("cotton",[Color("ed4022"),Color("ffb646"),Color("49d1dc"),Color("ff7281")][route])
    wind.set_shader_parameter("wave",amount)
    wind.set_shader_parameter("clock",t)
    wind.set_shader_parameter("elbow",PIVOT)
    wind.set_shader_parameter("wrist",WRIST)
    wind.set_shader_parameter("head",HEAD)
