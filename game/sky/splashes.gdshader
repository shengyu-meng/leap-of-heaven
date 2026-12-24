shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,fog_disabled;
uniform vec4 pressure_track[24];
uniform float clock;
uniform float plane_height;
uniform float dusk;
uniform bool spray;
varying float wet;
varying float flash;
varying vec2 billow;

float hash2(vec2 p){
    vec3 h=fract(p.xyx*vec3(.1031,.1030,.0973));
    h+=dot(h,h.yzx+33.33);
    return fract((h.x+h.y)*h.z);
}
float eddy(vec2 p){
    vec2 i=floor(p),f=fract(p);
    f=f*f*(3.-2.*f);
    return mix(mix(hash2(i),hash2(i+vec2(1.,0.)),f.x),
        mix(hash2(i+vec2(0.,1.)),hash2(i+1.),f.x),f.y);
}


// Search by birth time, not the current velocity. When Q is released or
// the player turns, the drops in flight continue along their own arcs.
vec4 history(float seconds,out float expansion){
    float target=clock-seconds;
    int lo=0;
    int hi=23;
    for(int i=0;i<5;i++){
        int k=(lo+hi)/2;
        if(pressure_track[k].z>target)lo=k;
        else hi=k;
    }
    vec4 a=pressure_track[lo],b=pressure_track[hi];
    float slope=clamp((b.x-a.x)/max(.16,b.y-a.y),-1.5,1.5);
    expansion=sqrt(1.+slope*slope);
    return mix(a,b,clamp((a.z-target)/max(.00001,a.z-b.z),0.,1.));
}

void vertex(){
    vec4 seed=INSTANCE_CUSTOM;
    float life=spray?fract(seed.x+clock*(.91+.19*seed.z))*.66:UV.x*.84;
    float expansion;
    vec4 at=history(life,expansion);
    float side=spray?(INSTANCE_ID%2==0?-1.:1.):VERTEX.x;
    float pressure=at.w;
    vec3 pos=vec3(at.x,plane_height+.016,at.y);
    float crest=(1.08+2.65*life+.41*sqrt(life))*expansion;
    // Sweep the same groups of bubbles into both the lip and the spray.
    // Travel coordinates stay fixed on the water as the player turns.
    billow=vec2(at.y+33.8*side,life);
    float swell=eddy(vec2(billow.x*1.39+.56*life,clock*.47+side));
    float lace=eddy(vec2(billow.x*4.1-.87*life,clock*.86));
    float burst=.14+.54*swell+.32*lace;
    if(spray){
        float up=(.42+1.07*seed.y+.36*burst)*(.55+.49*pressure);
        float speed=(1.54+1.61*seed.z)*expansion;
        float phase=life*9.81/(2.*up);
        float radius=(.005+.012*seed.w*seed.w)*(.67+.49*pressure);
        pos.x+=side*(1.09+.69*fract(seed.y*42.5)+life*speed);
        pos.z+=(seed.w-.5)*.65+life*(.37+seed.y);
        pos.y+=life*(up-4.905*life);
        vec3 v=normalize(vec3(side*speed,up-9.81*life,.89));
        vec3 u=normalize(vec3(v.y,-v.x,0.));
        vec3 bead=VERTEX.x*u+VERTEX.z*cross(u,v)+VERTEX.y*v*(1.25+2.04*seed.z);
        wet=.44*smoothstep(.5,.85,seed.w)*pressure*smoothstep(.0,.08,phase)*(1.-smoothstep(.9,1.,phase))*(.26+.87*burst);
        flash=.38+.46*seed.z*seed.z+.25*swell;
        pos+=radius*bead;
    }else{
        float k=UV.y;
        float curve=smoothstep(0.,.152,life)*(1.-smoothstep(.22,1.21,life));
        // Initially a thin sheet. It curls out, perforates, then collapses
        // into the reflected wave. Its rim is never a row of toothing.
        float spread=k*(.34+.36*life+.1*lace);
        pos.x+=side*(crest-.48+spread+.33*(swell-.5)-.091*sin(k*5.16));
        pos.y+=curve*pressure*(.012+.068*burst*burst)*sin(k*2.72);
        wet=pressure*curve*(.028+.056*burst);
        flash=.43+.47*k+.41*burst;
    }
    wet*=(1.-.38*dusk)*(1.-smoothstep(12.,25.,length(pos-CAMERA_POSITION_WORLD)));
    POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(pos,1.);
}

void fragment(){
    float froth=1.;
    if(!spray){
        vec2 p=vec2(billow.x*6.,UV.y*3.1-billow.y*6.);
        float holes=eddy(p+vec2(.52*clock,-clock));
        float fizz=eddy(p*3.41+vec2(1.93*holes,-.61*clock));
        float micro=eddy(p*9.3+vec2(4.22*fizz,5.1*holes));
        float air=.39*holes+.35*fizz+.26*micro;
        froth=smoothstep(.19+.29*UV.y,.72,air);
        froth*=1.-smoothstep(.55+.31*fizz,1.,UV.y);
        froth*=smoothstep(.0,.23,UV.y);
    }
    ALBEDO=mix(vec3(1.18,1.58,1.83),vec3(.74,1.22,1.70),dusk)*flash;
    ALPHA=wet*froth;
}
