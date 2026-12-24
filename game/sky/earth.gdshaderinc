// The terrain, seed heads, and the reflection share one sun and one
// advected front. World space keeps ripples coherent across tile seams.
uniform float time_of_day;
uniform float rain;
uniform float seconds;
uniform vec3 rider;
uniform mat4 atlas;
uniform sampler2D sun_map : filter_nearest, repeat_disable;
float light_at(vec3 p){
    vec3 q=(atlas*vec4(p+vec3(.0,.348,.0),1.)).xyz;
    vec2 z=textureLod(sun_map,q.xy*.5+.5,0.).rg;
    float far=smoothstep(.851,.976,max(abs(q.x),abs(q.y)));
    return mix(step(.49989+.5*q.z,dot(z,vec2(256.,1.)/257.)),1.,far);
}
float sweep(vec2 p){
    float a=dot(p,vec2(-.291,.213))+seconds*1.832;
    a+=.656*sin(p.y*.132+p.x*.238+.577*seconds);
    float b=sin(a)+.31*sin(2.586*a+p.y*.45)+.22*cos(a*.448+seconds*.963);
    return smoothstep(-.87,1.12,b);
}
vec3 grass_light(vec3 p,float exposure,float wind){
    float sun=clamp(.36+.66*exposure,0.,1.);
    float patch=.5+.5*cos(.189*p.x-.13*p.z+.636*sin(.251*p.z));
    vec3 colour=mix(vec3(.564,.691,.618),vec3(1.398,1.287,.996),sun);
    colour*=.857+.237*patch+.17*wind;
    colour*=mix(vec3(1.),vec3(.372,.702,.864),time_of_day);
    return colour;
}
