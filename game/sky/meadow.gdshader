shader_type spatial;
render_mode unshaded, cull_disabled,world_vertex_coords;
#include "res://sky/earth.gdshaderinc"
varying vec3 colour;
void vertex(){
    vec3 root=MODEL_MATRIX[3].xyz;
    float far=distance(CAMERA_POSITION_WORLD,root);
    float weight=1.-smoothstep(42.,79.,far);
    float tip=UV.y;
    vec2 p=root.xz;
    float gust=sweep(p);
    float phase=seconds*4.87+p.x*1.68+p.y+2.16*VERTEX.x;
    vec2 delta=p-rider.xz;
    delta.y+=1.46;
    float push=1.-smoothstep(1.06,7.334,length(vec3(delta*vec2(1.,.729),.727*(root.y-rider.y))));
    vec2 swept=vec2(.055+.274*gust+.043*cos(phase),.093*sin(phase*.64)+.114*gust);
    swept+=push*.489*delta*inversesqrt(.33+dot(delta,delta));
    VERTEX.xz+=weight*swept*tip*tip*(.59+INSTANCE_CUSTOM.g+.32*rain);
    VERTEX.y-=(.079*gust+.21*push)*tip*weight;
    VERTEX.y=mix(root.y-.08,VERTEX.y,weight);
    vec3 stem=COLOR.rgb*COLOR.rgb;
    float summer=.5+.5*sin(dot(p,vec2(.142,.126))+sin(p.y*.373));
    if(COLOR.a<.1746)stem*=mix(vec3(.653,.842,.914),vec3(1.54,1.21,1.21),summer);
    else stem*=vec3(1.576,1.314,1.031);
    float back=abs(NORMAL.y);
    vec3 bright=grass_light(root,light_at(root+vec3(0.,.12,0.)),gust);
    colour=stem*bright*(.613+.396*tip+.19*back)*(.769+.47*INSTANCE_CUSTOM.r);
    colour=mix(colour,vec3(.219,.427,.35),smoothstep(24.,104.,far)*.428);
}
void fragment(){
    ALBEDO=colour;
}
