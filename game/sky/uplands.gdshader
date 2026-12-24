shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled;
uniform sampler3D eddies:repeat_enable, filter_linear;
uniform sampler2D bottom : filter_linear, repeat_disable;
uniform sampler2D courts : filter_linear_mipmap, repeat_disable;
uniform int kind;
uniform vec2 air;
varying vec3 world;
varying vec3 face;
varying vec4 tone;

float blot(vec3 p){return textureLod(eddies,p,0.).r;}
void vertex(){
    vec3 n=NORMAL;
    vec3 local=VERTEX;
    if(kind==1){
        // One shared mesh with independently raised or lowered branches.
        // The offset is constant within a lobe, including at the poles.
        float reach=fract(7.23*UV.y*INSTANCE_CUSTOM.w)-.5;
        local.y+=.463*reach;
    }
    vec3 p=(MODEL_MATRIX*vec4(local,1.)).xyz;
    if(kind==1){
        // Wind travels across a grove before reaching its neighbours.
        float strength=smoothstep(.21,1.96,VERTEX.y);
        float angle=air.x*1.764-p.z*.43+.18*p.x;
        p.xz+=strength*vec2(.092,.029)*(.56+.61*sin(angle)+.36*sin(1.913*angle+.479*p.x));
        n=normalize(MODEL_NORMAL_MATRIX*n);
        tone=INSTANCE_CUSTOM;
        tone.w*=UV.x;
    }else{
        tone=vec4(UV,0.,0.);
    }
    // The town roof hides the near boundary. Mist on the passes lifts
    // with the viewer's altitude. Distant silhouettes stay in perspective.
    world=p;
    face=n;
    float distance_xz=length(CAMERA_POSITION_WORLD.xz-p.xz);
    // Atmospheric perspective in the style of stacked ink washes.
    // No projection changes anywhere close to the flight corridor.
    float compress=smoothstep(51.,166.,distance_xz)*(1.-smoothstep(14.,26.5,air.y));
    float outer=smoothstep(194.,593.,distance_xz);
    p.y=13.274+(p.y-13.274)*(1.-.789*compress)*(1.-.671*outer);
    POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(p,1.);
}
void fragment(){
    vec3 eye=CAMERA_POSITION_WORLD-world;
    float d=length(eye);
    vec3 ray=-eye/max(.01,d);
    vec3 n=normalize(face);
    vec3 sun=normalize(vec3(-.841,.623,-.541));
    float west=pow(max(0.,dot(vec3(-.73,.19,-.65),ray)),4.);
    float light=tone.x;
    vec3 c;
    vec3 yard=vec3(0.);
    if(kind==0||kind==2){
        vec2 st=(vec2(world.x,-world.z)-vec2(-36.,164.))/vec2(72.,108.);
        vec2 inside=min(st,1.-st);
        float margin=min(inside.x,inside.y);
        if(margin>0.){
            // A single sample for the bank, with mipmaps for distant lanes.
            yard=textureLod(courts,st,log2(max(.994,d*.0089))).rgb*smoothstep(.0,.048,margin);
        }
    }
    if(kind==3){
        float lit=max(.0,dot(n,sun));
        float grain=blot(world*.146);
        c=COLOR.rgb*(vec3(.373,.456,.623)+vec3(1.26,.913,.631)*lit)*(.74+.44*grain);
        c*=.69+.31*smoothstep(12.943,17.18,world.y);
    }else if(kind==2){
        vec2 uv=world.xz*vec2(.022,.062);
        float ripple=blot(vec3(uv,.036*air.x));
        float wave=blot(vec3(uv*vec2(1.36,2.74)+.15*ripple,-.071*air.x));
        float ruffle=blot(vec3(uv*vec2(2.41,4.747),.119*air.x));
        vec3 a=normalize(vec3(.273*(ripple-.5)+.15*(wave-.5),1.,.734*(wave-.5)+.493*(ruffle-.5)));
        float glint=pow(max(0.,dot(reflect(ray,a),sun)),93.);
        vec2 bank=(vec2(world.x,-world.z)+vec2(144.,-154.))/vec2(288.,150.);
        float ground=textureLod(bottom,bank,0.).r*5.+10.;
        float shallow=smoothstep(11.36,13.49,ground+.36*(wave-.5));
        float froth=smoothstep(12.93,13.35,ground+.06*ruffle);
        float rim=pow(1.-abs(dot(a,ray)),3.);
        vec3 mirror=vec3(.088,.297,.309);
        float broken=blot(vec3(uv*vec2(7.6,9.5)+vec2(-.147*air.x,.0),1.));
        c=mix(vec3(.013,.079,.099),mirror,.131+.63*ripple+.25*wave);
        c=mix(c,vec3(.419,.486,.218),(.17+.374*broken)*shallow);
        c+=vec3(.732,.808,.641)*froth*smoothstep(.29,.784,ruffle);
        c+=vec3(1.,.843,.548)*(.32*rim+glint*(.038+1.77*broken));
        c*=.45+.79*smoothstep(.25,.72,blot(vec3(uv*.217,.008*air.x)));
        c+=vec3(.16,.219,.164)*smoothstep(.719,.778,broken)*(.29+wave);
        c*=mix(vec3(1.),vec3(.196,.392,.498),yard.r);
    }else{
        vec3 m=world*.011;
        vec3 p=vec3(world.x+world.z*.34,world.y*1.17,world.z);
        float ink=blot(m+vec3(.268,.341,.057));
        float grain=blot(p*.067);
        float fleck=blot(p*.216+grain*.17);
        float dark=1.-tone.y;
        float passing=blot(m*.306+vec3(-.0032*air.x,.061,.004*air.x));
        float shadow=smoothstep(.24,.68,passing);
        light*=.39+.61*shadow;
        light*=mix(.86,1.15,fleck);
        float lit=clamp(dot(n,sun),.0,1.);
        float edge=clamp(1.+dot(n,ray),0.,1.);
        float scatter=pow(edge,4.)*west*light;
        float change=.64*ink+.26*grain+.21*fleck;
        vec3 jade=vec3(.042,.132,.124);
        vec3 green=vec3(.232,.372,.104);
        vec3 moss=mix(jade,green,smoothstep(.346,.74,change));
        vec3 fill=vec3(.251,.422,.614)*(.65+.41*tone.y);
        vec3 gold=vec3(1.22,.97,.549)*light;
        if(kind==1){
            float tips=blot(p*.279+fleck*.074);
            float veins=blot(p*.743+tips*.106);
            vec3 bud=vec3(tips-.54,veins-.59,fleck-.51);
            n=normalize(n+.95*bud);
            lit=max(0.,dot(n,sun));
            float sprig=clamp(.47*change+.73*tone.z+.25*(fleck-.5)+.165*(tone.w-.36),0.,1.);
            float high=clamp(n.y*.67+.43,0.,1.);
            vec3 leaf=mix(vec3(.031,.122,.111),vec3(.278,.401,.108),smoothstep(.37,.8,sprig));
            leaf=mix(leaf,vec3(.675,.319,.05),smoothstep(.825,.953,sprig));
            c=leaf*(fill*(.473+.758*high)+gold*(.107+lit));
            c*=.469+.37*high+.47*(fleck-.34)+.157*tone.w+.411*(tips-.37)+.34*(veins-.41);
            // Keep the canopy opaque for early depth rejection. Break the
            // grazing edge into dark leaves and lit tips using the samples
            // already fetched for the normals, in the same wind field.
            float bunch=.35*fleck+.49*tips+.16*veins;
            float pores=smoothstep(.327,.68,bunch);
            c*=.761+.396*pores;
            c+=vec3(.569,.427,.156)*scatter*(.18+.62*grain);
            c+=gold*vec3(.266,.343,.068)*pores*pores*edge*high;
        }else{
            float cliff=1.-smoothstep(.45,.79,n.y+.232*(grain-.512)+.336*(fleck-.5));
            float fractures=blot(vec3(p.x*.057,p.y*.017,p.z*.097)+.14*grain);
            float lichen=smoothstep(.487,.768,.36*grain+.64*fractures);
            vec3 rock=mix(vec3(.079,.132,.161),vec3(.443,.406,.309),.54*fractures+.319*grain+.183*fleck);
            rock*=.59+.711*fractures+.17*step(.717,fleck);
            float rice=(1.-smoothstep(16.,25.,world.y))*smoothstep(.62,.94,n.y);
            float step_edge=abs(fract(world.y*1.823)-.5);
            vec3 paddies=mix(vec3(.151,.286,.113),vec3(.521,.499,.093),ink);
            paddies=mix(paddies,vec3(.216,.378,.337),.51*smoothstep(.51,.85,grain));
            paddies*=.78+.4*step_edge+.54*(fleck-.42);
            moss=mix(moss,paddies,rice);
            if(yard.b>.01){
                vec3 shoots=mix(vec3(.036,.113,.054),vec3(.629,.751,.166),yard.b);
                moss=mix(moss,shoots*(.71+.55*grain),smoothstep(.015,.146,yard.b));
            }
            vec3 gravel=mix(vec3(.29,.17,.073),vec3(.88,.678,.382),.65*grain+.27*fleck);
            moss=mix(moss,gravel,yard.g*.956);
            vec3 tint=mix(moss,rock,cliff*(1.-.62*lichen));
            c=tint*(fill*(1.-.41*dark)+gold*(.087+.914*lit));
            c*=.744+.456*grain+.39*(fleck-.51);
            c+=vec3(.058,.061,.034)*light*lit*smoothstep(.71,.95,fleck);
            // Pale aggregate still catches diffuse light under the
            // northern cliff, where direct light misses the lanes.
            c+=yard.g*vec3(.101,.083,.066)*(.62+.61*grain);
            c*=mix(vec3(1.),vec3(.211,.304,.439),yard.r);
        }
    }
    // Layered, warm mist on the valley floor, cooler in the valleys to
    // the east. The sun still catches the tops of the distant hills.
    float opened=smoothstep(15.4,27.5,air.y);
    float fog=1.-exp(-max(0.,d-3.)*(.0051+.0032*(1.-opened)));
    float valley=exp(-max(.0,world.y-14.)*.037);
    float picked=blot(world*.004+vec3(.0014*air.x,0.,.63));
    float floorMist=smoothstep(12.,104.,d)*valley*(.022+.186*picked);
    fog+=floorMist*(1.-fog);
    fog=mix(fog,1.,smoothstep(282.+opened*211.,540.+opened*215.,d));
    vec3 pearl=mix(vec3(.41,.654,.823),vec3(.986,.842,.597),smoothstep(-.2,.65,-ray.x)*.71);
    vec3 mist=mix(vec3(.156,.343,.463),pearl,smoothstep(.04,.99,fog));
    mist+=vec3(.227,.133,.033)*west*picked;
    c=mix(c,mist,fog);
    c+=vec3(.094,.051,.024)*west*pow(1.-clamp(-ray.y,0.,1.),5.);
    vec3 sky=mix(pearl,vec3(.032,.227,.51),smoothstep(-.02,.55,ray.y));
    ALBEDO=mix(c,sky,smoothstep(265.+opened*89.,574.,d));
}
