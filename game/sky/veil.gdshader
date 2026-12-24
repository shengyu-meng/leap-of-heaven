shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform sampler3D field : filter_linear, repeat_enable;
uniform float clock;
uniform float dusk;
uniform float pouring;
uniform bool isles;
uniform vec2 passage;
uniform sampler2D guide : hint_depth_texture, filter_nearest, repeat_disable;
varying vec3 p;
varying float height;
void vertex(){
    p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    height=INSTANCE_CUSTOM.x;
    p.x+=.062*height*UV.y*UV.y;
    POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(p,1.);
}
void fragment(){
    vec3 water=p*vec3(3.76,.12,1.56);
    water.y+=clock*2.36;
    water.x-=clock*.329;
    float bend=texture(field,(water*.148+vec3(0.,clock*.079,0.))/64.).r;
    float a=texture(field,(water+vec3(bend*1.96,0.,0.))/64.).r;
    float b=texture(field,(water*3.16+11.)/64.).r;
    float w=.33+.68*a+.26*b;
    float edge=smoothstep(0.,.24,UV.x)*(1.-smoothstep(.65,1.,UV.x));
    float strength=smoothstep(.04,.21,UV.y)*(1.-smoothstep(.69,1.,UV.y));
    float z=-VERTEX.z;
    float depth=texture(guide,SCREEN_UV).r;
    vec4 ray=INV_PROJECTION_MATRIX*vec4(0.,0.,depth,1.);
    float soft=smoothstep(.061,3.,-ray.z/ray.w-z)*smoothstep(1.,7.,z);
    float density=clamp(w*(.57+bend)-.31,0.,1.);
    ALBEDO=mix(vec3(1.,.827,.697),vec3(.29,.384,.686),dusk);
    if(isles){
        float strands=texture(field,vec3(p.x*1.72+clock*.03,p.y*.006+clock*.35,p.z*.011)).r;
        density=clamp(.046+density*.69+pow(strands,3.)*.71,0.,1.);
        float part=abs(p.x-passage.x+2.3*(bend-.5));
        density*=.16+.74*smoothstep(1.8+5.*passage.y,11.+7.*passage.y,part);
        ALBEDO=mix(vec3(.51,.72,.84),vec3(1.,.89,.62),smoothstep(.37,.88,bend));
    }
    ALPHA=soft*edge*strength*pouring*density*(isles?.634:.342);
}
