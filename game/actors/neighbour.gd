extends RefCounted
# Tailored, joint-labelled silhouettes, facing local -Z. The same mesh
# walks on different platforms. UV.x identifies the moving part, UV.y
# is its side. These meshes are shared by the street and its reflection.
var st:=SurfaceTool.new()
const COATS:=[0x8f392b,0xefc064,0x255c66,0xe2cda2,0x3b5567,0xab6240,0x59395b,0x375870]
const INK:=0x252635
const HAIR:=0x211a26
const SKIN:=0xf5b78e
const GOLD:=0xefaf58
const FABRIC:=0xede1c6

func vertex(p:Vector3,n:Vector3,colour:int,joint:int,side:float):
    var c:=Color.hex((colour<<8)|255).srgb_to_linear()
    st.set_color(c)
    st.set_uv(Vector2(joint,side))
    st.set_normal(n.normalized())
    st.add_vertex(p)

func ring(root:Vector3,shape:Array,cs:int,part:int,side:=0.,segments:=10):
    for j in shape.size()-1:
        var first:Vector3=shape[j]
        var second:Vector3=shape[j+1]
        var slope:=first-second
        for i in segments:
            for corner in [0,3,2,0,1,3]:
                var row:=second if corner>1 else first
                var a:float=(i+corner%2)*TAU/segments
                var normal:=Vector3(cos(a)*(-slope.y),.5*(slope.x+slope.z),sin(a)*(-slope.y))
                vertex(root+row*Vector3(cos(a),1.,sin(a)),normal,cs,part,side)

func orb(p:Vector3,r:Vector3,col:int,joint:int,side:=0.,n:=8):
    var profile:=[]
    for i in 6:
        var a:=PI*(i*.2-.5)
        profile.append(r*Vector3(cos(a),sin(a),cos(a)))
    ring(p,profile,col,joint,side,n)

func pipe(a:Vector3,b:Vector3,r:float,s:float,col:int,joint:int,side:=0.,count:=7):
    var along:=(b-a).normalized()
    var right:=along.cross(Vector3.BACK if absf(along.z)<.93 else Vector3.UP).normalized()
    var wide:=along.cross(right)
    for i in count:
        for corner in [0,3,2,0,1,3]:
            var angle:float=TAU*(i+corner%2)/count
            var n:=cos(angle)*right+sin(angle)*wide
            vertex(b+n*s if corner>1 else a+n*r,n,col,joint,side)

func parcel(o:Vector3,box:Vector3,col:int,joint:int,side:float):
    for axis in 3:
        var i:=(axis+1)%3
        var j:=(axis+2)%3
        for edge in [-1.,1.]:
            var n:=Vector3.ZERO
            n[axis]=edge
            for corner in [0,3,2,0,1,3]:
                var q:=n
                q[i]=1. if corner%2 else -1.
                q[j]=1. if corner>=2 else -1.
                vertex(o+q*box*.5,n,col,joint,side)

func umbrella(tone:int):
    var top:=Vector3(.122,2.108,-.196)
    pipe(Vector3(.246,.881,-.23),top+Vector3.UP*.046,.012,.008,0x513427,0)
    orb(top+Vector3.UP*.027,Vector3(.026,.051,.026),GOLD,0)
    for i in 14:
        var tint:=tone if i%2 else (0xb72f21 if tone==0xe1462b else 0x2c766e)
        for j in 3:
            var band:=[Vector2(.001,0.),Vector2(.32,-.062),Vector2(.57,-.171),Vector2(.681,-.247)]
            for c in [0,3,2,0,1,3]:
                var v:Vector2=band[j+(1 if c>=2 else 0)]
                var theta:float=(i+c%2)*TAU/14.
                var tangent:=Vector3(cos(theta),0.,sin(theta))
                vertex(top+tangent*v.x+Vector3.UP*v.y,Vector3.UP+tangent*v.x,tint,0,0.)
        var rim:=Vector3(cos(TAU*i/14.),0.,sin(TAU*i/14.))
        pipe(top+rim*.304+Vector3.DOWN*.074,top+rim*.695+Vector3.DOWN*.259,.008,.004,GOLD,0,0.,4)

