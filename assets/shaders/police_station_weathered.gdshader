shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D albedo_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D roughness_map : filter_linear_mipmap, repeat_enable;
uniform sampler2D ao_map : filter_linear_mipmap, repeat_enable;
uniform float center_height = 1.425;
uniform float exterior = 0.0;
uniform float tile_scale = 0.65;
uniform float room_wear = 0.5;
uniform float height_correction = 0.0;
varying vec3 world_point;
varying vec3 wall_normal;
varying float station_height;
float hash2(vec2 p) {
    vec3 q = fract(vec3(p.xyx)*0.1031);
    q += dot(q,q.yzx+33.33);
    return fract((q.x+q.y)*q.z);
}
float noise2(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f*f*(3.0-2.0*f);
    return mix(mix(hash2(i),hash2(i+vec2(1,0)),f.x),
        mix(hash2(i+vec2(0,1)),hash2(i+vec2(1,1)),f.x),f.y);
}
void vertex() {
    world_point = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
    wall_normal = normalize(MODEL_NORMAL_MATRIX*NORMAL);
    station_height = VERTEX.y+center_height+height_correction;
}
void fragment() {
    vec3 n = abs(normalize(wall_normal));
    vec2 p = n.x>n.z ? world_point.zy : world_point.xy;
    if (n.y>max(n.x,n.z)) { p = world_point.xz; }
    vec2 uv = p*tile_scale;
    vec3 photo = texture(albedo_map,uv).rgb;
    float broad = noise2(p*vec2(1.8,1.1));
    float grain = noise2(p*23.0);
    float mottled = noise2(p*5.5+vec2(broad*2.0));
    float damp_height = 0.18 + broad*(0.38+room_wear*0.69);
    float damp = (1.0-smoothstep(0.12,damp_height,station_height))*smoothstep(0.24,0.71,mottled);
    float streak = smoothstep(0.66,0.88,noise2(p*vec2(13.5,0.7)))*smoothstep(0.22,0.64,broad);
    float chips = smoothstep(0.61,0.77,mottled*0.73+grain*0.27);
    float lower = 1.0-smoothstep(1.13+broad*0.025,1.15+broad*0.025,station_height);
    // Softer interior distemper with a blue-grey dado. Preserve the masonry outside.
    vec3 wall = mix(vec3(0.70), photo, 0.24);
    vec3 plaster = wall*mix(vec3(0.916,0.887,0.815),vec3(0.552,0.642,0.680),lower);
    // Flaking is clustered near humid corners and the old dado boundary.
    float edge_wear = 1.0-smoothstep(0.025,0.10,abs(station_height-1.14));
    float peeling = smoothstep(0.71-room_wear*0.07,0.82-room_wear*0.07,mottled*0.78+grain*0.22+edge_wear*0.10);
    vec3 exposed = wall*vec3(0.73,0.69,0.60);
    plaster = mix(plaster,exposed,max(chips*0.22,peeling*0.37));
    vec3 brick = photo*vec3(0.78,0.75,0.70);
    brick = mix(brick,photo*vec3(0.61,0.65,0.57),broad*0.30);
    vec3 finish = mix(plaster,brick,exterior);
    // Patchy green growth is confined to moist exterior masonry at grade.
    float colonized = smoothstep(0.43,0.72,mottled*0.65+grain*0.35);
    float moss = exterior*(1.0-smoothstep(0.06,0.42+broad*0.21,station_height))*colonized*room_wear;
    finish = mix(finish,vec3(0.11,0.15,0.075)*(0.72+0.36*grain),moss*0.78);
    float staining = mix(0.32,1.0,exterior);
    finish *= mix(1.0,0.63-room_wear*0.14,damp*staining)*mix(1.0,0.88-room_wear*0.20,streak*staining);
    ALBEDO = finish;
    NORMAL_MAP = texture(normal_map,uv).rgb;
    NORMAL_MAP_DEPTH = mix(0.075,0.33,exterior);
    ROUGHNESS = max(0.82,texture(roughness_map,uv).r);
    AO = mix(1.0,texture(ao_map,uv).r,mix(0.18,0.55,exterior));
    AO_LIGHT_AFFECT = 0.1;
    SPECULAR = 0.12;
}
