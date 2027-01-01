shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_opaque;
// Far-depth fullscreen surface. Opaque scene geometry wins the depth test;
// no screen-color copy, no cubemap regeneration and no shadow casting.
varying vec3 world_ray;
// Crossroads sends the same directions used for world lighting. Standalone
// material previews keep the fixed palette until the clock supplies a blend.
uniform vec3 moon_direction;
uniform float daylight = -1.0;
uniform float twilight = 0.0;
uniform float sky_gain = 1.0;
#include "res://assets/shaders/crossroads_night_palette.gdshaderinc"
#include "res://assets/shaders/verbove/storm_sky.gdshaderinc"
void vertex() {
    POSITION = vec4(VERTEX.xy,CLIP_SPACE_FAR+0.000001,1.0);
    vec4 view_ray = INV_PROJECTION_MATRIX * vec4(VERTEX.xy,1.0,1.0);
    world_ray = mat3(INV_VIEW_MATRIX) * view_ray.xyz;
}
void fragment() {
    vec3 d = normalize(world_ray);
    float pixel = clamp(length(fwidth(d))*0.55,0.00035,0.003);
    if (night_mode && daylight >= 0.0) {
        ALBEDO = sky_gain * paint_sky(d,TIME*cloud_speed,pixel,sun_direction,moon_direction,daylight,twilight);
        if (storm_cover>.0 || storm_flash>.0) {
            ALBEDO = rain_sky(d,ALBEDO,pixel);
        }
    } else {
        ALBEDO = crossroads_sky_color(d,TIME*cloud_speed,pixel);
    }
}
