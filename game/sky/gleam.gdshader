shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, depth_test_disabled, cull_disabled, fog_disabled;
uniform sampler2D scene_depth : hint_depth_texture, filter_nearest, repeat_disable;
#include "res://sky/resolve.gdshaderinc"
void vertex(){POSITION=vec4(VERTEX.xy,1.,1.);}
void fragment(){
    float raw=textureLod(scene_depth,SCREEN_UV,0.).r;
    vec4 eye=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,raw,1.);
    vec4 cloud=volume_at(SCREEN_UV,-eye.z/eye.w,VIEWPORT_SIZE);
    ALBEDO=cloud.rgb;
    ALPHA=cloud.a;
}
