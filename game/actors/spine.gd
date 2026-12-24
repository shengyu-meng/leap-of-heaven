extends RefCounted
# Centripetal Catmull-Rom with a second sampling by arc length. Carry the
# frame along the curve so scales do not twist at a vertical tangent.
const COUNT:=169
const DIVISIONS:=200
var texture:ImageTexture
var samples:=PackedVector3Array()
var distances:=PackedFloat32Array()
var track:=PackedVector3Array()
var bones:Array[Transform3D]=[]
var columns:=PackedFloat32Array()
var radii:=PackedFloat32Array()
var coefficient:=PackedVector3Array()

func _init():
    columns.resize(COUNT*12)
    track.resize(COUNT)
    samples.resize(DIVISIONS+1)
    distances.resize(DIVISIONS+1)
    coefficient.resize(4*9)
    for i in COUNT:
        var v:=float(i)/(COUNT-1.)
        radii.append((.449+.062*sin(PI*v))*pow(1.-v,.345)*(1.-.337*smoothstep(.78,1.,v))*(1.-smoothstep(164.,165.,float(i))))
        bones.append(Transform3D.IDENTITY)
    texture=ImageTexture.create_from_image(Image.create_from_data(COUNT,3,false,Image.FORMAT_RGBAF,columns.to_byte_array()))

func coefficients(knots:PackedVector3Array):
    for i in 9:
        var b:=knots[i]
        var c:=knots[i+1]
        var a:=knots[i-1] if i>0 else 2.*b-c
        var d:=knots[i+2] if i<8 else 2.*c-b
        var u:=sqrt(maxf(.0001,a.distance_to(b)))
        var v:=sqrt(maxf(.0001,b.distance_to(c)))
        var w:=sqrt(maxf(.0001,c.distance_to(d)))
        var s:=v*((b-a)/u-(c-a)/(u+v)+(c-b)/v)
        var e:=v*((c-b)/v-(d-b)/(v+w)+(d-c)/w)
        coefficient[4*i]=b
        coefficient[4*i+1]=s
        coefficient[4*i+2]=3.*(c-b)-2.*s-e
        coefficient[4*i+3]=2.*(b-c)+s+e

func point(t:float)->Vector3:
    var i:=mini(8,int(t))
    var u:=t-i
    var k:=i*4
    return coefficient[k]+u*(coefficient[k+1]+u*(coefficient[k+2]+u*coefficient[k+3]))

func update(knots:PackedVector3Array,size:float,orientation:Basis):
    coefficients(knots)
    samples[0]=knots[0]
    var total:=0.
    for i in range(1,DIVISIONS+1):
        samples[i]=point(9.*i/DIVISIONS)
        total+=samples[i].distance_to(samples[i-1])
        distances[i]=total
    var index:=0
    for i in COUNT:
        var length:=total*i/(COUNT-1.)
        while index<DIVISIONS-1 and distances[index+1]<length:index+=1
        var f:=(length-distances[index])/maxf(.0001,distances[index+1]-distances[index])
        track[i]=point(9.*(index+f)/DIVISIONS)
    var up:=orientation.y
    var last:=-orientation.z
    var direction:=last
    for i in COUNT:
        if i<COUNT-1:direction=(track[i+1]-track[i]).normalized()
        up=Quaternion(last,direction)*up
        var side:=direction.cross(up).normalized()
        up=(up+side*side.y*.112).normalized()
        side=direction.cross(up).normalized()
        up=side.cross(direction).normalized()
        last=direction
        bones[i]=Transform3D(Basis(side,up,-direction),track[i])
        var k:=4*i
        columns[k]=track[i].x
        columns[k+1]=track[i].y
        columns[k+2]=track[i].z
        columns[k+3]=radii[i]*size
        k+=COUNT*4
        columns[k]=side.x
        columns[k+1]=side.y
        columns[k+2]=side.z
        k+=COUNT*4
        columns[k]=up.x
        columns[k+1]=up.y
        columns[k+2]=up.z
    texture.update(Image.create_from_data(COUNT,3,false,Image.FORMAT_RGBAF,columns.to_byte_array()))
