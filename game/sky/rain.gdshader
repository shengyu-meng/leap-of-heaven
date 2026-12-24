shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, blend_add;
uniform float clock;
uniform float pouring;
uniform float dusk;
varying vec2 wet;
void vertex(){
    // World-anchored threads travel through a wrapping volume, with
    // rotation and parallax from the actual flight camera.
    vec3 seed=INSTANCE_CUSTOM.rgb;
    float scale=INSTANCE_CUSTOM.a;
    float vertical=(10.4+4.9*seed.y)*clock;
    vec3 p=vec3(39.*seed.x+1.76*clock,23.*seed.y-vertical,
        38.*seed.z+.28*clock);
    vec3 box=vec3(39.,23.,38.);
    vec3 relative=mod(p-CAMERA_POSITION_WORLD,box);
    relative-=vec3(19.5,11.5,37.5);
    p=relative+CAMERA_POSITION_WORLD;
    float t=clamp(length(relative),.01,60.);
    vec3 stream=vec3(.153,-1.,.047);
    float half_width=max(.0046+.003*scale,.00124*t);
    vec3 upright=normalize(cross(stream,relative));
    p+=VERTEX.x*half_width*upright+VERTEX.y*stream*(.176+.528*scale);
    POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(p,1.);
    float soft=smoothstep(.7,3.46,t)*(1.-smoothstep(14.,36.,t));
    soft*=1.-smoothstep(13.7,19.5,abs(relative.x));
    soft*=1.-smoothstep(8.,11.5,abs(relative.y));
    float glint=sin(6.2*clock-53.62*seed.y-3.2*seed.z);
    wet=vec2(.67+.35*glint,soft*pouring*(.126+.11*glint+.042*scale));
}
void fragment(){
    vec2 d=UV*2.-1.;
    ALBEDO=mix(vec3(1.,.78,.587),vec3(.44,.69,1.23),dusk)*wet.x;
    ALPHA=wet.y*max(0.,1.-d.x*d.x)*exp(-2.7*d.y*d.y);
}
