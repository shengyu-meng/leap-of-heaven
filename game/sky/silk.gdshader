shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, blend_mix;
uniform float clock;
uniform float night;
void fragment(){
    float t=UV.y;
    float phase=clock*4.3-t*12.;
    float x=UV.x+.18*t*sin(phase*1.73);
    float edge=abs(x);
    float core=exp(-90.*x*x);
    float curl=x-(.26+.21*sin(phase))*smoothstep(.0,.29,t);
    float spray=exp(-105.*curl*curl)*(.7+.3*cos(phase*2.1));
    float gauze=exp(-3.7*x*x)*(.76+.24*sin(x*9.+phase));
    float foam=core+.62*spray;
    float ripple=.5+.5*sin(phase*2.4+sin(phase*4.+x*7.)+x*5.);
    float fringe=smoothstep(.23,.87,t);
    foam*=mix(1.,.12+.46*ripple,fringe);
    vec3 mist=mix(vec3(.12,.38,.5),vec3(.23,.58,.85),night);
    vec3 pearl=mix(vec3(1.41,1.28,.99),vec3(.85,1.43,1.85),night);
    ALBEDO=mix(mist,pearl,smoothstep(.05,.72,foam))*(1.+.26*UV2.y);
    ALPHA=UV2.x*min(1.,.29*gauze+.83*foam)*(1.-smoothstep(.13,.91,t))*(1.-smoothstep(.78,1.,edge));
}
