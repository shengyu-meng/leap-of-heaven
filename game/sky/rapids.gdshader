shader_type spatial;
uniform float passing=1.;
render_mode unshaded, depth_draw_never, cull_disabled, fog_disabled;
uniform float clock;
uniform float storm;
uniform float night;
varying float density;
varying vec3 ink;
void vertex(){
    vec4 key=INSTANCE_CUSTOM;
    vec3 p=MODEL_MATRIX[3].xyz;
    float t=clock*(.56+key.y*.75);
    float u=fract(key.x+t);
    float a=key.w*6.283;
    float h=4.*u*(1.-u);
    bool wet=key.z<.62;
    float radius=wet?.103+.137*key.y:.86+key.y*2.64;
    p.xz+=vec2(cos(a),sin(a))*(key.z+u*(wet?3.78:5.76));
    p.y+=wet?h*(.266+3.57*key.y):.44+.69*sin(a)+2.18*u;
    vec4 cam=VIEW_MATRIX*vec4(p,1.);
    float near=smoothstep(0.,3.,-cam.z);
    float far=1.-smoothstep(43.,94.,-cam.z);
    vec2 size=wet?vec2(.76,1.36):vec2(2.22,1.22);
    density=near*far*(wet?.69:.133)*h*(1.-.37*storm);
    ink=mix(vec3(.674,.927,1.),vec3(.268,.449,.677),night);
    cam.xy+=VERTEX.xy*size*radius;
    POSITION=PROJECTION_MATRIX*cam;
}
void fragment(){
    vec2 x=UV*2.-1.;
    float d=dot(x,x);
    ALBEDO=ink;
    ALPHA=density*exp(-4.85*d)*(1.-smoothstep(.63,.97,d));
    ALPHA*=passing;
}
