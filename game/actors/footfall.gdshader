shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform vec4 hours;
uniform sampler2D sun_print : repeat_disable, filter_linear;
uniform mat4 sun_lens;
varying vec3 pos;
varying vec3 norm;
varying float shade;
varying vec3 portrait;
varying float breath;

vec2 rotate2(vec2 p,float a){
    float c=cos(a),s=sin(a);
    return vec2(c*p.x-s*p.y,s*p.x+c*p.y);
}
void vertex(){
    float part=round(UV.x);
    float side=UV.y;
    float t=INSTANCE_CUSTOM.x;
    float strength=INSTANCE_CUSTOM.y;
    float turn=INSTANCE_CUSTOM.z;
    float stepTime=fract(t+(side>0.?.5:0.));
    float angle=6.283185*stepTime;
    float rise=strength*(-.034-.029*cos(2.*angle-.25));
    float swing=.017*strength*sin(6.283185*t);
    vec3 p=VERTEX;
    vec3 n=NORMAL;
    float phase=hours.x*1.73+INSTANCE_CUSTOM.w;
    breath=phase;
    portrait=part==11.?(p-vec3(0.,1.549,-.032))*10.:vec3(0.,0.,2.);
    if(part>=5. && part<7.5){
        // During stance the ground moves under the body. In recovery the
        // ankle passes below the knee. Blend a continuous sleeve across
        // the knee, rotating the foot separately about the heel.
        float recovery=smoothstep(.54,1.,stepTime);
        float walk=clamp(stepTime/.54,0.,1.);
        float flight=sin(3.141592*recovery);
        vec2 hip=vec2(.897+rise,0.);
        vec2 foot=vec2(.077+.117*strength*flight,.626*strength*(walk-.5-recovery)+side*.033*(1.-strength));
        vec2 leg=foot-hip;
        float span=length(leg);
        vec2 knee=.5*(foot+hip)+vec2(-leg.y,leg.x)/span*sqrt(max(.0001,.412*.412-.25*span*span));
        if(part<6.5){
            vec2 a=knee-hip, b=foot-knee;
            float u=atan(-a.y,-a.x),v=atan(-b.y,-b.x);
            float f=smoothstep(.417,.567,p.y);
            p.yz=mix(foot+rotate2(p.yz-vec2(.077,0.),v),hip+rotate2(p.yz-vec2(.897,0.),u),f);
            n.yz=rotate2(n.yz,mix(v,u,f));
        }else{
            float a=.37*flight*strength;
            p.yz=foot+rotate2(p.yz-vec2(.077,0.),a);
            n.yz=rotate2(n.yz,a);
        }
        p.x+=smoothstep(.09,.85,p.y)*swing;
    }else{
        bool head=part==1. || part==11.;
        bool scull=part==9.;
        if(part>=2. && part<=4.){
            float a=-cos(angle-.14)*(part>3.5?.123:.31)*strength+.043*sin(phase*.54+side);
            vec2 joint=vec2(1.332,0.);
            p.yz=joint+rotate2(p.yz-joint,a);
            n.yz=rotate2(n.yz,a);
        }
        if(part==12.){
            float loose=1.-smoothstep(.797,.958,p.y);
            p.z+=strength*loose*(p.z*.19-.017);
        }else if(part==8.){
            float loose=1.-smoothstep(.51,.93,p.y);
            float air=.024*sin(phase*1.35+p.x*12.);
            float sweep=cos(6.283185*t-.27);
            // The hem leads the bent knee on that side of the step.
            p.z+=loose*(air+strength*(.56*p.z-.057+.055*sweep*clamp(p.x*9.,-1.,1.)));
            p.y+=loose*.011*sin(phase+13.*p.x);
        }
        if(scull){
            float rock=.052*sin(.93*phase+.38);
            // The pole (side zero) is rigid. Move both hands with it,
            // allowing only the cloth between shoulder and cuff to flex.
            float weight=side==0.?1.:smoothstep(.027,.24,-p.z);
            vec2 joint=vec2(.0,1.115);
            p.xy=joint+rotate2(p.xy-joint,rock*weight);
            n.xy=rotate2(n.xy,rock*weight);
        }
        float yaw=.079*cos(t*6.283185)*strength;
        yaw+=.026*sin(.52*phase)*(1.-strength);
        if(head){
            yaw+=turn;
            float bow=.041*sin(.78*phase)+.033;
            vec2 neck=vec2(1.433,-.023);
            p.yz=neck+rotate2(p.yz-neck,bow);
            n.yz=rotate2(n.yz,bow);
        }
        p.xz=rotate2(p.xz,yaw);
        n.xz=rotate2(n.xz,yaw);
        p.y+=rise+.004*cos(phase);
        p.x+=swing;
    }
    VERTEX=p;
    norm=normalize(mat3(MODEL_MATRIX)*n);
    pos=(MODEL_MATRIX*vec4(p,1.)).xyz;
    shade=.41+.59*smoothstep(.0,.94,p.y);
}
void fragment(){
    vec3 n=normalize(norm);
    vec3 eye=normalize(CAMERA_POSITION_WORLD-pos);
    float d=distance(pos,CAMERA_POSITION_WORLD);
    vec3 q=(sun_lens*vec4(pos,1.)).xyz;
    vec2 v=texture(sun_print,.5+.5*q.xy).rg;
    float outside=step(.5*q.z+.4996,dot(v,vec2(256./257.,1./257.)));
    float edge=1.-abs(dot(n,eye));
    float gold=max(0.,dot(n,normalize(vec3(-.46,.73,-.34))));
    vec3 ambient=mix(vec3(.293,.33,.405),vec3(.109,.19,.35),hours.y);
    vec3 warm=mix(vec3(1.31,.798,.489),vec3(.93,.47,.205),hours.y);
    float lamp=max(dot(n,normalize(vec3(-.72,.59,.24))),0.)*(.32+.29*hours.y);
    vec3 c=COLOR.rgb*(ambient+warm*(lamp+outside*gold));
    c+=warm*(.029+.17*outside)*edge*edge*edge;
    if(portrait.z<-.47){
        // Paint on the compact head mesh in its own coordinates.
        // Pixel derivatives soften the eyes and brows at the far bank.
        vec2 p=vec2(abs(portrait.x),portrait.y);
        float aa=clamp(fwidth(portrait.y),.012,.19);
        float shut=smoothstep(.983,.999,cos(breath*1.19));
        vec2 d=p-vec2(.364,-.121);
        float lid=.05-1.91*d.x*d.x+.105*d.x;
        float open=.081-.073*shut;
        float lens=length(vec2(d.x*.784,d.y-lid+open-.019));
        float eye=length(vec2(d.x,(d.y+.018)*(1.+shut*5.)))-.064;
        float lash=max(abs(d.x)-.123,abs(d.y-lid)-.022);
        float brow=max(abs(d.x)-.143,abs(d.y-.197+1.53*d.x*d.x+.033*d.x)-.014);
        float mouth=max(p.x-.122,abs(p.y+.596-1.87*p.x*p.x)-.017);
        vec3 ink=vec3(.043,.016,.026);
        float mark=min(lash,min(eye,min(brow,mouth)));
        c*=mix(vec3(1.),vec3(1.,.59,.53),.39*exp(-17.*dot(d-vec2(.08,-.19),d-vec2(.08,-.19))));
        float detail=1.-smoothstep(.054,.185,aa);
        c=mix(c,vec3(.9,.77,.674),(1.-smoothstep(open-aa,open+aa,lens))*detail);
        c=mix(c,ink,(1.-smoothstep(-aa,aa,mark))*detail);
        c+=vec3(.725,.673,.547)*(1.-smoothstep(.009,.028,length(d-vec2(.02,.004))))*(1.-shut)*detail;
    }
    c*=shade;
    vec3 dust=mix(vec3(.255,.294,.36),vec3(.055,.102,.18),hours.y);
    ALBEDO=mix(c,dust,smoothstep(12.,98.,d)*.76);
}
