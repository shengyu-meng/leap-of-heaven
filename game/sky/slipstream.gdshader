shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, blend_mix;
uniform float clock;
uniform float night;
void fragment(){
    float t=UV.y;
    float x=UV.x;
    float phi=clock*5.-t*13.+UV2.y*3.7;
    float ripples=sin(9.*x+phi+.82*sin(4.*x+phi*.78));
    float fog=exp(-4.5*x*x)*(.61+.39*ripples);
    float thread=exp(-157.*pow(abs(x-.32*sin(phi*.64)*t),2.));
    float spray=pow(.5+.5*sin(14.*x-phi*1.3+sin(x*7.+phi)),7.);
    float plume=(.74+.26*sin(phi*1.4+x*4.))*(.22*fog+.105*thread+.095*spray*exp(-3.8*x*x));
    ALBEDO=mix(vec3(.92,1.09,1.19),vec3(.45,.76,1.19),night)+vec3(.29,.24,.17)*thread;
    ALPHA=UV2.x*plume*(1.-smoothstep(.05,.97,t))*smoothstep(.0,.1,t);
}
