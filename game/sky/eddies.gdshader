shader_type spatial;
uniform float passing=1.;
render_mode unshaded,depth_draw_never,blend_add,cull_disabled,fog_disabled;
uniform vec4 flight;
uniform vec4 hour;
uniform int world;
uniform float pulse;
uniform float bank;
varying vec3 dye;
varying float energy;
void vertex(){
    vec4 seed=INSTANCE_CUSTOM;
    vec3 p=MODEL_MATRIX[3].xyz;
    float t=hour.x;
    float a=seed.x*6.283185;
    float flutter=sin(a*13.217+t*(1.3+1.74*seed.z));
    float q=cos(t*.88+seed.x*74.);
    float size=seed.w;
    energy=.53+.39*flutter;
    dye=mix(vec3(.38,.694,1.),vec3(1.,.634,.281),seed.y);
    if(world==1){
        float lit=step(0.,bank*p.x)*pulse;
        float leap=fract(t*(.24+.24*seed.y)+seed.z);
        p.x-=sign(p.x)*leap*(.84+1.81*lit);
        p.y+=leap*(1.-leap)*(1.96+7.38*lit);
        size*=.67+1.05*lit;
        dye=mix(vec3(.621,.92,1.28),vec3(1.66,1.27,.63),lit*seed.y);
        energy*=sin(leap*3.14159)*(.69+lit*2.21);
    }else if(world==2){
        float life=fract(t*(.053+.023*seed.y)+seed.z);
        p+=vec3(4.68*q,10.-life*21.,4.62*flutter);
        p.x+=sign(p.x)*pulse*1.73;
        energy*=sin(life*3.14159)*(.47+.83*pulse);
        dye=mix(vec3(.525,.766,1.13),vec3(1.49,.737,.294),pulse);
    }else if(world==3){
        p+=vec3(q*1.98,.41*flutter,1.63*sin(a+t*.41));
        float wake=1.-smoothstep(2.,16.,length(flight.xz-p.xz));
        p.y+=wake*(1.3+flight.w*2.61)*seed.y;
        p.x+=wake*1.67*sign(p.x-flight.x);
        energy*=1.119+2.4*wake;
        dye=mix(vec3(.088,.816,1.64),vec3(1.37,.943,.39),smoothstep(.36,.536,seed.y));
    }else{
        float packet=1.-smoothstep(.6,18.,abs(flight.z-p.z));
        p.xy+=vec2(q,flutter)*.51;
        p.xy+=vec2(cos(a),sin(a))*packet*flight.w*2.9;
        energy*=.913+packet*(.71+flight.w*2.91);
        energy*=hour.z;
        dye=mix(vec3(.292,.648,1.475),vec3(1.96,1.151,.36),smoothstep(.71,.89,seed.y));
    }
    float far=length(p-CAMERA_POSITION_WORLD);
    energy*=(1.-smoothstep(42.,102.,far))*smoothstep(.84,4.,far);
    // Expand only the diffraction fringe of very distant points.
    size+=.00391*far;
    vec2 arm=VERTEX.xy*size;
    if(world==2)arm.y*=.43;
    vec4 view=VIEW_MATRIX*vec4(p,1.);
    view.xy+=arm;
    POSITION=PROJECTION_MATRIX*view;
}
void fragment(){
    vec2 st=UV*2.-1.;
    float r2=dot(st,st);
    float light=2.31*exp(-r2*21.)+.219*exp(-r2*3.54);
    if(world==4)light+=.164*exp(-21.*min(abs(st.x),abs(st.y))-r2*3.);
    ALBEDO=dye*light;
    ALPHA=min(1.,energy)*(1.-smoothstep(.49,1.,r2));
    ALPHA*=passing;
}
