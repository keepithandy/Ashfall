shader_type spatial;
render_mode diffuse_burley;

// Review station only. Continuous world-space paper pattern, painted institutional
// dado and exposed plaster. All wear is in the material, not overlapping decals.
uniform sampler2D plaster_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D plaster_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D plaster_roughness : filter_linear_mipmap, repeat_enable;
uniform vec4 paper_color : source_color = vec4(0.53, 0.49, 0.38, 1.0);
uniform vec4 dado_color : source_color = vec4(0.24, 0.32, 0.27, 1.0);
uniform float dado_height = 1.18;
varying vec3 world_point;
varying vec3 world_normal;

float hash2(vec2 p) {
    vec3 q = fract(vec3(p.xyx) * 0.1031);
    q += dot(q, q.yzx + 33.33);
    return fract((q.x + q.y) * q.z);
}
float noise2(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash2(i), hash2(i + vec2(1.0, 0.0)), f.x),
               mix(hash2(i + vec2(0.0, 1.0)), hash2(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() {
    world_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
void fragment() {
    vec3 n = normalize(world_normal);
    vec2 p = abs(n.x) > abs(n.z) ? world_point.zy : world_point.xy;
    float h = world_point.y;
    vec3 photo = texture(plaster_albedo, p * 0.86).rgb;
    float broad = noise2(p * vec2(1.6, 0.9));
    float flecks = noise2(p * 17.0);
    float damaged = noise2(p * 5.0 + broad * 2.0);
    float lower = 1.0 - smoothstep(dado_height - 0.006, dado_height + 0.006, h);
    // Faded repeating lozenges and narrow stripes, typical of old paper finishes.
    vec2 cell = fract(vec2(p.x / 0.24, p.y / 0.32)) - 0.5;
    float diamond = abs(cell.x) + abs(cell.y) * 0.82;
    float motif = (1.0 - smoothstep(0.035, 0.075, abs(diamond - 0.32)));
    float stripe = 1.0 - smoothstep(0.014, 0.035, abs(abs(cell.x) - 0.40));
    float seam = 1.0 - smoothstep(0.0015, 0.0045, abs(fract(p.x / 0.52 + 0.5) - 0.5) * 0.52);
    float pattern_fade = mix(0.34, 0.86, broad);
    vec3 paper = paper_color.rgb * mix(vec3(0.72), photo, 0.42);
    paper *= 1.0 - pattern_fade * (0.19 * motif + 0.12 * stripe + 0.11 * seam);
    vec3 paint = dado_color.rgb * mix(vec3(0.82), photo, 0.34);
    float flake = smoothstep(0.66, 0.79, damaged * 0.76 + flecks * 0.24 + broad * 0.10);
    float damp = (1.0 - smoothstep(0.10, 0.45 + broad * 0.85, h)) * smoothstep(0.35, 0.76, damaged);
    float leak = smoothstep(0.65, 0.86, noise2(p * vec2(15.0, 0.65))) * smoothstep(0.42, 0.78, broad);
    vec3 finish = mix(paper, paint, lower);
    vec3 exposed = vec3(0.38, 0.35, 0.29) * mix(vec3(0.70), photo, 0.45);
    finish = mix(finish, exposed, flake * 0.86);
    finish *= 1.0 - 0.43 * damp - 0.20 * leak;
    // Washroom gets old ceramic wall cladding, not decorative domestic paper.
    vec3 inside = world_point + n * 0.035;
    bool washroom = inside.x > 1.33 && inside.x < 2.96 && inside.z > 2.09 && inside.z < 4.76;
    if (washroom) {
        vec2 tile = fract(p / 0.23);
        vec2 edge = min(tile, 1.0 - tile) * 0.23;
        float d = min(edge.x, edge.y);
        float grout = 1.0 - smoothstep(0.001, 0.004 + fwidth(d), d);
        vec3 ceramic = vec3(0.46, 0.50, 0.44) * mix(vec3(0.80), photo, 0.34);
        ceramic *= mix(0.78, 1.03, hash2(floor(p / 0.23)));
        finish = mix(exposed, mix(ceramic, vec3(0.18, 0.20, 0.17), grout), 1.0 - smoothstep(1.63, 1.65, h));
        finish *= 1.0 - 0.32 * damp - 0.17 * leak;
    }
    ALBEDO = finish;
    NORMAL_MAP = texture(plaster_normal, p * 0.86).rgb;
    NORMAL_MAP_DEPTH = 0.24;
    ROUGHNESS = max(0.76, texture(plaster_roughness, p * 0.86).r);
    SPECULAR = 0.12;
}