# An elliptical cross section follows the chest, jaw, shoe or trouser leg.
# Rows encode the two radii, level, and front/back offset in metres.
func cut(origin:Vector3,rows:Array,col:int,part:int,side:=0.,n:=12,fold:=0.):
    for j in rows.size()-1:
        for i in n:
            for step in [0,1,3,0,3,2]:
                var key:int=j+(step>>1)
                var row:Vector4=rows[key]
                var a:float=TAU*(i+step%2)/n
                var c:=cos(a)
                var s:=sin(a)
                var u:=1.+fold*sin(8.*a)*(1.-smoothstep(.52,.965,row.y))
                var tang:Vector4=rows[mini(key+1,rows.size()-1)]-rows[maxi(0,key-1)]
                var axis:=Vector3(tang.x*c,tang.y,tang.z*s+tang.w)
                var across:=Vector3(-s*row.x,0.,c*row.z)
                var normal:=axis.cross(across).normalized()
                var p:=Vector3(row.x*c*u,row.y,row.w+row.z*s*u)
                vertex(origin+p,normal,col,part,side)

# Ring normals average the two adjoining segments so a rounded sleeve
# follows the elbow without an intersecting joint sphere.
func sweep(knots:Array,colour:int,part:int,side:=0.,n:=10):
    var previous:=[]
    var normal:=[]
    var along:Vector3=(knots[1][0]-knots[0][0]).normalized()
    var x:=along.cross(Vector3.BACK if absf(along.z)<.85 else Vector3.LEFT).normalized()
    for j in knots.size():
        var row:Array=knots[j]
        var lo:Array=knots[maxi(0,j-1)]
        var hi:Array=knots[mini(knots.size()-1,j+1)]
        var axis:Vector3=hi[0]-lo[0]
        along=axis.normalized()
        x=(x-along*x.dot(along)).normalized()
        var y:=along.cross(x)
        var slope:float=(hi[1]-lo[1])/maxf(.0001,axis.length())
        var points:=[]
        var normals:=[]
        for i in n:
            var a:float=TAU*i/n
            var radial:=x*cos(a)+y*sin(a)
            points.append(row[0]+radial*row[1])
            normals.append(radial-along*slope)
        if j>0:
            for i in n:
                for step in [0,1,3,0,3,2]:
                    var k:int=(i+step%2)%n
                    vertex(points[k] if step>=2 else previous[k],normals[k] if step>=2 else normal[k],colour,part,side)
        previous=points
        normal=normals

func shoes_and_trousers(k:float,light:bool,uniform:bool):
    var offset:=Vector3(.086*k,0.,0.)
    var col:=0x35405b if uniform else 0x4a3943 if light else INK
    cut(offset,[
        Vector4(.047,.066,.045,.0),Vector4(.052,.116,.05,.004),
        Vector4(.049,.142,.05,.006),Vector4(.055,.269,.063,.012),
        Vector4(.063,.334,.069,.013),Vector4(.055,.419,.061,.001),
        Vector4(.057,.469,.065,-.005),Vector4(.064,.489,.071,-.005),
        Vector4(.062,.531,.067,0.),Vector4(.068,.606,.078,.003),
        Vector4(.076,.727,.085,.007),Vector4(.071,.777,.078,.005),
        Vector4(.053,.834,.058,.004),Vector4(.034,.911,.049,0.)],col,5,k,10)
    cut(offset,[Vector4(.051,.099,.051,.003),Vector4(.054,.103,.054,.003),
        Vector4(.054,.133,.056,.003),Vector4(.052,.138,.051,.003)],0x535367 if light else 0x323445,5,k,10)
    cut(offset,[Vector4(.053,.004,.115,-.046),Vector4(.056,.026,.119,-.048),
        Vector4(.053,.044,.111,-.046),Vector4(.04,.062,.076,-.013),
        Vector4(.044,.091,.057,.002),Vector4(.041,.114,.046,.004)],0x542f27 if light else 0x37272d,7,k)
    cut(offset,[Vector4(.049,0.,.114,-.046),Vector4(.056,.008,.122,-.046),
        Vector4(.056,.024,.123,-.046)],0x221923,7,k)
    pipe(offset+Vector3(.034,.064,-.069),offset+Vector3(-.034,.064,-.069),.005,.005,0xb58a62,7,k)

