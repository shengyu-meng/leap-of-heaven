shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform float clock;
uniform float dusk;
uniform float veil;
uniform float signal_light;
uniform float air;
uniform vec4 draft;
instance uniform int strand=0;
varying vec4 ink;
void vertex(){
    ink=CUSTOM0;
    if(strand==1){
        float a=clamp((-VERTEX.y+.02)*3.9,0.,1.);
        VERTEX.x+=a*a*(.018*sin(clock*3.6-a*3.)-.04*air);
        VERTEX.xy+=a*a*mix(draft.xy,draft.zw,a)*.52;
        VERTEX.y+=a*a*.079*air;
        VERTEX.z+=a*(.134*air+.024*cos(2.56*clock-3.61*a));
    }
}
void fragment(){
    if(ink.a<.19)discard;
    vec3 c=ink.rgb;
    vec3 moon=vec3(.34,.5,.84);
    c=mix(c,c*moon,dusk);
    if(strand==1)c+=vec3(.76,.205,.06)*signal_light*.22;
    ALBEDO=max(c,vec3(.002));
}
