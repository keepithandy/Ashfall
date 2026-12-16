shader_type spatial;
render_mode diffuse_burley;

// World-space metre grid: adjacent floor plates share their grout alignment.
// Review-only material; no geometry displacement or gameplay coupling.
uniform sampler2D stone_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_roughness : filter_linear_mipmap, repeat_enable;
uniform vec4 tile_color : source_color = vec4(0.67, 0.65, 0.59, 1.0);
uniform vec4 grout_color : source_color = vec4(0.29, 0.28, 0.25, 1.0);
uniform float tile_size : hint_range(0.15, 0.75) = 0.4;
uniform float joint_width : hint_range(0.002, 0.012) = 0.005;
uniform float tile_roughness : hint_range(0.35, 1.0) = 0.72;
uniform int surface_kind = 0; // 0 quarry tile, 1 linoleum, 2 concrete, 3 checker tile
uniform vec4 alternate_color : source_color = vec4(0.34, 0.37, 0.32, 1.0);
varying vec3 world_point;

float tile_hash(vec2 p) {
    vec3 q = fract(vec3(p.xyx) * 0.1031);
    q += dot(q, q.yzx + 33.33);
    return fract((q.x + q.y) * q.z);
}

float floor_noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(tile_hash(i), tile_hash(i + vec2(1.0, 0.0)), f.x),
               mix(tile_hash(i + vec2(0.0, 1.0)), tile_hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() {
    world_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
    vec2 p = world_point.xz;
    vec2 cell = p / tile_size;
    vec2 uv = fract(cell);
    vec2 edge = min(uv, 1.0 - uv) * tile_size;
    float d = min(edge.x, edge.y);
    float aa = max(fwidth(d), 0.0006);
    float grout = 1.0 - smoothstep(max(joint_width * 0.5 - aa, 0.0), joint_width * 0.5 + aa, d);
    float tint = mix(0.90, 1.07, tile_hash(floor(cell)));
    vec3 photo = texture(stone_albedo, p * 1.15).rgb;
    vec3 base = tile_color.rgb;
    if (surface_kind == 3) {
        base = mix(base, alternate_color.rgb, mod(floor(cell.x) + floor(cell.y), 2.0));
    }
    if (surface_kind == 1) {
        // Mottled sheet linoleum, with faint metre-wide welded seams.
        float seam_distance = abs(fract(p.x / 1.8 + 0.5) - 0.5) * 1.8;
        grout = (1.0 - smoothstep(0.001, 0.004 + fwidth(seam_distance), seam_distance)) * 0.34;
        base *= mix(0.76, 1.08, floor_noise(p * 11.0));
        tint = 1.0;
    } else if (surface_kind == 2) {
        grout = 0.0;
        tint = mix(0.80, 1.06, floor_noise(p * 2.7));
    }
    vec3 finish = mix(base, base * photo, 0.50) * tint;
    float dirt = smoothstep(0.49, 0.79, floor_noise(p * 2.6) * 0.78 + floor_noise(p * 19.0) * 0.22);
    float scuff = smoothstep(0.66, 0.85, floor_noise(p * vec2(12.0, 2.1)));
    finish *= 1.0 - 0.34 * dirt - 0.13 * scuff;
    ALBEDO = mix(finish, grout_color.rgb, grout);
    ROUGHNESS = mix(clamp(tile_roughness + (texture(stone_roughness, p * 1.15).r - 0.5) * 0.12, 0.35, 1.0), 0.96, grout);
    NORMAL_MAP = texture(stone_normal, p * 1.15).rgb;
    NORMAL_MAP_DEPTH = 0.17 * (1.0 - grout);
    SPECULAR = mix(0.28, 0.10, grout);
}