func case_at(hand:Vector3,k:float):
    for sign_z in [-1.,1.]:
        pipe(hand,hand+Vector3(0.,-.103,.079*sign_z),.01,.011,0x492e1e,4,k)
    var o:=hand+Vector3.DOWN*.232
    parcel(o,Vector3(.128,.269,.386),0x713e26,4,k)
    parcel(o+Vector3.UP*.089,Vector3(.137,.034,.392),0x502b26,4,k)
    for a in [-1.,1.]:
        parcel(o+Vector3(0.,0.,a*.119),Vector3(.135,.273,.021),0xc37e44,4,k)
        parcel(o+Vector3(-.069,.078,a*.119),Vector3(.009,.026,.038),GOLD,4,k)
    parcel(o+Vector3(-.071,.033,.026),Vector3(.006,.057,.081),FABRIC,4,k)

func sleeves(style:int,k:float,coat:int):
    var load:=k<0 and style in [1,2,4]
    var rain:=k>0. and style in [0,2]
    var row:=style==7
    var broad:=style in [1,4,5,7]
    var shoulder:=Vector3(k*(.171 if broad else .153),1.332,.0)
    var elbow:=Vector3(k*(.222 if broad else .207),1.059,.022)
    var hand:=Vector3(k*.224,.743,-.089)
    var joint:=2 if k<0. else 3
    if row:
        # The hands sit 36 cm apart in X on the same straight scull.
        elbow=Vector3(.247*k,1.121 if k<0. else 1.066,-.087)
        hand=Vector3(.18*k,1.115-.18*k,-.318)
        joint=9
    elif rain:
        elbow=Vector3(.253,1.028,.021)
        hand=Vector3(.216,1.164,-.221)
        joint=0
    elif load:
        hand=Vector3(-.289,.721,-.012)
        elbow.x=-.242
        joint=4
    var radius:=.066 if broad else .061
    var reach:=(hand-elbow).normalized()
    var wrist:=hand-reach*.061
    var hem:=wrist-reach*(.066 if style in [3,5,7] else .017)
    var top:=shoulder+Vector3(-.052*k,.044,0.)
    sweep([[top,.018],[shoulder+Vector3(-k*.024,.024,0.),radius*.702],
        [shoulder+Vector3(-.005*k,-.007,0.),radius*.965],[shoulder.lerp(elbow,.26),radius],
        [shoulder.lerp(elbow,.74),radius*.87],[elbow.lerp(shoulder,.133),.057],
        [elbow,.055],[elbow.lerp(hem,.303),.052],
        [hem-reach*.046,.044],[hem-reach*.028,.048],[hem,.041]],coat,joint,k)
    var cuff:=FABRIC if style in [0,1,4,7] else 0x404159
    sweep([[hem-.034*reach,.048],[hem-.031*reach,.05],[hem-.004*reach,.047],
        [hem+.002*reach,.042],[hem+.002*reach,.026]],cuff,joint,k)
    if style in [2,4,5]:
        pipe(hem-.018*reach,hem-.011*reach,.05,.05,GOLD,joint,k,10)
    sweep([[hem-.023*reach,.035],[wrist,.024],[hand,.033],
        [hand+.022*reach,.029],[hand+.044*reach,.012]],SKIN,joint,k)
    var thumb:=hand+Vector3(-.026*k,0.,-.013)
    pipe(thumb-reach*.017,thumb+.022*reach,.016,.011,SKIN,joint,k)
    if load:case_at(hand,k)

func scull():
    var pivot:=Vector3(0.,1.115,-.318)
    var dir:=Vector3(1.,-1.,0.)
    pipe(pivot-dir*.373,pivot+dir*1.96,.022,.032,0x7d4627,9,0.,10)
    for a in [-.32,.341,.40,1.43]:
        pipe(pivot+dir*a,pivot+dir*(a+.024),.032,.032,GOLD,9,0.,10)
    sweep([[pivot+1.59*dir,.027],[pivot+1.818*dir,.071],[pivot+1.99*dir,.064],[pivot+2.042*dir,.006]],0x4b3223,9)

