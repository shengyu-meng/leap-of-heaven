shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, fog_disabled;
uniform vec4 storm;
uniform vec3 rider;
varying float wet;
varying float light;
void vertex(){
    vec3 anchor=MODEL_MATRIX[3].xyz;
    vec4 seed=INSTANCE_CUSTOM;
    float d=distance(CAMERA_POSITION_WORLD,anchor);
    float lee=(1.-smoothstep(3.6,13.,distance(rider,anchor)))*storm.w;
    float rain=storm.y*(1.-.94*lee);
    float period=.51+.72*seed.w;
    float life=fract(seed.x+storm.x/period)*period-.102;
    float phase=life/.257;
    float r=(.044+.053*seed.y)*clamp(d*.06,1.,1.64);
    float brightness=1.-smoothstep(24.,55.,d);
    brightness*=smoothstep(.0,.144,rain-.79*seed.z);
    brightness*=.56+.44*rain;
    float arc=6.283*seed.y+floor(seed.x+storm.x/period)*2.39;
    vec3 n=MODEL_MATRIX[1].xyz;
    vec3 pos=anchor+.012*n;
    if(VERTEX.z<1.5){
        // A capillary wave flattens into the plane of the wet roof.
        float outer=VERTEX.z;
        vec2 lip=VERTEX.xy;
        float bend=.52+.48*sin(4.74*lip.x+6.7*lip.y+arc);
        vec3 foot=MODEL_MATRIX[0].xyz*lip.x+MODEL_MATRIX[2].xyz*lip.y;
        float flare=sin(clamp(phase*1.61,0.,1.)*3.14159);
        pos+=foot*r*(.174+phase*1.78+.29*outer+.16*bend);
        pos+=n*r*outer*flare*(.36+.96*bend);
        brightness*=smoothstep(0.,.06,phase)*(1.-smoothstep(.26,1.,phase))*.492;
    }else{
        float k=VERTEX.z-3.;
        vec3 view=normalize(CAMERA_POSITION_WORLD-anchor);
        vec3 wind=vec3(.153,-1.,.047);
        vec3 path=wind;
        if(k<0.){
            pos+=life*wind*12.3;
            brightness*=.59*smoothstep(-.102,-.047,life)*(1.-step(.0,life));
        }else{
            float phi=arc+2.39*k;
            float top=.98+.77*fract(seed.y+k*.582);
            vec3 impulse=vec3(cos(phi)*.87+.37,top,sin(phi)*.87)+n*.196;
            path=impulse-vec3(.0,life*9.81,.0);
            pos+=life*(impulse-vec3(0.,life*4.905,0.));
            brightness*=smoothstep(.0,.025,life)*(1.-smoothstep(.14*top,.218*top,life));
            brightness*=smoothstep(-.022,.027,dot(pos-anchor,n));
        }
        vec3 right=normalize(cross(view,path)+vec3(.00001));
        pos+=right*VERTEX.x*(.0051+.0072*seed.z+.00059*d);
        pos+=normalize(path)*VERTEX.y*(k<0.?.231:.015+.00071*d);
    }
    wet=brightness;
    light=seed.y+.19*sin(arc);
    POSITION=wet<.003?vec4(2.,2.,2.,1.):PROJECTION_MATRIX*VIEW_MATRIX*vec4(pos,1.);
}
void fragment(){
    ALBEDO=mix(vec3(1.53,1.67,1.74),vec3(.65,1.11,1.63),storm.z)*(.5+.41*light);
    ALPHA=wet;
}
