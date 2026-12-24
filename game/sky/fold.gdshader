shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled;
uniform float gold;
uniform float dawn;
uniform float arrival;
void fragment(){
    vec3 crease=normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
    vec3 sky=normalize(vec3(-.48,.819,-.31));
    float sun=mix(abs(dot(crease,mat3(VIEW_MATRIX)*sky)),abs(dot(crease,sky)),arrival);
    vec3 paper=COLOR.rgb*mix(vec3(.91,1.116,1.58),vec3(1.36,1.23,1.04),dawn);
    vec3 star=vec3(2.73,1.774,.682)*(.6+.4*sun);
    ALBEDO=mix(paper*(.7+sun*.68),star,gold);
}
