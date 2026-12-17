shader_type spatial;
render_mode diffuse_burley, cull_disabled;

// Perimeter flashing only: keep the existing photographic weathering,
// but blend it with aged zinc rather than letting rust dominate the finish.
uniform sampler2D rust_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rust_roughness : filter_linear_mipmap, repeat_enable;
uniform vec4 zinc_color : source_color = vec4(0.48, 0.49, 0.46, 1.0);
uniform float rust_strength : hint_range(0.0, 1.0) = 0.40;
uniform float texture_scale = 0.78;
varying vec3 world_point;
varying vec3 world_normal;

void vertex() {
    world_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
    vec3 p = world_point * texture_scale;
    vec3 w = pow(abs(normalize(world_normal)), vec3(4.0));
    w /= max(w.x + w.y + w.z, 0.0001);
    vec3 rust = texture(rust_albedo, p.zy).rgb * w.x
        + texture(rust_albedo, p.xz).rgb * w.y
        + texture(rust_albedo, p.xy).rgb * w.z;
    float wear = texture(rust_roughness, p.zy).r * w.x
        + texture(rust_roughness, p.xz).r * w.y
        + texture(rust_roughness, p.xy).r * w.z;
    ALBEDO = mix(zinc_color.rgb, rust * vec3(0.78, 0.81, 0.77), rust_strength);
    ROUGHNESS = mix(0.82, wear, rust_strength * 0.35);
    METALLIC = 0.35;
    SPECULAR = 0.35;
}
