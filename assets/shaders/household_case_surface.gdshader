shader_type spatial;
render_mode diffuse_burley;
uniform vec4 base_tint : source_color = vec4(0.27,0.16,0.095,1.0);
uniform bool woven = false;
uniform float surface_roughness : hint_range(0.0,1.0) = 0.84;

float case_hash(vec2 p) {
    return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);
}
float case_noise(vec2 p) {
    vec2 f = fract(p);
    vec2 i = floor(p);
    f = f*f*(3.0-2.0*f);
    return mix(mix(case_hash(i),case_hash(i+vec2(1.0,0.0)),f.x),
        mix(case_hash(i+vec2(0.0,1.0)),case_hash(i+vec2(1.0,1.0)),f.x),f.y);
}
void fragment() {
    // The bevel geometry uses metre-scale UVs. Fade subpixel grain to
    // avoid crawling detail in flashlight views at normal distance.
    vec2 p = UV*420.0;
    float footprint = max(length(dFdx(p)),length(dFdy(p)));
    float visible_grain = 1.0-smoothstep(0.45,1.7,footprint);
    float grain = case_noise(p);
    float mottling = case_noise(UV*37.0+vec2(7.1,4.3));
    float thread = sin(p.x*6.2831853)*sin(p.y*6.2831853);
    float texture_detail = woven ? thread*0.065 : (grain-0.5)*0.16;
    ALBEDO = base_tint.rgb*(0.91+0.18*mottling+texture_detail*visible_grain);
    ROUGHNESS = clamp(surface_roughness+(grain-0.5)*0.045*visible_grain,0.0,1.0);
    METALLIC = 0.0;
    SPECULAR = woven ? 0.12 : 0.27;
}
