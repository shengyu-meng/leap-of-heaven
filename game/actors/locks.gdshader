shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform float clock;
uniform float air;
uniform vec4 draft;
uniform float dusk;
void vertex(){
    float drift=UV.x*UV.x*min(1.,3./UV.y);
    float phase=clock*2.67+VERTEX.x*19.-UV.x*2.6;
    VERTEX.x+=drift*(.11*draft.x+(.003+.006*air)*(sin(phase)+.32*sin(phase*2.73)));
    VERTEX.y+=drift*(.06*draft.y+.004*air*cos(phase));
}
void fragment(){
    // Filter strand-scale detail, leaving the lock's larger highlight
    // intact in a distant pose. Tangents move with the head, not the view.
    float x=UV2.x+.094*sin(3.94*UV.x+UV2.y);
    float phase=x*UV.y*4.84+UV2.y;
    float filterWidth=fwidth(phase);
    float strand=(.079*cos(phase)+.041*sin(1.91*phase))*(1.-smoothstep(.71,3.3,filterWidth));
    strand+=.074*sin(3.252*phase+1.62*x)*(1.-smoothstep(.32,1.04,filterWidth));
    float arc=UV.x+.019*sin(.43*UV2.y)+.029*x+.022*x*x;
    vec3 n=normalize(NORMAL);
    vec3 sun=mat3(VIEW_MATRIX)*normalize(vec3(-3.36,2.31,-5.2));
    float sheen=abs(dot(n,sun));
    float rim=exp(-116.*pow(abs(arc-.32),2.))*(.19+.81*sheen);
    float fres=pow(1.-clamp(abs(dot(n,VIEW)),0.,1.),3.);
    vec3 bronze=mix(vec3(.066,.039,.023),vec3(.015,.031,.072),dusk);
    vec3 deep=COLOR.rgb*vec3(.71,1.063,1.207)*mix(vec3(1.),vec3(.46,.53,.79),dusk);
    ALBEDO=(deep*(.761+.282*sheen)+bronze*(.68*rim+.37*fres))*(1.+strand+.032*cos(.367*phase));
}
