shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha, specular_disabled;

uniform sampler2D gravel_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gravel_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gravel_roughness : filter_linear_mipmap, repeat_enable;
uniform sampler2D gravel_ao : filter_linear_mipmap, repeat_enable;
uniform float tile_metres = 3.0;
uniform int route_mode = 1;
uniform float inward = 0.0;
uniform float edge_softness : hint_range(0.5, 2.0) = 1.0;

varying vec2 world_xz;

void vertex() {
    world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

float hash_stone(vec2 point) {
    vec3 q = fract(vec3(point.xyx) * 0.1031);
    q += dot(q, q.yzx + 33.33);
    return fract((q.x + q.y) * q.z);
}

float scatter(vec2 point) {
    vec2 cell = floor(point);
    vec2 t = fract(point);
    t = t * t * (3.0 - 2.0 * t);
    return mix(mix(hash_stone(cell), hash_stone(cell + vec2(1.0, 0.0)), t.x),
        mix(hash_stone(cell + vec2(0.0, 1.0)), hash_stone(cell + vec2(1.0)), t.x), t.y);
}

void fragment() {
    float across = UV2.x;
    float verge_distance = 1.0 - abs(across);
    float clumping = scatter(world_xz * 3.7);
    float edge_width = mix(0.13, 0.40, clumping) * edge_softness;
    float feather = smoothstep(0.0, edge_width, verge_distance);
    float end = smoothstep(0.0, 0.77, UV2.y);
    float opacity = 1.0;
    float compaction = 0.0;
    if (route_mode == 1) {
        // Twin traffic bands through the aggregate. A thinner scatter at
        // the crown and edges exposes the real grass and soil beneath.
        float axle_offset = abs(abs(across) - 0.49);
        compaction = 1.0 - smoothstep(0.105, 0.30, axle_offset);
        opacity = mix(0.67 + clumping * 0.095, 1.0, compaction);
    } else if (route_mode == 2) {
        compaction = 1.0 - smoothstep(0.27, 0.78, abs(across));
        opacity = mix(0.82, 1.0, compaction);
    } else if (route_mode == 3) {
        opacity = mix(0.27, 0.79, smoothstep(-0.74, 0.76, across * inward));
    }
    // Patches in the old packed surface interrupt periodic tiling while
    // the small displacement of every map keeps its relief aligned.
    float broad = scatter(world_xz * 0.17);
    vec2 warp = vec2(broad, scatter(world_xz * 0.143 + vec2(17.2, 4.4))) - 0.5;
    vec2 tile = (world_xz + warp * 0.24) / tile_metres;
    vec3 photo = texture(gravel_albedo, tile).rgb;
    float value = dot(photo, vec3(0.2126, 0.7152, 0.0722));
    vec3 aggregate = mix(vec3(value), photo, 0.72);
    aggregate *= vec3(0.84, 0.83, 0.79) * mix(0.87, 1.04, broad) * mix(1.0, 0.90, compaction);
    ALBEDO = aggregate;
    ROUGHNESS = mix(0.89, 1.0, texture(gravel_roughness, tile).r);
    NORMAL_MAP = texture(gravel_normal, tile).rgb;
    NORMAL_MAP_DEPTH = mix(0.35, 0.21, compaction);
    AO = mix(1.0, texture(gravel_ao, tile).r, 0.57);
    AO_LIGHT_AFFECT = 0.09;
    METALLIC = 0.0;
    SPECULAR = 0.0;
    ALPHA = feather * end * opacity;
}
