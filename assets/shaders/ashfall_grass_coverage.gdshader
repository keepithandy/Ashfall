shader_type spatial;
render_mode cull_disabled, specular_disabled, world_vertex_coords;
uniform float wind_strength : hint_range(0.0,1.0) = 0.4;
uniform vec2 wind_direction = vec2(0.819,0.574);
uniform vec2 viewer_xz = vec2(0.0);
uniform vec3 fade_distances = vec3(22.0,57.0,120.0);
uniform float ground_integration : hint_range(0.0,1.0) = 0.0;
uniform bool ground_litter = false;
uniform vec3 root_shade : source_color = vec3(0.105,0.223,0.118);
uniform vec3 root_meadow : source_color = vec3(0.186,0.322,0.169);
varying float dry_amount;
varying float root_patch;
varying float woodland_amount;
void vertex() {
    dry_amount = INSTANCE_CUSTOM.x;
    woodland_amount = INSTANCE_CUSTOM.y;
    vec3 root = MODEL_MATRIX[3].xyz;
    root_patch = 0.5+0.5*sin(root.x*0.087+sin(root.z*0.049)*1.7)*sin(root.z*0.071+root.x*0.023);
    float distance_to_viewer = length(root.xz - viewer_xz);
    float cutoff = fade_distances.z;
    if (INSTANCE_CUSTOM.z > 0.75) {
        cutoff = fade_distances.x;
    } else if (INSTANCE_CUSTOM.z > 0.25) {
        cutoff = fade_distances.y;
    }
    // Shrink surplus roots before chunk-tier swaps, without transparent cards.
    float fade_width = min(8.0,cutoff * 0.40);
    float fade = 1.0 - smoothstep(cutoff - fade_width,cutoff,distance_to_viewer);
    float outer = 1.0 - smoothstep(fade_distances.z - min(12.0,fade_distances.z * 0.45),fade_distances.z,distance_to_viewer);
    float scale_factor = min(fade,outer);
    VERTEX = root + (VERTEX - root) * scale_factor;
    // Directional travelling gusts in world space; roots remain planted.
    vec2 direction = normalize(wind_direction);
    vec2 crosswind = vec2(-direction.y,direction.x);
    float phase = dot(root.xz,direction);
    float gust = 0.60 + 0.40 * sin(TIME * 0.55 - phase * 0.11);
    float sway = 0.035 + 0.026 * sin(TIME * 1.7 - phase * 0.42);
    float flutter = 0.009 * sin(TIME * 2.3 + dot(root.xz,crosswind) * 0.6);
    // Fine flutter gradually disappears at distance; slow gusts remain.
    flutter *= 1.0-smoothstep(fade_distances.x,fade_distances.y+0.01,distance_to_viewer);
    VERTEX.xz += (direction * sway * gust + crosswind * flutter) * UV.y * UV.y * wind_strength * INSTANCE_CUSTOM.w * scale_factor;
}
void fragment() {
    vec3 dry_tint = vec3(0.28,0.25,0.13) * mix(0.77,1.0,UV.y);
    vec3 green = COLOR.rgb * mix(vec3(1.0),vec3(0.72,0.82,0.70),woodland_amount);
    vec3 plant = mix(green,dry_tint,clamp(dry_amount,0.0,1.0)*0.72);
    plant *= mix(0.92,1.04,root_patch);
    vec3 root_color = mix(root_shade,root_meadow,root_patch);
    root_color = mix(root_color,vec3(0.16,0.13,0.075),max(woodland_amount,dry_amount)*0.65);
    ALBEDO = ground_litter ? COLOR.rgb : mix(plant,root_color,(1.0-smoothstep(0.0,0.48,UV.y))*ground_integration*0.48);
    // Keep the existing world lights authoritative. A restrained upward
    // normal blend makes thin blades less harsh under low-angle moonlight.
    ROUGHNESS = 1.0;
    METALLIC = 0.0;
    SPECULAR = 0.0;
    NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
    vec3 up_view = normalize((VIEW_MATRIX * vec4(0.0,1.0,0.0,0.0)).xyz);
    if (!ground_litter) {
        NORMAL = normalize(mix(NORMAL,up_view,ground_integration*0.28));
        AO = mix(0.72,1.0,smoothstep(0.0,0.55,UV.y)*ground_integration+(1.0-ground_integration));
    }
}
