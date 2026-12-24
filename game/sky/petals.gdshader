shader_type spatial;
uniform float passing=1.;
render_mode unshaded,cull_disabled,depth_draw_never,fog_disabled;
uniform float clock;
uniform float pool;
uniform vec4 rider;
uniform vec3 strength;
varying vec3 colour;
varying float opacity;

void vertex(){
    vec4 seed=INSTANCE_CUSTOM;
    vec3 p=MODEL_MATRIX[3].xyz;
    if(INSTANCE_ID<193&&rider.z < -360.)p.z-=720.;
    float born=fract(seed.x+clock*(.069+.054*seed.y));
    float age=born*6.2831853;
    float a=seed.x*437.;
    float b=seed.y*191.;
    float t=clock*(1.11+seed.y*.51);
    float breeze=sin(1.34*t+a);
    p.x+=1.76*breeze+1.38*cos(1.72*age+b)+.534*sin(.416*clock-.369*p.z);
    p.y+=6.3-born*13.7+.531*cos(1.77*t+b);
    p.z+=1.74*sin(.62*t+a)+2.4*born;
    float landed=1.-smoothstep(-.14,.81,p.y-pool);
    p.y=max(p.y,pool+.036+.022*breeze);
    vec3 d=p-rider.xyz;
    float tail=smoothstep(-1.8,.38,d.z)*(1.-smoothstep(.53,9.86,d.z));
    float close=1.-smoothstep(.2,4.9,length(d.xy));
    float lift=tail*close*(.46+.84*rider.w+.49*strength.z);
    p.x+=lift*(1.72*sign(d.x)+.54*strength.x+.66*breeze);
    p.y+=lift*(1.03+.66*sin(b+age)+strength.y*.47);
    p.z+=lift*.546;
    // A curved, turning surface that sometimes only shows its edge.
    float tilt=sin(b+t*1.46)*1.39+lift*3.15;
    tilt*=1.-landed*(1.-lift);
    float turn=a+t*(.27+seed.x)+.77*sin(1.35*t+b)+lift*3.59;
    vec3 petal=VERTEX;
    petal.xy=mat2(vec2(cos(tilt),sin(tilt)),vec2(-sin(tilt),cos(tilt)))*petal.xy;
    petal.xz=mat2(vec2(cos(turn),sin(turn)),vec2(-sin(turn),cos(turn)))*petal.xz;
    float dist=length(CAMERA_POSITION_WORLD-p);
    float scale=seed.w+smoothstep(8.,32.,dist)*.055;
    opacity=smoothstep(1.17,2.74,dist)*(1.-smoothstep(26.,69.,dist));
    opacity*=smoothstep(.0,.12,born)*(1.-smoothstep(.84,1.,born));
    opacity*=smoothstep(.474,1.237,length(d))*(1.-.72*landed);
    colour=seed.z<.25?vec3(1.66,.212,.394):seed.z<.5?vec3(1.86,.877,.178):
        seed.z<.75?vec3(.944,.501,1.547):vec3(1.81,1.213,1.351);
    colour*=.66+.37*abs(cos(tilt))+.24*UV.y-.13*UV.x;
    POSITION=opacity<.014?vec4(2.,2.,2.,1.):PROJECTION_MATRIX*VIEW_MATRIX*vec4(p+scale*petal,1.);
}
void fragment(){
    ALBEDO=colour;
    ALPHA=opacity;
    ALPHA*=passing;
}
