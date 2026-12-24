shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform float clock;
uniform float dusk;
uniform float response;
uniform float base;
uniform float veil;
uniform float call;
uniform sampler2D inlay : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D carved : filter_linear_mipmap;
instance uniform int part=0;
varying vec4 pigment;
varying vec3 body;
varying vec3 place;
vec3 fine(vec3 c,float t){
    float f=1.-step(1.,c.y)+step(4.,c.y);
    float a=t*(1.93-.48*f)-c.x*4.49+fract(c.y)*1.64+c.z*.42;
    float m=mix(.262,1.,f)*c.x*c.x;
    return m*vec3(.416*sin(.94*a),.53*sin(a)+.246*cos(a*1.46)+response*sin(a*.743)*.155,.318*cos(.72*a));
}
void vertex(){
    pigment=CUSTOM0;
    if(part==1){
        vec3 info=CUSTOM1.xyz;
        VERTEX+=fine(info,clock)-fine(info,base);
        float curling=smoothstep(.42,1.,info.x);
        float lift=1.-smoothstep(2.92,3.24,length(MODEL_MATRIX[1].xyz));
        VERTEX+=curling*lift*vec3(.14*info.z,1.12,-.29);
        VERTEX.x-=call*info.z*info.x*info.x*.85;
    }
    body=VERTEX;
    place=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
    if(pigment.a<.17)discard;
    if(veil>0. && fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711,.00583))))<veil)discard;
    vec3 c=max(vec3(0.),pigment.rgb);
    vec3 normal=normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
    normal*=sign(dot(VIEW,normal));
    vec3 sun=normalize(mat3(VIEW_MATRIX)*vec3(-.276,.36,-.85));
    float fres=pow(1.-clamp(abs(dot(normal,VIEW)),0.,1.),2.6);
    vec3 ivory=mix(vec3(1.,.592,.294),vec3(.22,.761,.98),dusk);
    if(part==2){
        vec3 detail=texture(inlay,UV).rgb;
        vec3 emboss=texture(carved,UV).xyz*2.-1.;
        vec3 dp1=dFdx(VERTEX),dp2=dFdy(VERTEX);
        vec2 uv1=dFdx(UV),uv2=dFdy(UV);
        vec3 tangent=cross(dp2,normal)*uv1.x+cross(normal,dp1)*uv2.x;
        vec3 binormal=cross(dp2,normal)*uv1.y+cross(normal,dp1)*uv2.y;
        float factor=inversesqrt(max(.00000001,max(dot(tangent,tangent),dot(binormal,binormal))));
        normal=normalize(normal+factor*(emboss.x*tangent+emboss.y*binormal)*.68);
        c*=.865+.29*smoothstep(.05,.74,dot(detail,vec3(.3,.52,.18)));
        c+=vec3(.137,.192,.25)*(.41+.59*max(0.,normal.y));
    }
    float spec=pow(max(0.,dot(normal,normalize(VIEW+sun))),19.);
    float warm=smoothstep(-.53,.69,dot(normal,sun));
    c*=mix(vec3(.952,.993,1.028),vec3(.21,.36,.677),dusk);
    c+=ivory*spec*(.17+.09*response);
    c+=fres*mix(vec3(.094,.147,.216),ivory*.462,warm);
    float distance_to_eye=length(CAMERA_POSITION_WORLD-place);
    vec3 vapour=vec3(.344,.294,.365)*mix(vec3(1.),vec3(.13,.2,.4),dusk);
    ALBEDO=mix(c,vapour,1.-exp(-.0041*distance_to_eye));
}
