shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_opaque;
// Far-depth fullscreen surface. Opaque scene geometry wins the depth test;
// no screen-color copy, no cubemap regeneration and no shadow casting.
varying vec3 world_ray;
// Keep the daylight fixture available; production selects the moonlit palette.
uniform bool night_mode = false;
uniform vec3 sun_direction = vec3(-0.366,0.5,-0.785);
void vertex() {
    POSITION = vec4(VERTEX.xy,CLIP_SPACE_FAR+0.000001,1.0);
    vec4 view_ray = INV_PROJECTION_MATRIX * vec4(VERTEX.xy,1.0,1.0);
    world_ray = mat3(INV_VIEW_MATRIX) * view_ray.xyz;
}
// Slowly drifting layered stratocumulus and a sun aligned with the scene's directional light.
uniform float cloud_speed : hint_range(0.0,0.04) = 0.0035;
// Authored weather phase; default preserves the original cloud pattern.
uniform vec2 cloud_phase = vec2(0.0);
float hash2(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float noise2(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    vec2 u = f*f*(3.0-2.0*f);
    return mix(mix(hash2(i),hash2(i+vec2(1.0,0.0)),u.x),
        mix(hash2(i+vec2(0.0,1.0)),hash2(i+vec2(1.0,1.0)),u.x),u.y);
}
float cloud_noise(vec2 p) {
    return 0.55*noise2(p)+0.25*noise2(p*2.03+vec2(9.0,3.0))
        +0.13*noise2(p*4.1)+0.07*noise2(p*8.2);
}
void fragment() {
    vec3 d = normalize(world_ray);
    float h = max(d.y,0.0);
    vec3 horizon = night_mode ? vec3(0.0066,0.0099,0.0165) : vec3(0.68,0.74,0.77);
    vec3 top = night_mode ? vec3(0.0011,0.0022,0.0044) : vec3(0.39,0.53,0.65);
    vec3 base = mix(horizon,top,pow(h,0.45));
    vec2 uv = d.xz / max(d.y+0.18,0.18);
    vec2 drift = vec2(0.92,0.39)*TIME*cloud_speed+cloud_phase;
    float broad = cloud_noise((uv-drift)*2.8+vec2(7.1,19.3));
    float fine = cloud_noise((uv-drift*1.18)*5.4+vec2(14.0,3.0));
    float clouds = smoothstep(0.25,0.70,broad*0.82+fine*0.18);
    vec3 cloud_color = mix(night_mode ? vec3(0.0022,0.0033,0.0055) : vec3(0.49,0.54,0.57),night_mode ? vec3(0.0099,0.0143,0.0231) : vec3(0.82,0.84,0.83),smoothstep(0.34,0.76,broad));
    vec3 above = mix(base,cloud_color,clouds*0.72*smoothstep(0.02,0.23,h));
    // Direction is copied from the existing scene light, not an independent sun.
    {
        float alignment = dot(d,normalize(sun_direction));
        float disc = smoothstep(cos(0.009),cos(0.0065),alignment);
        float halo = pow(max(alignment,0.0),160.0);
        float transmission = 1.0-clouds*0.48;
        vec3 sun_color = night_mode ? vec3(0.78,0.85,0.96) : vec3(1.0,0.93,0.76);
        above += sun_color * halo * (night_mode ? 0.003 : 0.10) * transmission;
        float lunar_detail = night_mode ? mix(0.62,1.0,cloud_noise(d.xz*480.0)) : 1.0;
        above = mix(above,sun_color*(night_mode ? 1.15 : 1.65)*lunar_detail,disc*transmission);
    }
    vec3 sky_color = mix(night_mode ? vec3(0.0011,0.0022,0.0033) : vec3(0.37,0.44,0.35),above,smoothstep(-0.14,0.04,d.y));
    // Match the previous environment sky-fog blend without fogging a quad
    // as though it were a piece of distant terrain.
    ALBEDO = mix(sky_color,night_mode ? vec3(0.0022,0.0033,0.0055) : vec3(0.66,0.71,0.70),0.16);
}
