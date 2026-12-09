shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D grain_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D roughness_map : filter_linear_mipmap, repeat_enable;
uniform sampler2D ao_map : filter_linear_mipmap, repeat_enable;
uniform vec3 paint_tint : source_color = vec3(0.72,0.73,0.68);
varying vec3 local_point;
varying vec3 local_normal;
void vertex() {
    local_point=VERTEX;
    local_normal=NORMAL;
}
void fragment() {
    vec3 n=abs(local_normal);
    vec2 uv=n.y>max(n.x,n.z) ? local_point.xz : (n.x>n.z ? local_point.zy : local_point.xy);
    uv *= 0.6666667;
    vec3 grain=texture(grain_map,uv).rgb;
    float value=dot(grain,vec3(0.2126,0.7152,0.0722));
    // Opaque paint with photographed wood grain beneath it, not bare red
    // timber multiplied by a paint color. Source pixels remain untouched.
    ALBEDO=paint_tint*mix(0.92,1.02,clamp(value*2.0,0.0,1.0));
    ROUGHNESS=mix(0.78,0.96,texture(roughness_map,uv).r);
    AO=mix(1.0,texture(ao_map,uv).r,0.32);
    AO_LIGHT_AFFECT=0.08;
    SPECULAR=0.16;
}