func portrait(style:int,coat:int):
    # A palm-width cheek, a tapered jaw and a short nape. Material 11
    # carries the expression in head space so it follows the head turn.
    var head:=Vector3(0.,1.549,-.032)
    var shade:int=[0x322535,0x33282b,0x342329,0x271e2b,0x292334,0x5b392a,0x242235,0x57515a][style]
    cut(head,[Vector4(.012,-.107,.023,-.053),Vector4(.039,-.099,.042,-.042),
        Vector4(.066,-.078,.068,-.026),Vector4(.081,-.051,.081,-.012),
        Vector4(.087,-.018,.089,-.008),Vector4(.089,.021,.089,-.008),
        Vector4(.085,.062,.086,-.005),Vector4(.062,.089,.071,-.004),
        Vector4(.013,.107,.022,.0)],SKIN,11,0.,18)
    var long:=style in [0,3,6]
    for k in [-1.,1.]:
        orb(head+Vector3(.084*k,-.025,-.004),Vector3(.012,.022,.016),SKIN,1)
        if long:orb(head+Vector3(.089*k,-.047,-.01),Vector3(.007,.009,.007),GOLD,1,0.,6)
        sweep([[head+Vector3(k*.066,.078,-.052),.021],[head+Vector3(k*.082,.03,-.042),.019],
            [head+Vector3(k*.085,-.016,-.031),.013],[head+Vector3(k*.081,-.055,-.023),.002]],shade,1,0.,7)
    # A fringe swept to one side. The flying tips end above the brows.
    var short:=.064 if long else .0
    cut(head,[Vector4(.022,-.094-short,.029,.074),Vector4(.075,-.076-short,.052,.06),
        Vector4(.096,-.024,.071,.041),Vector4(.101,.047,.095,.019),Vector4(.089,.096,.096,.0),
        Vector4(.056,.125,.068,.0),Vector4(.002,.134,.003,.0)],shade,1,0.,15)
    for k in [-1.,1.]:
        for i in 3:
            var factor:float=i*.011
            sweep([[head+Vector3(.018,.108,-.039),.022],
                [head+Vector3(k*.036,.079+factor,-.071+factor),.026],
                [head+Vector3(k*(.066-factor),.047-.23*factor,-.068-factor*.56),.017],
                [head+Vector3(k*(.089-factor),.008+factor,-.044-factor*1.24),.002]],shade if i!=1 else 0x443036,1,0.,7)
    if style in [1,4,5]:
        var cap:=0x28374e if style==4 else 0x794431 if style==5 else 0x5f4a39
        cut(head,[Vector4(.104,.051,.12,-.004),Vector4(.109,.073,.127,.0),
            Vector4(.119,.101,.133,-.01),Vector4(.097,.132,.117,-.016),
            Vector4(.004,.145,.004,-.01)],cap,1,0.,18)
        orb(head+Vector3(.0,.055,-.091),Vector3(.094,.011,.086),cap,1,0.,14)
        if style==4:
            pipe(head+Vector3(0.,.083,-.129),head+Vector3(0.,.083,-.14),.017,.016,GOLD,1)
    elif style==7:
        # An old bamboo rain hat, bound around the rim.
        cut(head,[Vector4(.246,.029,.251,.0),Vector4(.213,.059,.22,.0),
            Vector4(.092,.128,.09,.0),Vector4(.013,.167,.013,.0)],0xcf9559,1,0.,21)
        cut(head,[Vector4(.247,.026,.252,.0),Vector4(.248,.034,.253,.0)],0x885232,1,0.,21)
        for i in 12:
            var a:=TAU*i/12.
            pipe(head+Vector3(0.,.171,0.),head+Vector3(cos(a)*.237,.041,sin(a)*.242),.004,.003,0xf1bf7a,1,0.,4)
    elif style==3:
        sweep([[head+Vector3(0.,-.014,.099),.049],[head+Vector3(.016,-.143,.148),.064],
            [head+Vector3(.027,-.312,.156),.048],[head+Vector3(.047,-.397,.147),.006]],shade,1)
        orb(head+Vector3(.0,-.092,.131),Vector3(.064,.02,.06),0xb53127,1)
    else:
        orb(head+Vector3(.0,.046,.116),Vector3(.068,.068,.068),shade,1,0.,12)
        pipe(head+Vector3(-.105,.043,.113),head+Vector3(.095,.063,.111),.005,.005,GOLD,1)
        orb(head+Vector3(.066,.062,.119),Vector3(.024,.018,.022),0xe49560 if style==6 else coat,1)

