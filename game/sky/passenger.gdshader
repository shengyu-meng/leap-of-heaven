shader_type spatial;
render_mode cull_disabled,unshaded;
uniform vec4 cotton:source_color;
uniform float wave;
uniform float style;
uniform float clock;
uniform vec3 elbow;
uniform vec3 wrist;
uniform vec3 head;
varying vec3 face;
varying float softness;
mat2 arc(float a) {
    return mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
}
void vertex(){
    float rate=style<.5?5.626:(style<1.5?7.51:(style<2.5?4.18:2.87));
    float phase=clock*rate+style*1.7;
    float swing=(.315*sin(phase)+.071*sin(phase*2.03))+.025;
    float flap=.232*sin(phase-1.2);
    if(style>2.5){swing=.12*sin(phase)-.08;flap*=.32;}
    else if(style>1.5){swing*=.36+.64*smoothstep(-.6,.7,sin(phase*.39));flap*=.75;}
    face=(VERTEX-head)*10.;
    if(UV.x<-.5){
        vec3 rel=VERTEX-head;
        float roll=-.075+.061*cos(clock*3.63);
        float nod=.031+(.067+.085*step(2.5,style))*sin(phase*.52-.36);
        float turn=.354+.131*cos(phase*.27-.91);
        rel.xy=arc(roll)*rel.xy;
        rel.yz=arc(nod)*rel.yz;
        rel.xz=arc(turn)*rel.xz;
        NORMAL.xy=arc(roll)*NORMAL.xy;
        NORMAL.yz=arc(nod)*NORMAL.yz;
        NORMAL.xz=arc(turn)*NORMAL.xz;
        VERTEX=head+rel+vec3(.011*sin(clock*3.),.005*cos(phase),0.);
    }
    float reach=smoothstep(.394,.78,wave);
    float angle=mix(-1.01,swing,reach);
    softness=1.;
    if(UV.x>2.5){
        float s=UV.y;
        float a=UV.x-3.;
        float twist=8.0*s-10.7*clock;
        float ridge=5.2*a+twist*.76;
        vec3 pin=wrist+vec3(.012,.088,.061);
        vec3 ribbon=VERTEX-pin;
        ribbon.y+=s*(.117*sin(twist+.4*a)+.045*cos(8.*s-clock*4.6))+.023*s*sin(ridge);
        ribbon.z+=s*(.052*cos(twist*1.46-.4*a)+.042*cos(ridge));
        // Furled in the hand until all five fingers clear the frame.
        vec3 fold=vec3(-.026,.042*a-.189,.022*cos(s*13.+.3*clock))*s;
        ribbon=mix(fold,ribbon,smoothstep(.685,.967,wave));
        pin.xy=wrist.xy+arc(flap)*(pin.xy-wrist.xy);
        pin.xy=elbow.xy+arc(angle)*(pin.xy-elbow.xy);
        ribbon.xy=arc((angle+flap)*(1.-.84*s))*ribbon.xy;
        VERTEX=pin+ribbon;
        softness=.88+.16*cos(twist+.4*a)+.24*sin(ridge);
    }else if(UV.x>.5){
        if(UV.x>1.5){
            VERTEX.xy=wrist.xy+arc(flap)*(VERTEX.xy-wrist.xy);
            NORMAL.xy=arc(flap)*NORMAL.xy;
        }
        VERTEX.xy=elbow.xy+arc(angle)*(VERTEX.xy-elbow.xy);
        NORMAL.xy=arc(angle)*NORMAL.xy;
    }
    if(UV.x>=-.25)VERTEX.z-=(1.-reach)*.27*smoothstep(.144,.324,VERTEX.z);
    vec3 n=normalize((MODEL_MATRIX*vec4(NORMAL,0.)).xyz);
    float high=dot(n,normalize(vec3(-.65,.76,-.33)));
    float light=.764+.337*high+.31*smoothstep(.25,.67,high);
    if(UV.x<-.5)light=mix(light,1.,.27);
    float interior=smoothstep(-.22,.088,VERTEX.z);
    COLOR.rgb*=(vec3(.066,.046,.028)+vec3(.92,.88,.98)*light)*(.62+.38*interior);
    COLOR.rgb+=vec3(.058,.041,.026)*smoothstep(.64,.93,high);
}

float mark(vec2 p, vec2 size){
    return 1.-smoothstep(.79,1.14,length(p/size));
}

vec3 smile(vec3 shade){
    vec2 p=face.xy;
    vec2 cheek=vec2(abs(p.x),p.y);
    vec2 eye=cheek-vec2(.429,-.139);
    float pulse=cos(clock*1.653-2.39);
    float joy=.12+.88*smoothstep(.986,.998,pulse);
    vec3 ink=vec3(.041,.015,.027);
    shade*=mix(vec3(1.),vec3(.732,.615,.71),smoothstep(.09,.51,p.y));
    vec2 blush=(cheek-vec2(.623,-.345))/vec2(.38,.217);
    shade=mix(shade,vec3(1.16,.194,.125),.45*max(0.,1.-dot(blush,blush)));
    // A fine arched eyebrow, an ink upper lid and a warm iris. Close
    // the whole eye to a smiling curve once in a while.
    float bend=eye.x*eye.x*1.46;
    float lid=.101-.811*bend+eye.x*.152;
    float brow=.309-.58*bend-.186*eye.x;
    shade=mix(shade,ink,.86*mark(vec2(eye.x,eye.y-brow),vec2(.214,.027)));
    float opening=max(.024,.135*(1.-joy));
    vec2 sliver=vec2(eye.x,eye.y-lid+opening-.029-bend*.39);
    float white=mark(sliver,vec2(.181,opening+.011));
    shade=mix(shade,vec3(1.04,.935,.862),white);
    vec2 iris=p-vec2(sign(p.x)*.424-.046,-.132);
    shade=mix(shade,mix(ink,vec3(.255,.08,.033),smoothstep(.0,.144,-iris.y)),white*mark(iris,vec2(.102,.155)));
    shade=mix(shade,vec3(.99,.97,.88),white*mark(iris-vec2(-.036,.045),vec2(.031,.037)));
    shade=mix(shade,ink,mark(vec2(eye.x-.016,eye.y-lid),vec2(.215,.038)));
    shade=mix(shade,vec3(.543,.148,.084),.73*mark(p-vec2(.013,-.386),vec2(.031,.026)));
    float lip=-.613+.012*sin(clock*2.73);
    float mid=p.y-lip-1.38*p.x*p.x;
    float open=.061+.028*cos(1.081+clock*4.38);
    shade=mix(shade,vec3(.236,.033,.023),mark(vec2(p.x,mid),vec2(.227,open)));
    return mix(shade,vec3(.922,.238,.198),mark(vec2(p.x,mid+open*.45),vec2(.131,open*.45)));
}
void fragment(){
    vec3 rgb=COLOR.rgb;
    if(abs(UV.x+1.)<.15&&face.z>.15){
        rgb=smile(rgb);
    }
    if(abs(UV.x+2.)<.15 && face.y>.75 && COLOR.g>.26){
        rgb*=.975+.043*sin(face.y*162.0+face.x*2.);
    }
    if(UV.x>2.5){
        vec2 p=vec2(UV.y,UV.x-3.);
        float rim=min(min(1.-p.x,p.y),1.-p.y);
        float trim=1.-smoothstep(.029,.05,rim);
        trim+=.89*(1.-smoothstep(.006,.016,abs(rim-.078)));
        rgb=mix(cotton.rgb,vec3(1.43,.954,.504),trim)*softness;
    }
    ALBEDO=rgb*(.58+.52*wave);
}
