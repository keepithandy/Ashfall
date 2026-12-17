shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D enamel_albedo : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D enamel_roughness : repeat_enable, filter_linear_mipmap;
uniform sampler2D enamel_normal : hint_normal, repeat_enable, filter_linear_mipmap;
uniform vec4 paint_color : source_color = vec4(0.40,0.44,0.40,1.0);
uniform float half_width = 0.507;
uniform float wear = 0.65;
uniform bool frame = false;
uniform float height_origin = 1.0725;
varying vec3 local_pos;
varying vec3 local_normal;
float hash2(vec2 p) {
    return fract(sin(dot(p, vec2(127.1,311.7))) * 43758.5453);
}
float n2(vec2 p) {
    vec2 i=floor(p), f=fract(p);
    vec2 u=f*f*(3.0-2.0*f);
    return mix(mix(hash2(i),hash2(i+vec2(1,0)),u.x),
               mix(hash2(i+vec2(0,1)),hash2(i+vec2(1,1)),u.x),u.y);
}
void vertex() {
    local_pos=VERTEX;
    local_normal=NORMAL;
}
void fragment() {
    vec3 an=abs(normalize(local_normal));
    vec2 p=an.x>an.z?local_pos.zy:local_pos.xy;
    if(an.y>max(an.x,an.z)){p=local_pos.xz;}
    float h=local_pos.y+height_origin;
    float mottled=n2(p*13.0);
    float grain=n2(p*135.0);
    float broad=n2(p*3.3);
    float edge=1.0-smoothstep(0.002,0.036,abs(abs(local_pos.x)-half_width));
    if(frame){edge=max(edge,0.55);}
    float foot=1.0-smoothstep(0.10,0.65+broad*0.24,h);
    float drip=smoothstep(0.67,0.90,n2(p*vec2(33.0,1.35)))*smoothstep(0.30,0.68,broad);
    float hand=frame?0.0:exp(-dot((local_pos.xy-vec2(half_width-0.085,-0.05))*vec2(7.0,3.5),(local_pos.xy-vec2(half_width-0.085,-0.05))*vec2(7.0,3.5)));
    float rust=smoothstep(0.64,0.83,mottled*0.62+grain*0.26+edge*0.16+foot*0.24)*wear;
    float scratch=smoothstep(0.82,0.96,n2(p*vec2(190.0,8.0)))*smoothstep(0.46,0.70,mottled+edge*0.22+foot*0.20)*wear;
    vec3 enamel=texture(enamel_albedo,p*1.35).rgb*paint_color.rgb*(0.79+0.34*broad+0.15*mottled);
    enamel*=1.0-wear*(foot*0.23+drip*0.30+hand*0.14);
    vec3 primer=mix(vec3(0.12,0.075,0.047),vec3(0.32,0.18,0.083),grain);
    ALBEDO=mix(mix(enamel,primer,rust*0.80),vec3(0.27,0.26,0.22),scratch*0.45);
    ROUGHNESS=clamp(0.56+texture(enamel_roughness,p*1.35).r*0.34+rust*0.18-hand*0.16,0.35,1.0);
    METALLIC=mix(0.08,0.28,scratch);
    SPECULAR=0.27;
    NORMAL_MAP=texture(enamel_normal,UV*1.35).rgb;
    NORMAL_MAP_DEPTH=0.24;
}
