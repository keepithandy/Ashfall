shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

// Crossroads 2.3: continuous textured village soil and surrounding fields.
// World-space mapping preserves scale over both 2m village triangles and
// larger outer-field triangles. Purely visual: no terrain height changes.
// Texture maps are already bundled, CC0 licensed Poly Haven 2K materials.
uniform sampler2D forest_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D forest_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D forest_roughness : filter_linear_mipmap, repeat_enable;
uniform sampler2D concrete_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D concrete_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D concrete_roughness : filter_linear_mipmap, repeat_enable;
uniform sampler2D grass_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_roughness : filter_linear_mipmap, repeat_enable;
uniform sampler2D grass_ao : filter_linear_mipmap, repeat_enable;

uniform vec3 dry_soil_tint : source_color = vec3(0.62, 0.59, 0.51);
uniform vec3 roadside_mud_tint : source_color = vec3(0.50, 0.46, 0.39);
uniform vec3 dead_grass_tint : source_color = vec3(0.39, 0.43, 0.30);
uniform float soil_tile_scale : hint_range(0.03, 1.0) = 0.33;
uniform float grit_tile_scale : hint_range(0.03, 1.0) = 0.27;
uniform float normal_strength : hint_range(0.0, 2.0) = 0.58;
uniform float wetness : hint_range(0.0, 1.0) = 0.20;

varying vec3 world_location;
varying vec3 ground_normal;

void vertex() {
    world_location = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    ground_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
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

float road_center(float z) {
    if (z <= -730.0) { return -3.0; }
    if (z <= -570.0) { return mix(-3.0,-5.0,clamp((z-(-730.0))/160.0,0.0,1.0)); }
    if (z <= -390.0) { return mix(-5.0,-4.0,clamp((z-(-570.0))/180.0,0.0,1.0)); }
    if (z <= -206.0) { return mix(-4.0,-2.0,clamp((z-(-390.0))/184.0,0.0,1.0)); }
    if (z <= -160.0) { return mix(-2.0,-4.0,clamp((z-(-206.0))/46.0,0.0,1.0)); }
    if (z <= -108.0) { return mix(-4.0,-1.0,clamp((z-(-160.0))/52.0,0.0,1.0)); }
    if (z <= -55.0) { return mix(-1.0,2.0,clamp((z-(-108.0))/53.0,0.0,1.0)); }
    if (z <= 9.0) { return mix(2.0,4.0,clamp((z-(-55.0))/64.0,0.0,1.0)); }
    if (z <= 67.0) { return mix(4.0,2.0,clamp((z-(9.0))/58.0,0.0,1.0)); }
    if (z <= 127.0) { return mix(2.0,-3.0,clamp((z-(67.0))/60.0,0.0,1.0)); }
    if (z <= 206.0) { return mix(-3.0,-2.0,clamp((z-(127.0))/79.0,0.0,1.0)); }
    if (z <= 380.0) { return mix(-2.0,1.0,clamp((z-(206.0))/174.0,0.0,1.0)); }
    if (z <= 570.0) { return mix(1.0,-1.0,clamp((z-(380.0))/190.0,0.0,1.0)); }
    if (z <= 730.0) { return mix(-1.0,3.0,clamp((z-(570.0))/160.0,0.0,1.0)); }
    return 3.0;
}

void fragment() {
    vec2 ground = world_location.xz;
    vec2 soil_uv = ground * soil_tile_scale;
    vec2 grit_uv = (ground + vec2(15.7, -11.3)) * grit_tile_scale;

    vec2 warp = vec2(ground_noise(ground*0.075),ground_noise(ground*0.091+vec2(23.1,8.4)))-vec2(0.5);
    float broad = ground_noise((ground+warp*4.0) * 0.035 + vec2(24.3, 7.5));
    float local = ground_noise((ground+warp*1.8) * 0.17);
    float speckle = ground_noise(ground * 0.82 + vec2(9.0, 21.0));
    float patch = clamp(broad * 0.68 + local * 0.32, 0.0, 1.0);
    float vegetation = smoothstep(0.12, 0.53, patch);
    float roadside_axis = road_center(ground.y);
    float near_road = 1.0 - smoothstep(3.8, 8.5, abs(ground.x - roadside_axis));
    vegetation *= (1.0 - near_road * 0.68);

    vec3 forest = texture(forest_albedo, soil_uv).rgb;
    vec3 compacted = texture(concrete_albedo, grit_uv).rgb;
    // All variants have an earthy PBR color even where one imported texture
    // fails to resolve. The broad patch noise keeps areas from turning gray.
    // Preserve photographic texture detail but remove the dead brown cast
    // from the meadow. Green coverage is a separate, broad landscape layer.
    // A 2m photographic mat of flattened blades, leaves and exposed earth.
    // Offset a second sample to break obvious repeated patches without
    // warping the blade scale. Geometry supplies the taller growth.
    vec2 grass_uv = ground*0.5;
    float breakup = smoothstep(0.35,0.72,local);
    vec3 grass_photo = mix(texture(grass_albedo,grass_uv).rgb,
                           texture(grass_albedo,grass_uv+vec2(0.37,0.61)).rgb,breakup);
    float luminance = dot(grass_photo,vec3(0.2126,0.7152,0.0722));
    vec3 grass = mix(vec3(luminance),grass_photo,0.74)*vec3(0.86,0.87,0.80);
    grass *= mix(0.85,1.02,broad);
    vec3 soil = mix(forest * dry_soil_tint, dry_soil_tint*0.48, 0.24);
    vec3 earth = mix(soil,grass,vegetation);
    vec3 mud = mix(compacted * roadside_mud_tint,
                   forest * dry_soil_tint * 0.79, 0.48);
    float gritty = clamp(near_road * 0.50 + (1.0 - vegetation) * 0.06, 0.0, 0.72);
    vec3 color = mix(earth, mud, gritty);
    color *= mix(0.88, 1.07, speckle);
    float slope = smoothstep(0.015,0.13,1.0-abs(normalize(ground_normal).y));
    float runnel = smoothstep(0.61,0.86,ground_noise(vec2(ground.x*1.7,ground.y*0.31)+warp));
    float worn = clamp(near_road*0.38+slope*0.42,0.0,0.70)*runnel;
    color = mix(color,mud*0.82,worn);
    float damp = wetness * max(smoothstep(0.55,0.78,local),worn);
    color *= 1.0 - damp * 0.27;

    ALBEDO = clamp(color, vec3(0.045), vec3(0.78));
    vec3 soil_n = mix(texture(forest_normal, soil_uv).rgb,
                      texture(concrete_normal, grit_uv).rgb, gritty);
    NORMAL_MAP = mix(soil_n,texture(grass_normal,grass_uv).rgb,vegetation*(1.0-gritty));
    NORMAL_MAP_DEPTH = normal_strength;
    float ground_roughness = mix(texture(forest_roughness, soil_uv).r,
                                texture(concrete_roughness, grit_uv).r, gritty);
    ROUGHNESS = clamp(mix(ground_roughness,texture(grass_roughness,grass_uv).r,vegetation*(1.0-gritty)) *
                      (1.0 - damp * 0.25), 0.58, 1.0);
    AO = mix(1.0,texture(grass_ao,grass_uv).r,vegetation*0.48);
    METALLIC = 0.0;
    SPECULAR = 0.10;
}
