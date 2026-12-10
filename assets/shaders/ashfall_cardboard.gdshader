shader_type spatial;
render_mode diffuse_burley;
// Original procedural kraft-paper finish. Coordinates follow the shared
// bevelled carton mesh, so resizing a prop does not move the tape or label.
varying vec3 carton_pos;
varying vec3 carton_normal;

float hash3(vec3 p) {
    p = fract(p * 0.1031);
    p += dot(p, p.yzx + 33.33);
    return fract((p.x + p.y) * p.z);
}
float noise3(vec3 p) {
    vec3 i = floor(p);
    vec3 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(mix(hash3(i), hash3(i+vec3(1,0,0)), f.x),
                   mix(hash3(i+vec3(0,1,0)), hash3(i+vec3(1,1,0)), f.x), f.y),
               mix(mix(hash3(i+vec3(0,0,1)), hash3(i+vec3(1,0,1)), f.x),
                   mix(hash3(i+vec3(0,1,1)), hash3(i+vec3(1,1,1)), f.x), f.y), f.z);
}
void vertex() {
    carton_pos = VERTEX / vec3(0.44, 0.30, 0.39) + vec3(0.5);
    carton_normal = NORMAL;
}
void fragment() {
    vec3 p = carton_pos;
    vec3 n = normalize(carton_normal);
    float fibre = noise3(p * vec3(310.0, 160.0, 310.0));
    float mottling = noise3(p * 8.0);
    float damp = (1.0 - smoothstep(0.0, 0.28, p.y)) * noise3(p * 13.0);
    vec3 paper = vec3(0.39, 0.255, 0.135) * (0.82 + 0.22 * mottling + 0.12 * fibre);
    paper = mix(paper, vec3(0.18, 0.12, 0.065), damp * 0.45);
    float top = smoothstep(0.45, 0.85, n.y);
    float end_face = smoothstep(0.45, 0.85, abs(n.z));
    float edge = min(min(p.x,1.0-p.x), min(p.z,1.0-p.z));
    float abrasion = (1.0-smoothstep(0.0,0.035,edge))*top;
    paper = mix(paper, vec3(0.48,0.33,0.19), abrasion*0.28);
    float strip = 1.0-smoothstep(0.073,0.085,abs(p.x-0.5));
    float tape = strip * max(top, end_face*smoothstep(0.67,0.71,p.y));
    float seam = (1.0-smoothstep(0.003,0.007,abs(p.x-0.5))) * top;
    vec3 adhesive = vec3(0.44,0.33,0.18) * (0.88+0.17*mottling);
    paper = mix(paper, adhesive, tape*0.9);
    paper *= 1.0 - seam*0.25;
    // A faded shipping slip with broken rules and barcode on the front.
    float front = smoothstep(0.65,0.92,n.z);
    float slip = front*step(0.12,p.x)*step(p.x,0.40)*step(0.24,p.y)*step(p.y,0.58);
    float row = floor(p.y*43.0);
    float rule = (1.0-smoothstep(0.07,0.19,abs(fract(p.y*43.0)-0.5)))*
        step(0.15,p.x)*step(p.x,0.31+0.055*hash3(vec3(row,1,2)))*step(0.40,p.y);
    float barcode = step(0.42,hash3(vec3(floor(p.x*135.0),2,1)))*
        step(0.15,p.x)*step(p.x,0.36)*step(0.28,p.y)*step(p.y,0.37);
    vec3 slip_color = mix(vec3(0.57,0.53,0.43),vec3(0.17,0.15,0.12),max(rule,barcode)*0.78);
    ALBEDO = mix(paper,slip_color,slip*(0.87+0.07*fibre));
    ROUGHNESS = mix(0.96,0.63,tape);
    SPECULAR = mix(0.12,0.25,tape);
}
