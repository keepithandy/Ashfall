shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D plaster_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D plaster_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D plaster_roughness : filter_linear_mipmap, repeat_enable;
uniform sampler2D plaster_ao : filter_linear_mipmap, repeat_enable;
uniform vec4 upper_color : source_color = vec4(0.78,0.75,0.66,1.0);
uniform vec4 lower_color : source_color = vec4(0.48,0.48,0.39,1.0);
uniform int finish_style = 0;
varying vec2 room_uv;
void vertex() {
    room_uv = UV;
}
void fragment() {
    vec2 p = room_uv;
    vec2 detail_uv = p*0.75;
    vec3 photo = texture(plaster_albedo, detail_uv).rgb;
    float band = 1.0-smoothstep(0.93,0.96,p.y);
    vec3 tint = upper_color.rgb;
    if (finish_style == 1 || finish_style == 4) {
        tint = mix(tint, lower_color.rgb, band);
        float rail = smoothstep(0.925,0.93,p.y)*(1.0-smoothstep(0.95,0.955,p.y));
        tint *= 1.0-rail*0.12;
    }
    if (finish_style == 2 || finish_style == 3) {
        vec2 repeat_uv = p*vec2(7.0,4.0);
        float footprint = max(length(dFdx(repeat_uv)),length(dFdy(repeat_uv)));
        float resolved = 1.0-smoothstep(0.30,0.9,footprint);
        float stripe = smoothstep(0.72,0.92,abs(sin(repeat_uv.x*3.14159265)));
        float stem = smoothstep(0.88,0.99,cos(repeat_uv.x*6.2831853));
        float leaf = smoothstep(0.73,0.95,cos(repeat_uv.y*6.2831853+sin(repeat_uv.x*6.2831853)));
        float pattern = finish_style == 2 ? stripe*0.12 : max(stem*0.07,leaf*stem*0.16);
        tint = mix(tint, lower_color.rgb, pattern*resolved);
    }
    float damp = (1.0-smoothstep(0.08,0.56,p.y))*0.12;
    ALBEDO = tint*mix(vec3(0.65),photo,0.72)*(1.0-damp);
    NORMAL_MAP = texture(plaster_normal,detail_uv).rgb;
    NORMAL_MAP_DEPTH = 0.18;
    ROUGHNESS = clamp(texture(plaster_roughness,detail_uv).r,0.82,1.0);
    AO = mix(1.0,texture(plaster_ao,detail_uv).r,0.18);
    SPECULAR = 0.10;
}
