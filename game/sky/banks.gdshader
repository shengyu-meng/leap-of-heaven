shader_type spatial;
render_mode unshaded,cull_disabled,world_vertex_coords;
#include "res://sky/earth.gdshaderinc"
varying vec3 position;
varying float exposure;
varying float slope;

float grain(vec2 p){
    vec3 v=fract(p.xyx*vec3(.1031,.11369,.13787));
    v+=dot(v,v.yzx+19.19);
    return fract((v.x+v.y)*v.z);
}
float loam(vec2 p){
    vec2 cell=floor(p),u=fract(p);
    u=u*u*(3.-2.*u);
    return mix(mix(grain(cell),grain(cell+vec2(1.,0.)),u.x),
        mix(grain(cell+vec2(.0,1.)),grain(cell+vec2(1.)),u.x),u.y);
}
void vertex(){
    position=VERTEX;
    slope=dot(normalize(NORMAL),normalize(vec3(-.347,.748,-.527)));
    exposure=light_at(position);
}
void fragment(){
    vec2 p=position.xz;
    float range=distance(CAMERA_POSITION_WORLD,position);
    if(CAMERA_POSITION_WORLD.y< -92.&&position.y< -92.)discard;
    float fine=1.-smoothstep(44.,166.,range);
    float turn=loam(p*.034);
    float haze=loam(.133*p+2.14*turn);
    float crop=.39*turn+.51*haze+.16*loam(p*.767);
    float rim=UV.x+(haze-.53)*.648;
    float wet=1.-smoothstep(-.34,1.09,rim);
    float grass=1.-smoothstep(0.,3.34,rim);
    float dune=loam(vec2(.36,.068)*p+.35*haze);
    float harvest=smoothstep(.37,.724,crop+.043*dune+.079*sin(.079*p.y+.24*p.x+turn));
    vec3 lawn=mix(vec3(.043,.149,.063),vec3(.289,.438,.104),harvest);
    float tide=sweep(p);
    lawn=mix(lawn,vec3(.096,.264,.089),grass*.39);
    float glint=.65*tide+.31*loam(p*vec2(1.82,.966)+tide*.61);
    lawn*=.747+.49*glint+.151*dune;
    float mineral=loam(p*3.4);
    float sand=loam(p*9.);
    lawn*=1.+fine*(.28*mineral+.158*sand-.243);
    lawn=mix(lawn,vec3(.742,.672,.192),.236*smoothstep(.673,.881,crop+.09*dune));
    vec3 silt=mix(vec3(.031,.072,.043),vec3(.41,.325,.176),.32*mineral+.54*haze+.23*sand);
    vec3 plain=mix(lawn,silt,wet);
    plain*=grass_light(position,exposure,tide)*(.53+.609*max(0.,slope));
    float umbra=1.-smoothstep(.67,3.04,length((p-rider.xz)*vec2(1.,.66)));
    plain*=1.-.36*umbra*(1.-smoothstep(1.,9.,rider.y-position.y));
    vec3 bed=mix(vec3(.016,.109,.102),vec3(.068,.312,.243),crop+.13*sand);
    plain=mix(bed,plain,smoothstep(-1.71,-.16,position.y+92.));
    float air=1.-exp(-pow(max(0.,range-27.)*.0064,1.395));
    vec3 sky=mix(vec3(.544,.774,.746),vec3(.246,.454,.541),rain);
    plain=mix(plain,mix(vec3(.123,.31,.289),sky,.18+.76*air),air);
    ALBEDO=plain;
}
