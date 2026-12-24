shader_type spatial;
render_mode unshaded, depth_draw_never, fog_disabled;
varying vec3 actor;
varying vec2 at;
void vertex(){
    at=VERTEX.xz;
    actor=INSTANCE_CUSTOM.xyz;
}
void fragment(){
    // One shadow under the weight of the body and a smaller mark for
    // each planted foot. The ankle formula matches footfall.gdshader.
    float shade=.27*exp(-9.*dot(at,at));
    shade+=actor.z*.089*exp(-5.6*dot(at,at));
    for(int i=0;i<2;i++){
        float stepTime=fract(actor.x+float(i)*.5);
        float recovery=smoothstep(.54,1.,stepTime);
        float walk=clamp(stepTime/.54,0.,1.);
        float k=float(i)*2.-1.;
        float z=.626*actor.y*(walk-.5-recovery)+k*.033*(1.-actor.y);
        vec2 delta=(at-vec2(.088*k,z-.041))*vec2(10.1,5.4);
        shade+=.46*exp(-dot(delta,delta))*(1.-actor.y*sin(3.141592*recovery));
    }
    ALBEDO=vec3(.009,.014,.029);
    ALPHA=shade;
}
