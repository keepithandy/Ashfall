shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D albedo_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rough_map : filter_linear_mipmap, repeat_enable;
uniform sampler2D ao_map : filter_linear_mipmap, repeat_enable;
varying vec2 board_uv;
void vertex() {
    vec3 world = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
    board_uv = world.xz*0.5;
    // Floor panels are horizontal. Explicit tangents keep the photographed
    // grain's normal aligned with the world-space board direction.
    TANGENT = (inverse(MODEL_MATRIX)*vec4(1,0,0,0)).xyz;
    BINORMAL = (inverse(MODEL_MATRIX)*vec4(0,0,1,0)).xyz;
}
void fragment() {
    vec3 photo = texture(albedo_map,board_uv).rgb;
    float gray = dot(photo,vec3(0.2126,0.7152,0.0722));
    ALBEDO = mix(vec3(gray),photo,0.42)*vec3(0.72,0.75,0.76);
    NORMAL_MAP = texture(normal_map,board_uv).rgb;
    NORMAL_MAP_DEPTH = 0.28;
    ROUGHNESS = clamp(texture(rough_map,board_uv).r,0.72,1.0);
    AO = texture(ao_map,board_uv).r;
    AO_LIGHT_AFFECT = 0.08;
    SPECULAR = 0.18;
}
