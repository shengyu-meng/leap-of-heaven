shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, world_vertex_coords;
uniform float clock;
uniform float side;
uniform float dusk;
uniform vec3 wing;
varying vec2 fire;
void vertex(){
    float seed=INSTANCE_CUSTOM.x;
    float phi=6.283*seed;
    vec3 p=MODEL_MATRIX[3].xyz;
    vec3 centre=p;
    centre.x=side*p.x+.861*sin(phi+.401*clock);
    centre.y+=1.76*sin(phi*3.39+.34*clock)+.28*cos(.79*clock+phi);
    float d=length(centre-wing);
    float wake=1.-smoothstep(.84,3.84,d);
    float turn=tanh((centre.x-wing.x)*1.76);
    centre.x+=turn*1.48*wake;
    centre.y+=(.48+1.31*(1.-turn*turn))*wake;
    vec3 arm=CAMERA_POSITION_WORLD-wing;
    float along=clamp(dot(centre-wing,arm)/max(.1,dot(arm,arm)),0.,1.);
    float gap=length(centre-wing-arm*along);
    float keep=smoothstep(.45,1.42,gap)*smoothstep(.67,1.3,length(centre-CAMERA_POSITION_WORLD));
    keep*=1.-smoothstep(85.,112.,length(centre-CAMERA_POSITION_WORLD));
    vec3 offset=VERTEX-p;
    float angle=.12*sin(clock*1.24+phi);
    offset.xy=mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle)))*offset.xy;
    VERTEX=centre+offset*keep;
    fire=vec2(seed,1.-smoothstep(1.06,5.5,d));
}
void fragment(){
    float rib=1.-.29*smoothstep(.38,.497,abs(fract(UV.x*12.)-.5));
    float bamboo=1.-.17*smoothstep(.444,.499,abs(fract(UV.y*7.)-.5));
    float flame=exp(-12.4*(UV.y-.31)*(UV.y-.31));
    vec3 silk=mix(vec3(.94,.075,.012),vec3(.92,.324,.046),smoothstep(.32,.87,fire.x));
    float glow=fire.y*(.91+.09*sin((fire.x*46.7+clock*1.24)*3.17));
    silk=mix(silk,vec3(2.57,1.16,.213),flame*(.31+.54*glow));
    vec3 c=silk*rib*bamboo*(1.+.44*glow)*(.74+.16*dusk);
    if(UV.y<.28)c=UV.y<.095?vec3(4.,1.58,.39)*(1.+.44*glow):vec3(.227,.039,.009);
    ALBEDO=c;
}
