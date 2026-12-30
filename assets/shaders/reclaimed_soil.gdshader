shader_type spatial;
render_mode diffuse_burley, specular_disabled;
// Only the irregular planted footprint. Vertex alpha tapers into the village
// ground and follows the cleared walk, the other weights control silt and shade.
uniform sampler2D litter : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D silt : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rough_ground : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

void fragment() {
    vec3 grass = texture(litter, UV * 0.51).rgb;
    vec3 clay = texture(silt, UV * 0.77).rgb;
    vec3 soil = clay * vec3(0.36,0.267,0.165);
    vec3 cover = grass * vec3(0.64,0.70,0.405);
    float cover_mix = smoothstep(0.07,0.89,COLOR.g+grass.g*0.25);
    ALBEDO = mix(soil,cover,cover_mix)*mix(0.58,1.0,COLOR.r);
    ALPHA = smoothstep(0.08,0.98,COLOR.a+(grass.g-0.34)*0.78*min(COLOR.a*3.0,1.0));
    NORMAL_MAP = texture(rough_ground, UV * 0.51).rgb;
    NORMAL_MAP_DEPTH = 0.66;
    ROUGHNESS = 0.98;
}
