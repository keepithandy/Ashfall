shader_type spatial;
render_mode diffuse_burley;
uniform vec4 base_color : source_color = vec4(0.13, 0.15, 0.14, 1.0);
uniform vec4 wear_color : source_color = vec4(0.30, 0.29, 0.25, 1.0);
uniform vec4 glow_color : source_color = vec4(1.0, 0.66, 0.32, 1.0);
uniform float metalness : hint_range(0.0, 1.0) = 0.4;
uniform float surface_roughness : hint_range(0.0, 1.0) = 0.65;
uniform float glow_strength : hint_range(0.0, 2.0) = 0.0;
uniform bool diffuser = false;
varying vec3 local_pos;
float hash3(vec3 p) {
    return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}
float noise3(vec3 p) {
    vec3 i = floor(p);
    vec3 f = fract(p);
    vec3 u = f * f * (3.0 - 2.0 * f);
    return mix(mix(mix(hash3(i), hash3(i + vec3(1,0,0)), u.x),
                   mix(hash3(i + vec3(0,1,0)), hash3(i + vec3(1,1,0)), u.x), u.y),
               mix(mix(hash3(i + vec3(0,0,1)), hash3(i + vec3(1,0,1)), u.x),
                   mix(hash3(i + vec3(0,1,1)), hash3(i + vec3(1,1,1)), u.x), u.y), u.z);
}
void vertex() {
    local_pos = VERTEX;
}
void fragment() {
    float broad = noise3(local_pos * 58.0);
    float fine = noise3(local_pos * 390.0);
    if (diffuser) {
        float edge = smoothstep(0.055, 0.095, length(local_pos.xy));
        float dust = clamp(edge * 0.30 + broad * 0.18 + fine * 0.06, 0.0, 0.6);
        ALBEDO = mix(base_color.rgb, wear_color.rgb, dust);
        ROUGHNESS = clamp(surface_roughness + dust * 0.28, 0.0, 1.0);
        METALLIC = 0.0;
        float falloff = 0.53 + 0.47 * exp(-dot(local_pos.xy, local_pos.xy) * 190.0);
        EMISSION = glow_color.rgb * glow_strength * falloff * (1.0 - dust * 0.55);
    } else {
        float corners = smoothstep(0.075, 0.12, max(abs(local_pos.x), abs(local_pos.y)));
        float wear = smoothstep(0.67, 0.86, broad * 0.64 + fine * 0.36 + corners * 0.12);
        ALBEDO = mix(base_color.rgb * (0.87 + broad * 0.20), wear_color.rgb, wear * 0.58);
        ROUGHNESS = clamp(surface_roughness + (fine - 0.5) * 0.13, 0.0, 1.0);
        METALLIC = metalness;
    }
}
