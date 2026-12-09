shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_opaque;
// Far-depth fullscreen surface. Opaque scene geometry wins the depth test;
// no screen-color copy, no cubemap regeneration and no shadow casting.
varying vec3 world_ray;
#include "res://assets/shaders/crossroads_night_palette.gdshaderinc"
void vertex() {
    POSITION = vec4(VERTEX.xy,CLIP_SPACE_FAR+0.000001,1.0);
    vec4 view_ray = INV_PROJECTION_MATRIX * vec4(VERTEX.xy,1.0,1.0);
    world_ray = mat3(INV_VIEW_MATRIX) * view_ray.xyz;
}
void fragment() {
    vec3 d = normalize(world_ray);
    float pixel = clamp(length(fwidth(d))*0.55,0.00035,0.003);
    ALBEDO = crossroads_sky_color(d,TIME*cloud_speed,pixel);
}
