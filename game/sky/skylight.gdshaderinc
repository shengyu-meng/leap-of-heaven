// Two local light probes per place, one by the swing and one out along the
// route. Fold the world-space ray, then filter at the material's roughness.
uniform sampler2DArray skylight : filter_linear_mipmap, repeat_disable;
uniform float probe_strength = 1.;
vec3 incident(vec3 ray,float layer,float blur){
    vec2 q=ray.xz/max(.0001,dot(abs(ray),vec3(1.)));
    if(ray.y<0.)q=(1.-abs(q.yx))*mix(vec2(-1.),vec2(1.),step(vec2(0.),q));
    vec3 rgb=textureLod(skylight,vec3(.5+.5*q,layer),blur).rgb;
    return rgb*rgb*(.86+.76*rgb);
}
