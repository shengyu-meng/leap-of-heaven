extends MultiMeshInstance3D
# Analytic particles. Clip to a circumscribed cone per ellipsoid. Neither its
# orientation nor its density depends on which way the camera is facing.
var ink:=ShaderMaterial.new()
var rnd:=RandomNumberGenerator.new()
var seeds:Array[Vector4]=[]
var tint:Array[Color]=[]

func emit_bank(center:Vector3,r:float,amount:int,opacity:float):
    for i in amount:
        var a:=rnd.randf()*TAU
        var f:=sqrt(rnd.randf())
        var p:=center+r*Vector3(cos(a)*f,(1.-f)*.48+rnd.randf_range(-.24,.24),sin(a)*f*.68)
        var radius:=r*rnd.randf_range(.25,.64)*(1.18-.4*f)
        seeds.append(Vector4(p.x,p.y,p.z,radius))
        tint.append(Color(rnd.randf(),rnd.randf(),rnd.randf(),opacity))

func populate(anchors:Array,home:=false):
    rnd.seed=15231 if home else 79541
    # Three uneven ranges, continuing behind the camera for free orbit.
    for i in 86:
        var a:=TAU*i/86.
        var r:=rnd.randf_range(177.,321.)
        var h:=rnd.randf_range(-.13,.09) if not home else rnd.randf_range(.036,.19)
        if i%7==0:h+=.18
        emit_bank(Vector3(sin(a)*r,r*h+(15. if home else 0.),-cos(a)*r),rnd.randf_range(17.,49.),16,.67)
    if home:
        # The late flight crosses two successively higher cloud banks.
        for i in 44:
            var d:=rnd.randf_range(296.,644.)
            var x:=(1. if i%2 else -1.)*rnd.randf_range(39.,237.)
            emit_bank(Vector3(x,rnd.randf_range(66.,166.),-d),rnd.randf_range(27.,63.),11,.51)
        for i in 17:
            emit_bank(Vector3(rnd.randf_range(-151.,151.),rnd.randf_range(94.,141.),-rnd.randf_range(358.,456.)),rnd.randf_range(24.,46.),13,.57)
    else:
        for v in anchors:
            emit_bank(Vector3(v[0],v[1],v[2]),v[3]*.36,12,.19)
        for i in 59:
            emit_bank(Vector3(rnd.randf_range(-96.,96.),rnd.randf_range(-148.,-124.),-12.*i),rnd.randf_range(14.,34.),12,.39)
    build(home)

func mane(index:int,noise:Texture3D):
    rnd.seed=7563+index
    for i in (114 if index==0 else (47 if index<6 else 28)):
        var a:=rnd.randf_range(0.,TAU)
        var z:=rnd.randf_range(-.91,.91)
        var f:=sqrt(1.-z*z)*rnd.randf_range(.48,.93)
        var p:=Vector3(cos(a)*f,sin(a)*f,z)
        var r:=rnd.randf_range(.16,.39)
        if index>=6:
            p.y=p.y*.51-.16
            r*=.68
        if index==0:
            p=p*Vector3(.38,.33,.43)+Vector3(0.,-.04,-.31)
            r*=.32
            # Escaping vapour at the temples replaces the drawn whiskers.
            # Keep the short curlers asymmetrical and clear of the eyes.
            if i%3==0:
                p=Vector3((-1. if i%2 else 1.)*rnd.randf_range(.22,.36),
                    rnd.randf_range(-.18,.24),rnd.randf_range(-.18,.52))
                r*=1.15
        seeds.append(Vector4(p.x,p.y,p.z,r))
        # Keep the side within [0,1] for packed MultiMesh custom data.
        tint.append(Color(rnd.randf(),rnd.randf(),rnd.randf(),.25 if p.x<0. else .75))
    build(false)
    layers=2
    ink.set_shader_parameter("dragon",true)
    ink.set_shader_parameter("eddies",noise)
    ink.render_priority=7

func build(home:bool):
    var batch:=MultiMesh.new()
    batch.transform_format=MultiMesh.TRANSFORM_3D
    batch.use_custom_data=true
    var shell:=SurfaceTool.new()
    shell.begin(Mesh.PRIMITIVE_TRIANGLES)
    # Six triangles bound the projected tangent circle in unit-sphere space.
    for i in range(1,7):
        for j in [0,i,i+1]:
            var a:=TAU*float(j)/8.
            shell.add_vertex(Vector3(cos(a),sin(a),0.)*1.083)
    shell.index()
    batch.mesh=shell.commit()
    batch.instance_count=seeds.size()
    for i in seeds.size():
        var v:=seeds[i]
        batch.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*v.w),Vector3(v.x,v.y,v.z)))
        batch.set_instance_custom_data(i,tint[i])
    multimesh=batch
    custom_aabb=AABB(Vector3(-500.,-350.,-1250.),Vector3(1000.,800.,1850.))
    cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    ink.shader=preload("res://sky/condensate.gdshader")
    ink.set_shader_parameter("home",home)
    ink.render_priority=-40
    material_override=ink
    seeds.clear()
    tint.clear()

func weather(t:float,night:float,eye:Vector3):
    ink.set_shader_parameter("weather",Vector2(t,night))
    ink.set_shader_parameter("eye",eye)
