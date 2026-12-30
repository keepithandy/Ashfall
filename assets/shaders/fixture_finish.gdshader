shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Object-space coordinates stay attached to a swinging leaf. For baked meshes
// the vertex RGB carries finish and contact shading, A controls surface polish.
uniform sampler2D finish_tile : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 tint : source_color = vec4(1.);
uniform bool timber = false;
uniform bool grain_across = false;
uniform float wear : hint_range(0., 1.) = 0.34;
varying vec3 local;
varying vec3 axis;

void vertex() {
    local = VERTEX;
    axis = abs(NORMAL);
}

void fragment() {
    vec2 p = axis.y > max(axis.x, axis.z) ? local.xz : (axis.x > axis.z ? local.zy : local.xy);
    vec2 st = (grain_across ? p.yx : p) * (timber ? vec2(1.55,0.47) : vec2(1.35));
    vec3 pattern = texture(finish_tile, st).rgb;
    float age = pattern.r - 0.5;
    float gloss = clamp(1.0 - COLOR.a, 0.0, 1.0);
    float n = 1.0 + wear * (0.25 * age - 0.32 * pattern.b);
    vec3 color = COLOR.rgb * tint.rgb;
    if (timber) {
        color *= 1.0 + 0.107 * (pattern.g - 0.5);
    }
    ALBEDO = color * n;
    ROUGHNESS = clamp(0.76 - 0.60 * gloss + 0.32 * age, 0.2, 0.95);
    METALLIC = gloss * 0.48;
    SPECULAR = 0.25 + 0.43 * gloss;
}
