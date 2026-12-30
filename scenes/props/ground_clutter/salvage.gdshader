shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform vec4 finish = vec4(0.,.68,.36,0.);
varying vec4 age;
uniform sampler2D base_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bump_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D arm_map : filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color = vec4(.91,.88,.82,1.);
uniform float oxide = .22;
uniform float height = .25;
varying vec3 pos;

void vertex(){
    // The marker is set only by the map's MultiMesh batches. Loose
    // instances in another level use the parent scene's local finish.
    age=abs(INSTANCE_CUSTOM.w-.625)<.01 ? INSTANCE_CUSTOM : finish;
    pos=VERTEX;}

float hash_at(vec2 p){
    vec3 q=fract(p.xyx*vec3(.1124,.1031,.0987));
    q+=dot(q,q.zxy+36.16);
    return fract((q.x+q.z)*q.y);
}
float speck(vec2 p){
    vec2 i=floor(p), a=fract(p);
    a=a*a*(3.-2.*a);
    return mix(mix(hash_at(i),hash_at(i+vec2(1.,0.)),a.x),
               mix(hash_at(i+vec2(0.,1.)),hash_at(i+vec2(1.,1.)),a.x),a.y);
}
void fragment(){
    vec2 uv=UV;
    vec3 source=texture(base_map,uv).rgb;
    vec3 arm=texture(arm_map,uv).rgb;
    float value=dot(source,vec3(.286,.544,.17));
    vec2 p=vec2(pos.x+pos.z*.537,pos.y+pos.z*.226)+fract(age.x*vec2(.751,.419))*1.76;
    float scar=speck(p*vec2(18.6,7.87));
    float dust=speck(p*vec2(64.1,42.19));
    float grit=speck(p*vec2(223.6,153.18));
    float stain=(1.-smoothstep(.03,.19+.226*scar,pos.y/max(.11,height)));
    float damage=clamp(.46*scar+.28*dust+.26*grit+.371*(age.y-.57)+.12*stain,0.,1.);
    vec3 rust=vec3(.334,.202,.124);
    vec3 earth=vec3(.198,.176,.112);
    if(!OUTPUT_IS_SRGB){rust=pow(rust,vec3(2.2));earth=pow(earth,vec3(2.2));}
    vec3 coat=mix(source,vec3(value),.136+age.y*.213)*tint.rgb;
    coat*=.847+.235*dust+.07*grit;
    coat=mix(coat,rust*(.441+.77*grit),smoothstep(.641,.75,damage)*oxide);
    float bloom=stain*.452+smoothstep(.62,.864,damage)*.348;
    coat=mix(coat,earth*(.647+.43*grit),bloom*age.y);
    coat*=1.-.29*stain-.125*age.z;
    ALBEDO=coat*(.61+.39*arm.r);
    NORMAL_MAP=texture(bump_map,uv).rgb;
    NORMAL_MAP_DEPTH=.685;
    if(!FRONT_FACING){NORMAL=-NORMAL;}
    ROUGHNESS=clamp(.479+.467*arm.g+.146*age.y-.281*age.z,.39,.982);
    METALLIC=arm.b*.258*(1.-damage);
    SPECULAR=.19;
}
