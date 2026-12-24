shader_type spatial;
render_mode unshaded,depth_draw_never,cull_disabled,fog_disabled;
#include "res://sky/watercourse.gdshaderinc"
uniform float passing=1.;
uniform float clock;
uniform float dusk;
uniform sampler3D air : filter_linear,repeat_enable;
instance uniform vec2 extent;
instance uniform vec2 bed;
varying vec3 world;
varying vec3 domain;
float gust(vec3 p){return texture(air,p/64.).r;}
void vertex(){
    float s=UV.x, v=UV.y;
    float fall=extent.y*v*(.28+.72*v);
    float f=fall/extent.y;
    float t=travel(fall);
    float a=advance(f,t,travel(extent.y));
    float phase=MODEL_MATRIX[3].x*.779+MODEL_MATRIX[3].z*.17;
    float x=(s-.5)*extent.x;
    float born=t-clock;
    float split=sin(3.31*x+phase)*.41+sin(5.76*x-.4*phase)*.24+.153*sin(13.8*x+phase);
    float ribbon=sin(8.51*x+5.74*born)*.42+.35*cos(3.84*x-3.21*born+phase);
    float fan=path.z==1.?sin(3.14159*a):a;
    float wobble=path.z==2.?0.:fan;
    float layer=path.w;
    float twist=(.055+wobble*.43)*(split+.525*ribbon)+wobble*layer*(.43+.22*ribbon);
    float ripple=.103*sin(3.4*t+phase+.98*clock)+.064*sin(11.8*t+phase+clock*3.3);
    vec3 p=vec3(x+(s-.5)*f*path.y,extent.y*.5-fall,a*path.x);
    if(path.z==2.){
        // A thin film tumbles over the ribs of the two pitched roofs.
        float contact=smoothstep(.013,.086,f)*(1.-smoothstep(.85,.924,f));
        p.y+=contact*(.086-bed.x-bed.y*f)+.01*cos(11.23*x)+.015*ribbon;
    }else{
        p.x+=wobble*(.134*ribbon+ripple+.073*layer*split);
        p.z+=twist*mix(.97,.35,step(2.5,path.z));
    }
    world=(MODEL_MATRIX*vec4(p,1.)).xyz;
    domain=vec3(s,t,f);
    POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(world,1.);
}
void fragment(){
    float s=domain.x,t=domain.y,f=domain.z;
    float x=(s-.5)*extent.x;
    float layer=path.w;
    float phase=MODEL_MATRIX[3].x*.779+MODEL_MATRIX[3].z*.17+layer*4.5;
    float born=t-clock;
    // Advection in emission time lets the foam accelerate with gravity.
    // The calm folds are metres across and the fine aeration is filtered
    // out in the distance. The broken edges have their own moving phase.
    float wide=gust(vec3(1.28*x+.26*phase,1.89*born,phase));
    float toss=smoothstep(.078,1.04,t)*(1.-step(1.5,path.z));
    float curl=gust(vec3(1.98*x+.14*phase,6.71*born,2.13*t+phase));
    float p=x+.287*(wide-.5)+.038*sin(4.6*born+phase+3.7*x)+toss*(curl-.5)*.307;
    float core=gust(vec3(4.55*p+phase,born*4.73,20.36));
    float filaments=gust(vec3(11.83*p+wide,10.77*born+core,phase));
    float foam=gust(vec3(21.4*p+core,19.4*born+.77*wide,phase+3.27));
    float droplets=gust(vec3(46.1*p+.64*filaments,39.3*born+.71*core,phase+7.44));
    float d=distance(CAMERA_POSITION_WORLD,world);
    float fine=1.-smoothstep(18.,58.,d);
    float tangle=.38*core+.35*filaments+.27*wide;
    float thread=.34*filaments+.44*foam+.22*droplets;
    float band=.52+.18*sin(phase+6.38*p)+.139*sin(phase*.71+10.36*p)+.084*cos(21.71*p);
    float wall=smoothstep(-.018,.142,min(s,1.-s)+.23*(wide-.5)+.118*(filaments-.5)-.036+.14*toss*(curl-.5));
    float gaps=gust(vec3(1.96*x+phase,1.78*born,27.29));
    float coverage=.42*band+.39*tangle+.19*thread+.34*(gaps-.5);
    float edge=smoothstep(.323,.62,coverage+.24*toss*(curl-.55));
    float broken=smoothstep(.13,.79,t);
    float fresh=1.-smoothstep(.0,.18,t);
    float base=smoothstep(.85,1.,f);
    float aeration=mix(.21,.68,broken)+.14*base;
    float bubbles=smoothstep(.21,.714,mix(tangle,thread,.53+.34*fine));
    float stripe=pow(.5+.5*sin(32.74*p+.34*phase+4.29*wide+2.8*core),6.);
    vec3 back=mix(vec3(.037,.181,.195),vec3(.25,.49,.53),tangle);
    vec3 pearl=mix(vec3(.43,.68,.718),vec3(.948,1.031,1.06),bubbles);
    float fold=clamp(.43*(tangle+thread-.72)+aeration+.19*stripe,0.,1.);
    float light=mix(.8,1.15,wide)*mix(1.,.65+.62*curl,toss);
    vec3 colour=mix(back,pearl,fold)*light;
    colour+=vec3(.34,.47,.51)*(.46+fresh)*stripe*fine;
    // Pockets repeatedly break out behind the surface as the current
    // gathers speed, with a short bright lip and an undercut shadow.
    float roll=smoothstep(.41,.72,thread+.256*(curl-.5));
    float lip=smoothstep(.21,.61,curl+.24*filaments-.15);
    colour+=toss*roll*vec3(.24,.26,.263)*(2.*lip-.83);
    float alpha=(.32+.51*broken)*(.62+.38*thread)*edge;
    if(path.z==0. && layer==0.){
        // Foam caught in the lip accelerates with each sheet. A distinct
        // leading glint and a cooler indentation make its motion readable
        // even with a bright cloud deck behind the near waterfall.
        float close=1.-smoothstep(21.,42.,d);
        float speed=1.85+9.81*t;
        float focus=1.-smoothstep(.009,.032,fwidth(t));
        vec3 run=vec3(11.4*p+1.72*core,52.8*born+1.93*wide,phase+.73*t);
        float crest=gust(run);
        float grain=gust(run*1.75+vec3(1.35*wide,1.9*filaments,.22*clock));
        float lump=.64*(crest-.5)+.36*(grain-.5)+.16*(wide-.5);
        float cells=smoothstep(-.14,.137,lump);
        float foldLight=(.21+.36*close)*focus*smoothstep(2.,9.,speed);
        colour*=1.+foldLight*(cells-.59);
        colour+=vec3(.172,.201,.23)*smoothstep(.067,.196,lump)*focus;
        // Roll the white crest into the sky without clipping it to paper.
        colour/=1.+.69*max(0.,max(colour.g,colour.b)-.818);
        alpha+=close*(.27+.14*broken)*(.47+.53*cells)*smoothstep(.16,.58,coverage);
    }
    if(layer!=0.){
        alpha*=smoothstep(.393,.719,coverage)*.57*broken;
        colour=mix(colour,pearl,.69);
    }
    if(path.z==2.){
        colour=mix(back,pearl,.67*bubbles+.22);
        alpha=(.18+.55*edge)*(.29+.71*thread)+.38*fresh;
    }
    if(path.z==3.){
        alpha*=smoothstep(.28,.63,coverage)*.73;
        colour=mix(colour,pearl,.46);
    }
    if(path.z==1.){
        alpha+=.32*base;
        colour=mix(colour,pearl,base);
    }else if(path.z!=2.){
        alpha*=1.-smoothstep(.949,1.014,f);
    }
    float mist=smoothstep(.76,2.3,d)*(1.-smoothstep(103.,181.,d));
    ALBEDO=colour*mix(vec3(1.),vec3(.47,.59,.8),dusk);
    ALPHA=clamp(alpha*wall*mist*passing,0.,.94);
}
