shader_type sky;
// Slowly drifting layered stratocumulus and a sun aligned with the scene's directional light.
uniform float cloud_speed : hint_range(0.0,0.04) = 0.0035;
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
void sky() {
    vec3 d = normalize(EYEDIR);
    float h = max(d.y,0.0);
    vec3 horizon = vec3(0.68,0.74,0.77);
    vec3 top = vec3(0.39,0.53,0.65);
    vec3 base = mix(horizon,top,pow(h,0.45));
    // Keep the lighting cubemap inexpensive and stable; animate the visible sky only.
    if (AT_CUBEMAP_PASS) {
        COLOR = mix(vec3(0.37,0.44,0.35),base,smoothstep(-0.14,0.04,d.y));
    } else {
    vec2 uv = d.xz / max(d.y+0.18,0.18);
    vec2 drift = vec2(0.92,0.39)*TIME*cloud_speed;
    float broad = cloud_noise((uv-drift)*2.8+vec2(7.1,19.3));
    float fine = cloud_noise((uv-drift*1.18)*5.4+vec2(14.0,3.0));
    float clouds = smoothstep(0.25,0.70,broad*0.82+fine*0.18);
    vec3 cloud_color = mix(vec3(0.49,0.54,0.57),vec3(0.82,0.84,0.83),smoothstep(0.34,0.76,broad));
    vec3 above = mix(base,cloud_color,clouds*0.72*smoothstep(0.02,0.23,h));
    // LIGHT0 is the same sun that casts the village's shadows.
    if (LIGHT0_ENABLED) {
        float alignment = dot(d,normalize(LIGHT0_DIRECTION));
        float disc = smoothstep(cos(0.009),cos(0.0065),alignment);
        float halo = pow(max(alignment,0.0),160.0);
        float transmission = 1.0-clouds*0.48;
        vec3 sun_color = vec3(1.0,0.93,0.76);
        above += sun_color * halo * 0.10 * transmission;
        above = mix(above,sun_color*1.65,disc*transmission);
    }
    COLOR = mix(vec3(0.37,0.44,0.35),above,smoothstep(-0.14,0.04,d.y));
    }
}
