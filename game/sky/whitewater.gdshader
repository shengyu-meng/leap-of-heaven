shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,fog_disabled;
#include "res://sky/watercourse.gdshaderinc"
uniform float passing=1.;
uniform float clock;
uniform float dusk;
varying float alpha;
varying float flash;

void vertex(){
    vec4 key=INSTANCE_CUSTOM;
    float height=key.a*120.;
    float tmax=travel(height);
    float u=fract(clock/tmax+key.x);
    float t=u*tmax;
    float v=v_start()+9.81*t;
    float y=t*(v_start()+4.905*t);
    float spread=(key.y-.5)*.47;
    float arc=(path.z==1.?sin(u*3.14159):u);
    float run=path.x/tmax;
    vec3 pos=vec3(spread*arc*tmax,-y,run*t+arc*(key.z-.35)*1.51);
    float radius=(.008+.026*key.z)*min(1.,.41+u*3.2);
    float tail=min(.15,.024+.0046*v)*(.62+key.z);
    vec3 velocity=vec3(spread,-v,run);
    if(path.w>1.5){
        // The ridge splits the stream. Spindrift leaves the tile along
        // either face, rises, then lands back on the downslope.
        float up=1.05+3.96*key.z;
        float outwards=(key.y<.5?-1.:1.)*(.36+2.9*abs(2.*key.y-1.));
        float life=(up+abs(outwards)*.69)/4.905;
        u=fract(clock/life+key.x);
        t=u*life;
        velocity=vec3(1.471*sin(key.x*43.2),up-9.81*t,outwards);
        pos=t*(velocity+vec3(0.,4.905*t,0.));
        radius=.015+.036*key.z;
        tail=.061+.058*key.y;
    }
    vec3 axis=normalize(velocity);
    vec3 tangent=normalize(cross(axis,vec3(0.,0.,1.)));
    vec3 q=pos+VERTEX.y*axis*tail+radius*(VERTEX.x*tangent+VERTEX.z*cross(axis,tangent));
    float d=distance(CAMERA_POSITION_WORLD,(MODEL_MATRIX*vec4(pos,1.)).xyz);
    alpha=smoothstep(.56,1.61,d)*(1.-smoothstep(32.,83.,d))*(1.-smoothstep(.84,1.,u));
    alpha*=smoothstep(.0,.046,u)*(.44+.48*key.z);
    flash=.91+.314*sin(33.*t+key.y*9.);
    POSITION=alpha<.01?vec4(2.,2.,2.,1.):PROJECTION_MATRIX*VIEW_MATRIX*MODEL_MATRIX*vec4(q,1.);
}
void fragment(){
    ALBEDO=mix(vec3(1.24,1.61,1.67),vec3(.42,.77,1.12),dusk)*flash;
    ALPHA=alpha*passing;
}
