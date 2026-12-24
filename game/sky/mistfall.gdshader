shader_type spatial;
uniform float passing=1.;
render_mode unshaded,cull_disabled,depth_draw_never,blend_add;
uniform float clock;
uniform float dusk;
uniform sampler3D air : filter_linear,repeat_enable;
instance uniform int kind;
varying vec3 pos;
void vertex(){
    pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
    float s=UV.x;
    float h=UV.y;
    float dist=length(CAMERA_POSITION_WORLD-pos);
    vec3 dye=vec3(1.28,.772,.29);
    float alpha=.136*pow(max(0.,sin(3.141593*s)),3.)*exp(-13.*abs(h-.5))*(.56+.43*sin(clock*1.47));
    if(kind!=1){
        float plume=texture(air,(pos*vec3(.46,.71,.5)-vec3(clock*.54,.91*clock,.062*clock))/64.).r;
        float wisp=texture(air,(pos*1.35-vec3(clock,clock*1.45,.0)+.92*plume)/64.).r;
        dye=vec3(.514,.748,.921);
        float edge=pow(max(0.,1.-length((UV-.5)*2.)),1.42);
        alpha=edge*smoothstep(.21,.91,.73*plume+.61*wisp)*(kind==2?.43:.29);
    }
    ALBEDO=dye*mix(vec3(1.),vec3(.32,.52,.78),dusk);
    ALPHA=alpha*(1.-smoothstep(88.,182.,dist));
    ALPHA*=passing;
}
