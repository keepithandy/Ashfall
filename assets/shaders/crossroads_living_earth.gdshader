shader_type spatial;
render_mode cull_back, diffuse_burley, specular_disabled;

// One grass surface across the village and all four countryside meshes.
uniform sampler2D grass_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_roughness : filter_linear_mipmap, repeat_enable;
uniform sampler2D grass_ao : filter_linear_mipmap, repeat_enable;
uniform sampler2D woodland_mask : hint_default_black, filter_linear, repeat_disable;
uniform vec4 woodland_map_rect = vec4(-180.0, -210.0, 360.0, 420.0);

uniform vec3 shade_green : source_color = vec3(0.105, 0.223, 0.118);
uniform vec3 meadow_green : source_color = vec3(0.186, 0.322, 0.169);
uniform vec3 moss_green : source_color = vec3(0.279, 0.373, 0.187);

varying vec2 ground_position;

void vertex() {
    ground_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

float ground_hash(vec2 p) {
    vec3 q = fract(vec3(p.xyx) * 0.1031);
    q += dot(q, q.yzx + 33.33);
    return fract((q.x + q.y) * q.z);
}

float ground_noise(vec2 p) {
    vec2 cell = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(
        mix(ground_hash(cell), ground_hash(cell + vec2(1.0, 0.0)), f.x),
        mix(ground_hash(cell + vec2(0.0, 1.0)), ground_hash(cell + vec2(1.0, 1.0)), f.x),
        f.y
    );
}

void fragment() {
    vec2 uv = ground_position * 0.5;
    vec2 offset_uv = uv + vec2(0.37, 0.61);
    float large_patch = ground_noise(ground_position * 0.046 + vec2(24.3, 7.5));
    float small_patch = ground_noise(ground_position * 0.19);
    float blend = smoothstep(0.28, 0.72, small_patch);
    vec3 photograph = mix(texture(grass_albedo, uv).rgb, texture(grass_albedo, offset_uv).rgb, blend);
    float detail = dot(photograph, vec3(0.2126, 0.7152, 0.0722));

    float green_patch = smoothstep(0.12, 0.86, mix(large_patch, small_patch, 0.40));
    vec3 palette = mix(shade_green, meadow_green, green_patch);
    palette = mix(palette, moss_green, smoothstep(0.59, 0.93, large_patch) * 0.78);
    vec2 woodland_uv = (ground_position - woodland_map_rect.xy) / woodland_map_rect.zw;
    float canopy = texture(woodland_mask, woodland_uv).r;
    palette = mix(palette, shade_green, canopy * 0.54);

    // Take blade detail from the photograph and keep every patch in the green palette.
    ALBEDO = palette * mix(0.72, 1.18, smoothstep(0.035, 0.56, detail));
    NORMAL_MAP = mix(texture(grass_normal, uv).rgb, texture(grass_normal, offset_uv).rgb, blend);
    NORMAL_MAP_DEPTH = 0.48;
    ROUGHNESS = clamp(texture(grass_roughness, uv).r, 0.74, 1.0);
    AO = mix(1.0, texture(grass_ao, uv).r, 0.37);
}
