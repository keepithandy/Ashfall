shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_opaque;
// Far-depth fullscreen surface. Opaque scene geometry wins the depth test;
// no screen-color copy, no cubemap regeneration and no shadow casting.
varying vec3 world_ray;
// Keep the daylight fixture available; production selects the moonlit palette.
uniform bool night_mode = false;
// Apparent angular radius in radians; 0.12 is a deliberately oversized full moon.
uniform float night_moon_radius : hint_range(0.024,0.16) = 0.12;
uniform float star_strength : hint_range(0.0,1.0) = 1.0;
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
// NASA LROC equirectangular lunar albedo (near side centered at longitude zero).
uniform sampler2D lunar_albedo : source_color, filter_linear_mipmap, repeat_disable;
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
// A deterministic spherical star map. Equal-area latitude bands and wrapped
// longitude keep positions fixed in world space, not attached to the camera.
// Jittered cells vary brightness, apparent size and restrained star color.
vec3 night_stars(vec3 d, float clouds, float moon_alignment) {
    vec2 dims = vec2(512.0,256.0);
    vec2 spherical = vec2(atan(d.z,d.x)/6.2831853+0.5,d.y*0.5+0.5);
    vec2 cell = floor(spherical*dims);
    vec2 id = vec2(mod(cell.x,dims.x),cell.y);
    float seed = hash2(id+vec2(37.0,81.0));
    vec2 jitter = vec2(hash2(id+vec2(13.0,29.0)),hash2(id+vec2(71.0,19.0)));
    vec2 star_uv = (cell+mix(vec2(0.20),vec2(0.80),jitter))/dims;
    float longitude = (star_uv.x-0.5)*6.2831853;
    float sy = clamp(star_uv.y*2.0-1.0,-1.0,1.0);
    float ring = sqrt(max(0.0,1.0-sy*sy));
    vec3 star_dir = vec3(cos(longitude)*ring,sy,sin(longitude)*ring);
    float angular_distance = length(d-star_dir);
    float pixel = clamp(length(fwidth(d))*0.55,0.00035,0.003);
    float magnitude = pow(hash2(id+vec2(95.0,43.0)),3.0);
    float radius = mix(0.00065,0.00185,magnitude);
    float core = 1.0-smoothstep(max(radius-pixel,0.0),radius+pixel,angular_distance);
    float brightness = mix(0.10,0.82,magnitude);
    float cloud_visibility = 1.0-smoothstep(0.35,0.85,clouds)*0.96;
    float moon_visibility = mix(1.0,0.18,smoothstep(0.92,0.995,moon_alignment));
    float horizon_visibility = smoothstep(0.015,0.12,d.y);
    vec3 tint = mix(vec3(0.83,0.91,1.0),vec3(1.0,0.90,0.79),hash2(id+vec2(19.0,61.0)));
    return tint*core*brightness*step(0.84,seed)*cloud_visibility*moon_visibility*horizon_visibility*star_strength;
}
void fragment() {
    vec3 d = normalize(world_ray);
    float h = max(d.y,0.0);
    vec3 horizon = night_mode ? vec3(0.00015,0.00020,0.00030) : vec3(0.68,0.74,0.77);
    vec3 top = night_mode ? vec3(0.0) : vec3(0.39,0.53,0.65);
    vec3 base = mix(horizon,top,pow(h,0.45));
    vec2 uv = d.xz / max(d.y+0.18,0.18);
    vec2 drift = vec2(0.92,0.39)*TIME*cloud_speed+cloud_phase;
    float broad = cloud_noise((uv-drift)*2.8+vec2(7.1,19.3));
    float fine = cloud_noise((uv-drift*1.18)*5.4+vec2(14.0,3.0));
    float clouds = smoothstep(0.25,0.70,broad*0.82+fine*0.18);
    vec3 cloud_color = mix(night_mode ? vec3(0.00005,0.00007,0.00010) : vec3(0.49,0.54,0.57),night_mode ? vec3(0.00035,0.00045,0.00065) : vec3(0.82,0.84,0.83),smoothstep(0.34,0.76,broad));
    vec3 above = mix(base,cloud_color,clouds*0.72*smoothstep(0.02,0.23,h));
    // Night clouds are dark silhouettes against stars, never luminous haze.
    if (night_mode) {
        above = night_stars(d,clouds,dot(d,normalize(sun_direction)));
    }
    // Direction is copied from the existing scene light, not an independent sun.
    {
        vec3 moon_axis = normalize(sun_direction);
        float alignment = dot(d,moon_axis);
        // Enlarged stylized moon; retain the original daylight sun diameter.
        float radius = night_mode ? night_moon_radius : 0.009;
        float inner_radius = night_mode ? night_moon_radius*0.982 : 0.0065;
        float disc = smoothstep(cos(radius),cos(inner_radius),alignment);
        float halo = pow(max(alignment,0.0),160.0);
        float transmission = 1.0-clouds*(night_mode ? 0.10 : 0.48);
        vec3 sun_color = night_mode ? vec3(0.90,0.92,0.96) : vec3(1.0,0.93,0.76);
        above += sun_color * halo * (night_mode ? 0.0 : 0.10) * transmission;
        float lunar_detail = 1.0;
        if (night_mode && disc > 0.0) {
            // Project the near-side hemisphere onto the apparent lunar disk.
            vec3 reference_up = abs(moon_axis.y) > 0.99 ? vec3(0.0,0.0,1.0) : vec3(0.0,1.0,0.0);
            vec3 right = normalize(cross(moon_axis,reference_up));
            vec3 up = normalize(cross(right,moon_axis));
            vec2 disk = vec2(dot(d,right),dot(d,up))/sin(radius);
            float front = sqrt(max(0.0,1.0-dot(disk,disk)));
            vec2 lunar_uv = vec2(0.5+atan(disk.x,front)/6.2831853,0.5-asin(clamp(disk.y,-1.0,1.0))/3.14159265);
            vec3 albedo = texture(lunar_albedo,lunar_uv).rgb;
            float gray = dot(albedo,vec3(0.2126,0.7152,0.0722));
            lunar_detail = mix(0.20,1.0,pow(clamp(gray,0.0,1.0),0.65));
        }
        above = mix(above,sun_color*(night_mode ? 0.95 : 1.65)*lunar_detail,disc*transmission);
    }
    vec3 sky_color = mix(night_mode ? vec3(0.0) : vec3(0.37,0.44,0.35),above,smoothstep(-0.14,0.04,d.y));
    // Match the previous environment sky-fog blend without fogging a quad
    // as though it were a piece of distant terrain.
    ALBEDO = night_mode ? sky_color : mix(sky_color,vec3(0.66,0.71,0.70),0.16);
}
