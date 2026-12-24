shader_type canvas_item;
render_mode unshaded;
uniform float ease;
uniform float night;
uniform float clock;
float h(vec2 p){
    p=fract(p*vec2(0.1031,0.11369));
    p+=dot(p,p.yx+19.19);
    return fract(p.x*p.y*3.121);
}
float n(vec2 p){
    vec2 f=fract(p), a=floor(p);
    f=f*f*(3.-2.*f);
    return mix(mix(h(a),h(a+vec2(1.,0.)),f.x),mix(h(a+vec2(0.,1.)),h(a+1.),f.x),f.y);
}
void fragment(){
    vec2 pos=UV*vec2(2.35,1.58)+vec2(.15,-.496)*clock;
    float f=n(pos)*.52+n(pos*2.47)*.27+n(pos*5.66)*.13+n(pos*13.)*.059+n(pos*29.5)*.021;
    vec2 q=UV-vec2(.405,.418);
    float edge=.34*length(q*vec2(1.4,1.))-.36*f+.08;
    float alpha=smoothstep(.005,.91,ease*1.66-edge-.32);
    vec3 c=mix(vec3(1.,.953,.863),vec3(.73,.838,.944),night*.83);
    c+=vec3(.17,.1,.043)*(f-.4)+vec3(.12,.1,.069)*exp(-8.*dot(q,q));
    COLOR=vec4(c,alpha);
}
