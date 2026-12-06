shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, specular_disabled;

// A thin visual overlay on actual plaster faces. The underlying photographic
// PBR material remains intact; no geometry displacement or new collision.
varying vec3 world_point;
varying float floor_height;
float hash21(vec2 p) {
    vec3 q=fract(vec3(p.xyx)*0.1031);
    q+=dot(q,q.yzx+33.33);
    return fract((q.x+q.y)*q.z);
}
float noise2(vec2 p) {
    vec2 f=fract(p);
    vec2 c=floor(p);
    f=f*f*(3.0-2.0*f);
    return mix(mix(hash21(c),hash21(c+vec2(1,0)),f.x),
               mix(hash21(c+vec2(0,1)),hash21(c+vec2(1,1)),f.x),f.y);
}
void vertex() {
    world_point=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
    floor_height=VERTEX.y;
}
void fragment() {
    float broad=noise2(world_point.xz*2.1+vec2(17.3,4.8));
    float fine=noise2(vec2((world_point.x+world_point.z)*12.0,world_point.y*9.0));
    float vertical=noise2(vec2((world_point.x+world_point.z)*5.5,world_point.y*0.62));
    float damp=(1.0-smoothstep(0.15,0.48+broad*0.68,floor_height))*smoothstep(0.28,0.77,broad+fine*0.16);
    float leak=smoothstep(0.68,0.90,vertical)*smoothstep(1.0,2.5,floor_height)*0.45;
    float flake=smoothstep(0.76,0.91,fine*0.62+broad*0.38)*0.45;
    vec3 grime=mix(vec3(0.20,0.17,0.12),vec3(0.24,0.26,0.19),broad);
    ALBEDO=mix(grime,vec3(0.40,0.37,0.31),flake);
    ROUGHNESS=0.98;
    ALPHA=clamp(damp*0.36+leak*0.32+flake*0.13,0.0,0.34);
}
