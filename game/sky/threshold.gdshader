shader_type spatial;
render_mode unshaded, blend_mix, fog_disabled, cull_disabled, depth_draw_never, depth_test_disabled;
uniform sampler2D scenery : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler3D eddies : repeat_enable, filter_linear;
uniform float moment;
uniform bool sill;

void vertex(){ POSITION=vec4(VERTEX.xy,1.,1.); }
float puff(vec3 p){ return textureLod(eddies,p,0.).r; }
void fragment(){
    // The valley camera and the city camera meet inside the same eddy.
    // The near side of the mist is just beyond the folded wing. Wind
    // carries the detail outwards, even during the world-space change.
    float z=texture(scenery,SCREEN_UV).r;
    vec4 v=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,z,1.);
    float stop=-v.z/max(v.w,.00001);
    vec2 uv=(SCREEN_UV-.5)*vec2(VIEWPORT_SIZE.x/VIEWPORT_SIZE.y,1.);
    float in_mist=smoothstep(-3.97,-.044,moment)*(1.-smoothstep(.07,sill?1.164:2.62,moment));
    vec3 flow=vec3(uv*max(.17,.413-.069*moment),.23)+vec3(-.082,.058,-.146)*moment;
    float billow=puff(flow);
    float ice=puff(flow*2.94+billow*.34+vec3(.0,.0,moment*.058));
    float edge=puff(flow*7.34+ice*.543);
    float mist=puff(flow*21.7+.73*edge);
    float fibre=puff(flow*62.3+mist*.47);
    float amplitude=.56*billow+.26*ice+.108*edge+.052*mist+.02*fibre;
    float fog=smoothstep(.016,.98,in_mist+(amplitude-.5)*2.13*sqrt(in_mist*(1.-in_mist)));
    float clear=1.-fog;
    float near=2.57+46.*clear*clear;
    float alpha=fog*smoothstep(near,near+1.4+18.*clear,stop);
    if(sill){
        // Only the wing crosses the curtain's near plane. Keep the
        // nearer frame of the window veiled until the town resolves.
        float nearWing=1.446+1.04*max(0.,moment)+max(0.,-moment)*(.157-.153*moment);
        float guard=1.-smoothstep(.264,.356,length(uv));
        guard*=1.-smoothstep(-.029,.126,uv.y-.51*max(0.,moment));
        float wrap=smoothstep(-2.98,-1.15,moment)*(1.-smoothstep(.055,1.12,moment));
        // The distance-dependent edge that breaks up the mist on sky
        // would cut holes in a nearby silhouette. The continuous layer
        // rolls over the girl before the camera follows the plane alone.
        float layer=mix(wrap,fog,smoothstep(14.,37.,stop));
        alpha=layer*(1.-guard*(1.-smoothstep(nearWing,nearWing+.294,stop)));
    }
    float rim=smoothstep(.34,1.,.81-.51*uv.y-.39*uv.x+.296*ice-.191*billow);
    float lit=smoothstep(.16,.85,amplitude-.134*uv.y+.297*rim-.053);
    vec3 blue=vec3(.232,.413,.585);
    vec3 air=mix(blue,vec3(.278,.282,.46),smoothstep(-2.95,2.1,moment));
    vec3 milk=mix(vec3(1.06,1.,.843),vec3(1.24,.774,.569),smoothstep(-2.84,.84,moment));
    ALBEDO=mix(air,milk,lit)+vec3(.162,.085,.059)*rim*smoothstep(.42,.86,ice);
    if(sill){
        vec3 peach=mix(vec3(.29,.257,.394),vec3(1.,.652,.367),lit);
        ALBEDO=mix(peach,ALBEDO,smoothstep(-.98,.94,moment)*.92);
    }
    ALPHA=alpha;
}
