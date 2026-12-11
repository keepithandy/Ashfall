shader_type spatial;
render_mode diffuse_burley, specular_disabled;
#include "res://assets/shaders/woodland/woodland_wind.gdshaderinc"
uniform sampler2D bark_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bark_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bark_roughness : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bark_ao : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 bark_tint : source_color = vec3(0.72,0.69,0.63);
uniform float birch_bark : hint_range(0.0,1.0) = 0.0;
uniform float wind_strength : hint_range(0.0,1.0) = 0.7;
varying vec3 bark_pos;
varying vec3 bark_n;
varying mat3 bark_to_view;
void vertex() {
    bark_pos = VERTEX;
    bark_n = NORMAL;
    bark_to_view = mat3(MODELVIEW_MATRIX);
    VERTEX += woodland_bend(VERTEX,MODEL_MATRIX,TIME,wind_strength);
}
vec3 weights(vec3 n) {
    vec3 w = pow(abs(n),vec3(4.0));
    return w/max(dot(w,vec3(1.0)),0.0001);
}
vec3 sample_triplanar(sampler2D tex,vec3 p,vec3 w) {
    return texture(tex,p.zy).rgb*w.x+texture(tex,p.xz).rgb*w.y+texture(tex,p.xy).rgb*w.z;
}
void fragment() {
    vec3 n = normalize(bark_n);
    vec3 w = weights(n);
    vec3 raw = sample_triplanar(bark_albedo,bark_pos,w);
    float bands = smoothstep(0.90,0.99,sin(bark_pos.y*51.0+sin(bark_pos.x*13.0)*1.1));
    vec3 peeling = mix(vec3(0.38,0.27,0.19),vec3(0.59,0.44,0.31),raw.r)*(1.0-bands*0.32);
    ALBEDO = mix(raw*bark_tint,peeling,birch_bark)*COLOR.rgb;
    ROUGHNESS = sample_triplanar(bark_roughness,bark_pos,w).r;
    AO = sample_triplanar(bark_ao,bark_pos,w).r;
    AO_LIGHT_AFFECT = 0.12;
    // Blend tangent perturbations in object space, preserving the original
    // mesh normal instead of replacing it with the projection axes.
    vec2 nx = texture(bark_normal,bark_pos.zy).xy*2.0-1.0;
    vec2 ny = texture(bark_normal,bark_pos.xz).xy*2.0-1.0;
    vec2 nz = texture(bark_normal,bark_pos.xy).xy*2.0-1.0;
    vec3 bump = vec3(0.0,nx.y,nx.x)*w.x+vec3(ny.x,0.0,ny.y)*w.y+vec3(nz.x,nz.y,0.0)*w.z;
    bump -= n*dot(bump,n);
    NORMAL = normalize(transpose(inverse(bark_to_view))*normalize(n+bump*0.65));
}
