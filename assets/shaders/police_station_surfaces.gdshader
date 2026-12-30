shader_type spatial;
render_mode diffuse_burley;
// Photographic concrete/plaster grain with station-local wear. No time-dependent
// effects, transparent decals, or lighting changes beyond the material response.
uniform sampler2D albedo_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D roughness_map : filter_linear_mipmap, repeat_enable;
uniform sampler2D ao_map : filter_linear_mipmap, repeat_enable;
uniform int surface_kind = 0; // 0 concrete, 1 washroom tile, 2 ceiling
varying vec3 local_point;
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
float stain(vec2 p,vec2 center,vec2 radius,float edge) {
    vec2 q = (p-center)/radius;
    float d = length(q) + (noise2(p*12.0)-0.5)*0.22;
    return 1.0-smoothstep(edge,1.0,d);
}
void vertex() {
    local_point = VERTEX;
}
void fragment() {
    vec2 p = local_point.xz;
    vec2 uv = p*0.65;
    vec3 photo = texture(albedo_map,uv).rgb;
    float coarse = noise2(p*2.6);
    float dust = noise2(p*7.5);
    float damp = 0.0;
    vec3 finish = photo*vec3(0.68,0.68,0.61);
    float rough = max(0.82,texture(roughness_map,uv).r);
    if (surface_kind==0) {
        float rim = 1.0-smoothstep(0.03,0.48,min(7.0-abs(p.x),4.9-abs(p.y)));
        damp = max(stain(p,vec2(-4.5,4.25),vec2(1.1,0.36),0.35),
                   stain(p,vec2(5.5,-3.9),vec2(0.76,0.60),0.25));
        float tracked = (1.0-smoothstep(0.35,1.02,abs(p.x)))*smoothstep(2.0,4.9,p.y);
        finish *= 1.0-0.19*rim*(0.5+0.5*coarse)-0.16*tracked*dust;
        // Worn thresholds and dirt islands, not a uniform grime overlay.
        float records = stain(p,vec2(-5.8,0.65),vec2(0.67,0.55),0.35);
        float staff = stain(p,vec2(-5.35,-3.65),vec2(0.95,0.48),0.32);
        float entry = stain(p,vec2(0.15,4.45),vec2(0.65,0.30),0.25);
        finish *= mix(0.92,1.05,coarse)*(1.0-0.13*records*dust-0.24*staff*dust-0.19*entry*dust);
    } else if (surface_kind==1) {
        vec2 tile = p/0.23;
        vec2 f = fract(tile);
        vec2 edge = min(f,1.0-f);
        float grout = 1.0-smoothstep(0.009,0.023,min(edge.x,edge.y));
        float tile_tint = hash2(floor(tile));
        finish = photo*vec3(0.82,0.84,0.77)*mix(0.84,1.0,tile_tint);
        finish = mix(finish,vec3(0.16,0.17,0.15),grout*0.80);
        damp = max(stain(p,vec2(1.68,-1.0),vec2(0.8,0.50),0.25),
                   stain(p,vec2(1.85,0.85),vec2(0.55,0.75),0.4));
        rough = mix(0.62,0.96,grout);
    } else {
        finish = photo*vec3(0.72,0.70,0.64);
        damp = max(stain(p,vec2(-5.4,-4.1),vec2(1.1,0.65),0.45),
                   stain(p,vec2(4.3,4.25),vec2(0.8,0.42),0.38));
        float ring = stain(p,vec2(-5.4,-4.1),vec2(1.1,0.65),0.8)
                   - stain(p,vec2(-5.4,-4.1),vec2(0.91,0.53),0.75);
        finish *= 1.0-max(0.0,ring)*0.22;
    }
    finish = mix(finish,finish*vec3(0.55,0.54,0.41),damp*(0.42+0.35*coarse));
    vec3 base = surface_kind==2 ? vec3(0.5,0.50,0.47) : vec3(0.33,0.335,0.34);
    ALBEDO = mix(finish,base,surface_kind==0 ? 0.21 : 0.32);
    NORMAL_MAP = texture(normal_map,uv).rgb;
    NORMAL_MAP_DEPTH = surface_kind==1 ? 0.095 : 0.17;
    AO = mix(1.0,texture(ao_map,uv).r,0.48);
    AO_LIGHT_AFFECT = 0.14;
    ROUGHNESS = rough;
    SPECULAR = surface_kind==1 ? 0.22 : 0.10;
}
