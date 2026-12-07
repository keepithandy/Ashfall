shader_type spatial;
render_mode cull_disabled;

uniform sampler2D diffuse_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D roughness_map : filter_linear_mipmap, repeat_enable;
uniform vec3 paint : source_color = vec3(0.57, 0.58, 0.56);

void fragment() {
    // Keep the photographed wear while the formed roof panels provide relief.
    float wear = dot(texture(diffuse_map, UV).rgb, vec3(0.2126, 0.7152, 0.0722));
    ALBEDO = paint * mix(0.64, 1.04, smoothstep(0.03, 0.54, wear));
    NORMAL_MAP = texture(normal_map, UV).rgb;
    NORMAL_MAP_DEPTH = 0.07;
    ROUGHNESS = mix(0.67, 0.98, texture(roughness_map, UV).r);
    METALLIC = 0.17;
    SPECULAR = 0.20;
}
