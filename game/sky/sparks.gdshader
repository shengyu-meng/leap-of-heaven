shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, fog_disabled;
uniform float t;
uniform vec3 path[17];
uniform float age;
uniform float lift;
uniform bool over_sea;
uniform vec3 target;
varying float kind;
varying float opacity;

// The motes only describe the current. They never steer the pilot.
void vertex(){
    vec3 seed=INSTANCE_CUSTOM.xyz;
    float offset=mod(seed.z*63.+target.z,63.)-4.;
    float phi=seed.x*6.2831853+t*.72+.19*offset;
    float r=.16+seed.y*seed.y*2.72;
    float along=clamp((offset+4.)*16./63.,0.,15.999);
    int i=int(along);
    vec3 p=mix(path[i],path[i+1],fract(along))+vec3(cos(phi)*r,sin(phi)*r-.46,0.);
    vec4 eye=VIEW_MATRIX*vec4(p,1.);
    float spark=fract(seed.z*617.3);
    float pulse=.65+.35*sin(t*3.6+spark*52.);
    kind=seed.y;
    float size=VIEWPORT_SIZE.y*mix(.044,.21,spark*spark)*(.77+.22*pulse);
    vec4 clip=PROJECTION_MATRIX*eye;
    clip.xy+=VERTEX.xy*clip.w*2./VIEWPORT_SIZE*clamp(size/max(.1,-eye.z),1.8,34.);
    POSITION=clip;
    float arrive=over_sea?smoothstep(4.6,7.9,age):smoothstep(9.2,14.3,age);
    float gleam=over_sea?mix(1.42,.91,lift):.64+lift*.43;
    opacity=pulse*(.51+spark)*gleam*arrive*(1.-smoothstep(64.2,69.1,age))*smoothstep(.27,4.,-eye.z)*(1.-smoothstep(23.,56.,offset));
}

void fragment(){
    vec2 p=UV-.5;
    float r=dot(p,p);
    float f=exp(-23.*r)*.32+exp(-152.*r);
    ALBEDO=mix(vec3(1.7,.57,.18),vec3(2.3,1.71,.76),kind);
    ALPHA=f*opacity;
}
