// Bilateral reconstruction in camera space. Reject samples across a
// sleeve, a rope or a rock, even when it is only a single pixel wide.
// Colour is premultiplied, so transparent neighbours never darken a rim.
uniform sampler2D pencil : filter_linear, repeat_disable;
uniform sampler2D ranges : filter_nearest, repeat_disable;
vec4 volume_at(vec2 uv,float z,vec2 target){
    ivec2 size=textureSize(pencil,0);
    // The full-size buffer already has the depth of this pixel. Avoid
    // interpolation (and four neighbours) on fine ropes and trailing hair.
    if(all(equal(size,ivec2(target))))return texelFetch(pencil,clamp(ivec2(uv*target),ivec2(0),size-1),0);
    // Bilinear zero in a premultiplied, non-negative field means every
    // contributing sample is empty. The bilateral weights cannot add
    // any radiance there. Keep all four depth tests on occupied edges.
    vec4 centre=textureLod(pencil,uv,0.);
    if(centre.a==0.)return vec4(0.);
    vec2 p=uv*vec2(size)-.5;
    ivec2 a=ivec2(floor(p));
    vec2 f=fract(p);
    ivec2 lo=clamp(a,ivec2(0),size-1);
    ivec2 hi=clamp(a+1,ivec2(0),size-1);
    vec4 samples=vec4(texelFetch(ranges,lo,0).r,texelFetch(ranges,ivec2(hi.x,lo.y),0).r,
        texelFetch(ranges,ivec2(lo.x,hi.y),0).r,texelFetch(ranges,hi,0).r);
    vec4 d=abs(samples-z)/max(.25,z*.091);
    if(max(max(d.x,d.y),max(d.z,d.w))<.58)return centre;
    vec4 w=vec4(1.-f.x,f.x,1.-f.x,f.x)*vec4(1.-f.y,1.-f.y,f.y,f.y);
    w*=1.-smoothstep(vec4(.58),vec4(1.86),d);
    vec4 sum=texelFetch(pencil,lo,0)*w.x+texelFetch(pencil,ivec2(hi.x,lo.y),0)*w.y
            +texelFetch(pencil,ivec2(lo.x,hi.y),0)*w.z+texelFetch(pencil,hi,0)*w.w;
    return sum/max(.001,dot(w,vec4(1.)));
}
