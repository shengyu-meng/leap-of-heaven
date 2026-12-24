shader_type spatial;
render_mode unshaded, cull_disabled, world_vertex_coords, fog_disabled;
uniform float clock;
uniform float side;
uniform float night;
uniform vec3 rider;
varying float shimmer;
varying float distance_to_eye;
void vertex(){
    shimmer=0.;
    if(UV.x<0.){
        VERTEX.x*=side;
        float h=-UV.x;
        vec3 gap=VERTEX-rider;
        float pressure=(1.-smoothstep(.4,3.7,length(gap.xz)))*(1.-smoothstep(1.,5.,abs(gap.y)));
        float wind=.24*sin(1.53*clock+VERTEX.z*.76)+.11*sin(3.4*clock+VERTEX.x);
        VERTEX.xz+=h*h*vec2(wind+.89*tanh(gap.x*1.5)*pressure,.17+.64*pressure);
        VERTEX.y-=.39*h*h*pressure;
        shimmer=pressure;
    }else if(UV.x>0.){
        VERTEX.x+=UV.x*(.21*sin(clock*1.87-UV.x*2.+VERTEX.z*1.6)+.07*cos(4.6*clock+VERTEX.z*7.));
    }
    distance_to_eye=length(CAMERA_POSITION_WORLD-VERTEX);
}
void fragment(){
    vec3 n=normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
    float glow=abs(dot(n,mat3(VIEW_MATRIX)*normalize(vec3(-.7,.64,-.61))));
    vec3 color=COLOR.rgb*(.48+.68*glow)*mix(vec3(1.22,.91,.74),vec3(.29,.49,.94),night);
    if(UV.x< -1.)color+=vec3(.38,.48,.57)*(.51+shimmer);
    color+=vec3(.13,.29,.43)*shimmer;
    ALBEDO=mix(color,mix(vec3(.52,.36,.31),vec3(.071,.105,.21),night),smoothstep(14.,93.,distance_to_eye));
}