func bodice(style:int,coat:int):
    var formal:=style in [1,4,7]
    var wide:=.018 if formal or style==5 else 0.
    var skirt:=style in [0,3,6]
    var hem:=.934 if skirt else .807
    var trim:=0xeab577 if style in [0,4,7] else FABRIC
    if skirt:
        var dye:int={0:0x713532,3:0x385653,6:0x382c48}[style]
        cut(Vector3.ZERO,[Vector4(.242,.502,.203,-.006),Vector4(.237,.531,.199,-.005),
            Vector4(.212,.716,.164,.0),Vector4(.171,.932,.132,.009),
            Vector4(.142,1.034,.11,.0)],dye,8,0.,32,.054)
        cut(Vector3.ZERO,[Vector4(.242,.518,.203,-.006),Vector4(.24,.531,.2,-.005)],coat,8,0.,32,.054)
    cut(Vector3.ZERO,[
        Vector4(.188+wide,hem,.143,.002),Vector4(.182+wide,hem+.036,.14,.0),
        Vector4(.139+wide,1.021,.105,.004),Vector4(.133+wide,1.094,.098,.0),
        Vector4(.157+wide,1.208,.119,-.014),Vector4(.168+wide,1.281,.108,-.003),
        Vector4(.172+wide,1.336,.093,.0),Vector4(.147+wide,1.373,.078,.0),
        Vector4(.075,1.418,.063,.0),Vector4(.033,1.421,.036,.0)],coat,12,0.,16)
    # Collar, lapels and fastenings. A second colour across the back
    # gives a different silhouette from the departing side.
    pipe(Vector3(0.,1.352,.0),Vector3(0.,1.508,-.019),.051,.046,SKIN,0,0.,11)
    var scarf:=0x9e3827 if style in [3,5,7] else trim
    cut(Vector3.ZERO,[Vector4(.103,1.395,.087,-.006),Vector4(.092,1.417,.083,-.008),
        Vector4(.061,1.438,.061,-.013)],scarf,0,0.,14)
    if style in [0,2,6]:
        cut(Vector3.ZERO,[Vector4(.195,1.267,.137,-.011),Vector4(.193,1.341,.117,-.005),
            Vector4(.144,1.386,.106,.0),Vector4(.086,1.421,.076,.0)],0x33394c if style==6 else 0x885038 if style==0 else 0x214953,0,0.,16)
        cut(Vector3.ZERO,[Vector4(.198,1.272,.139,-.011),Vector4(.197,1.282,.137,-.011)],trim,0,0.,16)
    else:
        for k in [-1.,1.]:
            sweep([[Vector3(.06*k,1.406,-.065),.017],[Vector3(.043*k,1.338,-.088),.019],
                [Vector3(.0,1.231,-.133),.004]],scarf,0,0.,6)
    if formal or style==6:
        cut(Vector3.ZERO,[Vector4(.144+wide,1.015,.112,.0),Vector4(.14+wide,1.057,.108,.0)],0x452f31,0,0.,14)
        parcel(Vector3(0.,1.035,-.11),Vector3(.041,.023,.008),GOLD,0,0.)
    if style==4:parcel(Vector3(-.084,1.288,-.1),Vector3(.064,.029,.014),GOLD,0,0.)
    for p in [Vector3(.0,1.205,-.134),Vector3(.0,1.135,-.113),Vector3(.0,1.075,-.102)]:
        orb(p,Vector3(.008,.008,.005),trim,0,0.,6)

func sew(style:int)->ArrayMesh:
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var coat:int=COATS[style]
    for side in [-1.,1.]:
        shoes_and_trousers(side,style in [0,1,5],style in [4,7])
        sleeves(style,side,coat)
    bodice(style,coat)
    portrait(style,coat)
    if style in [0,2]:umbrella(0xe1462b if style==0 else 0x3d9f86)
    if style==7:scull()
    st.index()
    return st.commit()
