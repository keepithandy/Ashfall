shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D albedo_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D roughness_map : filter_linear_mipmap, repeat_enable;
uniform sampler2D ao_map : filter_linear_mipmap, repeat_enable;
uniform vec3 paint_tint : source_color = vec3(0.91,0.89,0.82);
uniform float outdoor = 0.0;
varying vec3 world_point;
varying float height_above_foundation;
void vertex() {
    world_point = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
    height_above_foundation = VERTEX.y;
}
float hash2(vec2 p) {
    vec3 q=fract(vec3(p.xyx)*0.1031);
    q+=dot(q,q.yzx+33.33);
    return fract((q.x+q.y)*q.z);
}
float noise2(vec2 p) {
    vec2 cell=floor(p), f=fract(p);
    f=f*f*(3.0-2.0*f);
    return mix(mix(hash2(cell),hash2(cell+vec2(1,0)),f.x),
               mix(hash2(cell+vec2(0,1)),hash2(cell+vec2(1,1)),f.x),f.y);
}
void fragment() {
    vec3 photo=texture(albedo_map,UV).rgb;
    float variation=noise2(world_point.xz*0.67+world_point.y*vec2(0.31,0.19));
    // Actual paint grain stays at its photographed 2m scale. Wear is localized
    // at the plinth/skirting instead of repeating broad dirt stripes all over.
    float splash=(1.0-smoothstep(0.16,0.38+variation*0.30,height_above_foundation));
    splash *= mix(0.045,0.18,outdoor)*smoothstep(0.22,0.70,variation);
    vec3 finish=photo*paint_tint*mix(0.96,1.02,variation);
    ALBEDO=mix(finish,finish*vec3(0.51,0.50,0.43),splash);
    NORMAL_MAP=texture(normal_map,UV).rgb;
    NORMAL_MAP_DEPTH=0.20;
    ROUGHNESS=max(0.84,texture(roughness_map,UV).r);
    AO=mix(1.0,texture(ao_map,UV).r,0.55);
    AO_LIGHT_AFFECT=0.08;
    SPECULAR=0.10;
}
