shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform vec4 cloud; // flight time, current climb, wind effect, game clock
uniform vec3 paper;
varying float opacity;
varying vec3 light;
void vertex(){
    vec4 tether=INSTANCE_CUSTOM;
    vec3 p=MODEL_MATRIX[3].xyz;
    float separation=tether.x-cloud.x;
    float u=fract(tether.y+cloud.w*(.351+.124*tether.w));
    float turn=tether.z*6.2831853+u*2.91;
    float radius=.58+tether.w*(2.39+.86*sin(tether.x*2.6));
    p+=vec3(cos(turn)*radius+1.12*(u-.5),
        cloud.y+(u-.5)*4.48+.14*cos(turn*2.),
        2.53*sin(turn)-1.49*u);
    vec3 wind=p-paper;
    float l=length(wind);
    float push=(1.-smoothstep(.06,1.27,l))*(.53+.74*cloud.z);
    p+=push*vec3(.53*sign(wind.x),wind.y*.31,.25);
    vec3 vertical=normalize(vec3(-.34*sin(turn),1.,cos(turn)*.42));
    vec3 up=normalize(cross(vertical,vec3(0.,0.,1.)));
    float angle=turn+tether.y*20.+cloud.w*1.97;
    vec3 edge=up*cos(angle)+cross(up,vertical)*sin(angle);
    vec3 line=vertical*VERTEX.y+edge*VERTEX.x+cross(edge,vertical)*VERTEX.z;
    p+=line*(.28+.671*tether.w)*clamp(distance(p,CAMERA_POSITION_WORLD)/6.2,.64,1.73);
    float alpha=smoothstep(.01,.21,u)*(1.-smoothstep(.62,.98,u));
    alpha*=smoothstep(-.41,-.067,separation)*(1.-smoothstep(.43,2.8,separation));
    opacity=alpha*(.59+.41*cloud.z)*smoothstep(1.54,2.41,distance(p,CAMERA_POSITION_WORLD));
    light=mix(vec3(.986,.764,.374),vec3(1.58,1.514,1.263),tether.w);
    light*=.727+.5*abs(edge.x);
    POSITION=opacity<.003?vec4(2.,2.,2.,1.):PROJECTION_MATRIX*VIEW_MATRIX*vec4(p,1.);
}
void fragment(){
    ALBEDO=light;
    ALPHA=opacity;
}
