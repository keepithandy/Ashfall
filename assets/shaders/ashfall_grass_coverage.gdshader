shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform float wind_strength : hint_range(0.0,1.0) = 0.4;
void vertex() {
    vec3 p = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
    float tip = UV.y * UV.y;
    float gust = 0.65 + 0.35 * sin(TIME * 0.32 + p.x * 0.08 + p.z * 0.12);
    VERTEX.x += sin(TIME * 1.1 + p.x * 0.34 + p.z * 0.19) * tip * 0.065 * wind_strength * gust;
    VERTEX.z += cos(TIME * 0.82 + p.z * 0.29) * tip * 0.035 * wind_strength;
}
void fragment() {
    ALBEDO = COLOR.rgb;
    ROUGHNESS = 1.0;
    METALLIC = 0.0;
    SPECULAR = 0.0;
    NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
}
