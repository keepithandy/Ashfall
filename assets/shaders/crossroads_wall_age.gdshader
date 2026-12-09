shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, specular_disabled;

// A thin visual overlay on actual plaster faces. The underlying photographic
// PBR material remains intact; no geometry displacement or new collision.
uniform float exposure : hint_range(0.0,1.0) = 0.7;
varying vec3 world_point;
varying float floor_height;
varying vec3 sill_mask;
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
    sill_mask=vec3(UV2,COLOR.r);
}
void fragment() {
    float broad=noise2(world_point.xz*2.1+vec2(17.3,4.8));
    float fine=noise2(vec2((world_point.x+world_point.z)*12.0,world_point.y*9.0));
    float vertical=noise2(vec2((world_point.x+world_point.z)*5.5,world_point.y*0.62));
    // World-scale capillary rise and narrow runoff streaks, with different
    // patterns on perpendicular walls. Local height preserves floor alignment.
    vec3 normal_world = normalize((INV_VIEW_MATRIX * vec4(NORMAL,0.0)).xyz);
    float along = abs(normal_world.x)>abs(normal_world.z) ? world_point.z : world_point.x;
    float rivulet = noise2(vec2(along*9.0,world_point.y*0.37));
    float chips = noise2(vec2(along*24.0,world_point.y*21.0));
    float moss = (1.0-smoothstep(0.08,0.48+broad*0.25,floor_height))*smoothstep(0.37,0.75,broad*0.7+fine*0.3);
    float damp=(1.0-smoothstep(0.15,0.48+broad*0.68,floor_height))*smoothstep(0.28,0.77,broad+fine*0.16);
    float leak=smoothstep(0.68,0.90,vertical)*smoothstep(1.0,2.5,floor_height)*0.45;
    float flake=smoothstep(0.76,0.91,fine*0.62+broad*0.38)*0.45;
    vec3 grime=mix(vec3(0.20,0.17,0.12),vec3(0.24,0.26,0.19),broad);
    float runoff = smoothstep(0.70,0.91,rivulet)*smoothstep(0.45,1.5,floor_height);
    float sill_runoff=0.0;
    if (sill_mask.z>0.001) {
        float drop=sill_mask.y-floor_height;
        float drift=(rivulet-0.5)*sill_mask.z*0.35;
        float streak=1.0-smoothstep(sill_mask.z*0.12,sill_mask.z,abs(UV.x-sill_mask.x+drift));
        sill_runoff=streak*smoothstep(0.0,0.04,drop)*(1.0-smoothstep(0.35,0.95,drop));
        sill_runoff*=mix(0.55,1.0,fine);
    }
    float exposed = smoothstep(0.77,0.91,chips*0.70+broad*0.30);
    vec3 patina = mix(grime,vec3(0.10,0.15,0.075),moss);
    patina = mix(patina,vec3(0.39,0.33,0.26),max(flake,exposed)*0.8);
    ALBEDO = mix(patina,vec3(0.12,0.13,0.095),sill_runoff*0.7);
    ROUGHNESS = 0.98;
    ALPHA = clamp((damp*0.36+leak*0.32+flake*0.13+moss*0.26+runoff*0.15+exposed*0.11+sill_runoff*0.29)*mix(0.65,1.25,exposure),0.0,0.48);
}
