shader_type spatial;
render_mode unshaded,depth_draw_never,fog_disabled,blend_mix;
uniform float clock;
uniform float pressure;
uniform vec4 wind;
uniform float crest;
uniform float night;
varying float veil;
void vertex(){
    vec4 seed=INSTANCE_CUSTOM;
    float t=fract(seed.x+clock*(1.24+seed.w*.85));
    float a=seed.y*6.28318+wind.y*t*2.1+.13*sin(seed.w*15.+clock);
    float fringe=.18+.39*seed.z+t*(.42+.13*sin(8.*t+a)+.42*crest);
    // Seed around the shoulders, then sweep down the sides, away from the back.
    vec3 p=vec3(fringe*cos(a),.49-2.49*t+.22*seed.z,fringe*sin(a)*.72);
    p+=vec3(.18*sin(a+t*5.),0.,-.46*t*t);
    p.x+=wind.x*t*t*.42;
    float size=(.002+.006*seed.w*seed.w)*(.57+.42*wind.z+crest);
    VERTEX=VERTEX*vec3(size,size*(1.2+3.6*seed.z+wind.w),size)+p;
    veil=pressure*smoothstep(0.,.16,t)*(1.-smoothstep(.39,1.,t))*(.18+.44*seed.w)*(.58+.42*wind.z);
}
void fragment(){
    ALBEDO=mix(vec3(1.65,1.38,1.12),vec3(.72,1.4,1.83),night);
    ALPHA=veil;
}
