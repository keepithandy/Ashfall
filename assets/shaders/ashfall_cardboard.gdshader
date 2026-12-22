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
    float fibre = noise3(p * vec3(390.0, 190.0, 390.0));
    float mottling = noise3(p * 8.0);
    float damp = (1.0 - smoothstep(0.0, 0.28, p.y)) * noise3(p * 13.0);
    vec3 paper = vec3(0.36, 0.265, 0.165) * (0.91 + 0.12 * mottling + 0.15 * fibre);
    paper = mix(paper, vec3(0.18, 0.12, 0.065), damp * 0.45);
    float top = smoothstep(0.45, 0.85, n.y);
    float end_face = smoothstep(0.45, 0.85, abs(n.z));
    float edge = min(min(p.x,1.0-p.x), min(p.z,1.0-p.z));
    float abrasion = (1.0-smoothstep(0.0,0.035,edge))*top;
    paper = mix(paper, vec3(0.48,0.33,0.19), abrasion*0.28);
    // Compressed corners and worn fold lines, without changing mesh bounds.
    float vertical_edge = (1.0-smoothstep(0.005,0.035,min(min(p.x,1.0-p.x),min(p.z,1.0-p.z))));
    float corner = vertical_edge * (1.0-smoothstep(0.015,0.055,edge)) * (1.0-abs(n.y));
    float rim = (1.0-smoothstep(0.006,0.025,min(p.y,1.0-p.y))) * (1.0-top);
    paper = mix(paper,vec3(0.48,0.36,0.23),clamp((corner*0.22+rim*0.35)*(0.45+0.55*fibre),0.0,1.0));
    // Irregular handling scuffs and water tide marks on the lower sidewalls.
    float side = 1.0 - smoothstep(0.25, 0.85, abs(n.y));
    float tide_height = 0.11 + 0.075 * noise3(vec3(p.x * 11.0, 2.0, p.z * 11.0));
    float tide = (1.0 - smoothstep(0.006, 0.023, abs(p.y - tide_height))) * side * mottling;
    float scuff = smoothstep(0.65, 0.85, noise3(p * vec3(24.0, 75.0, 24.0))) * side * (0.35 + 0.65 * vertical_edge);
    paper = mix(paper, vec3(0.24, 0.17, 0.10), tide * 0.20);
    paper = mix(paper, vec3(0.45, 0.34, 0.22), scuff * 0.23);
    float strip = 1.0-smoothstep(0.073,0.085,abs(p.x-0.5));
    float tape = strip * max(top, end_face*smoothstep(0.67,0.71,p.y));
    float seam = (1.0-smoothstep(0.003,0.007,abs(p.x-0.5))) * top;
    vec3 adhesive = vec3(0.43,0.32,0.19) * (0.94+0.10*mottling);
    paper = mix(paper, adhesive, tape*0.9);
    float tape_edge = smoothstep(0.067,0.074,abs(p.x-0.5)) * strip * max(top,end_face*smoothstep(0.67,0.71,p.y));
    paper *= 1.0 - seam*0.19 - tape_edge*0.09;
    // A faded shipping slip with broken rules and barcode on the front.
    float front = smoothstep(0.65,0.92,n.z);
    float slip = front*step(0.12,p.x)*step(p.x,0.40)*step(0.24,p.y)*step(p.y,0.58);
    float row = floor(p.y*43.0);
    float rule = (1.0-smoothstep(0.07,0.19,abs(fract(p.y*43.0)-0.5)))*
        step(0.15,p.x)*step(p.x,0.31+0.055*hash3(vec3(row,1,2)))*step(0.40,p.y);
    float barcode = step(0.42,hash3(vec3(floor(p.x*135.0),2,1)))*
        step(0.15,p.x)*step(p.x,0.36)*step(0.28,p.y)*step(p.y,0.37);
    vec3 slip_color = mix(vec3(0.57,0.53,0.43),vec3(0.17,0.15,0.12),max(rule,barcode)*0.78);
    ALBEDO = mix(paper,slip_color,slip*(0.91+0.05*fibre));
    ROUGHNESS = mix(0.89 + 0.09 * fibre, 0.44 + 0.10 * mottling, tape);
    SPECULAR = mix(0.12,0.32,tape);
}
