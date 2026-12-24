shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
void fragment(){
    vec3 n=normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
    float f=abs(dot(mat3(VIEW_MATRIX)*normalize(vec3(-.824,.683,-.47)),n));
    ALBEDO=COLOR.rgb*mix(vec3(.263,.446,.536),vec3(1.31,1.162,1.04),f);
}
