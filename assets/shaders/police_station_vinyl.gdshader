shader_type spatial;
render_mode diffuse_burley;
// Aged institutional vinyl, not painted timber. Three separately authored
// seat finishes preserve the original furniture dimensions and collision.
uniform vec3 vinyl_color : source_color = vec3(0.20,0.22,0.16);
instance uniform float wear = 0.45;
varying vec3 point;
varying vec3 face;
float h(vec2 p) {
    vec3 q = fract(vec3(p.xyx)*0.1031);
    q += dot(q,q.yzx+33.33);
    return fract((q.x+q.y)*q.z);
}
float noise2(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f*f*(3.0-2.0*f);
    return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);
}
void vertex() {
    point = VERTEX;
    face = NORMAL;
}
void fragment() {
    vec3 n = abs(normalize(face));
    vec2 p = n.y>max(n.x,n.z) ? point.xz : (n.x>n.z ? point.zy : point.xy);
    float grain = noise2(p*290.0);
    float smooth_wear = 1.0-smoothstep(0.035,0.20,length(p*vec2(1.0,0.86)));
    float scratch = smoothstep(0.74,0.93,noise2(p*vec2(175.0,24.0)))*smoothstep(0.42,0.73,noise2(p*13.0));
    vec3 finish = vinyl_color*mix(0.86,1.11,grain);
    finish = mix(finish,vinyl_color*1.34,smooth_wear*wear*0.45);
    finish = mix(finish,vec3(0.36,0.32,0.24),scratch*wear*0.55);
    ALBEDO = finish;
    ROUGHNESS = clamp(0.86-smooth_wear*wear*0.24+grain*0.04,0.56,0.94);
    SPECULAR = 0.25;
}
