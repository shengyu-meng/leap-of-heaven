shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, depth_test_disabled, fog_disabled;
uniform sampler3D field : repeat_enable, filter_linear;
uniform sampler3D form : repeat_disable, filter_linear;
uniform sampler2D depth_map : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec4 air;
uniform vec2 greeting;
uniform vec3 fingertip;
uniform mat4 local_from_world;
uniform mat4 cranium;
uniform bool spine;
uniform vec4 joints[6];
uniform float shed;
uniform float starlight=0.;
uniform vec2 voyage;
uniform vec3 rider;
uniform vec2 draft;
uniform float water_plane = -2000.;
#include "res://sky/cloud_wind.gdshaderinc"
varying vec3 world;
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}

#include "res://sky/scatter.gdshaderinc"
void fragment(){
    // The first draw above the pass can still use the direct path.
    // The dragon is fully veiled and no fingertip can be touching it.
    if (air.z <= 0.0 && air.w <= 0.0) discard;
    vec3 direction=normalize(world-CAMERA_POSITION_WORLD);
    float depth=textureLod(depth_map,SCREEN_UV,0.).r;
    vec4 v=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,depth,1.);
    float stop=length(v.xyz)/max(.000001,v.w);
    vec4 plume=scatter(CAMERA_POSITION_WORLD,direction,stop,FRAGCOORD.xy,VIEWPORT_SIZE.y,spine);
    ALBEDO=plume.rgb;
    ALPHA=plume.a;
}
