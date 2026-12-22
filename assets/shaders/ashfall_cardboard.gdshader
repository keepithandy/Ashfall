shader_type spatial;
render_mode diffuse_burley;
// Original procedural kraft-paper finish. Coordinates follow the shared
// bevelled carton mesh, so resizing a prop does not move the tape or label.
uniform sampler2D shipping_label : source_color, filter_linear_mipmap, repeat_disable;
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
float label_print(vec2 uv) {
    float ink = 0.0;
    if (uv.x >= 0.055 && uv.x < 0.9450000000000001 && uv.y >= 0.07 && uv.y < 0.14500000000000002) {
        vec2 cell = (uv-vec2(0.055,0.07))/vec2(0.89,0.075)*vec2(114.0,7.0);
        int letter = int(cell.x)/6;
        int col = int(cell.x)%6;
        int row = int(cell.y);
        int bits = 0;
        if (letter == 0) { int rows[7] = int[7](17,25,21,19,17,17,17); bits = rows[clamp(row,0,6)]; }
        if (letter == 1) { int rows[7] = int[7](14,17,17,17,17,17,14); bits = rows[clamp(row,0,6)]; }
        if (letter == 2) { int rows[7] = int[7](30,17,17,30,20,18,17); bits = rows[clamp(row,0,6)]; }
        if (letter == 3) { int rows[7] = int[7](31,4,4,4,4,4,4); bits = rows[clamp(row,0,6)]; }
        if (letter == 4) { int rows[7] = int[7](17,17,17,31,17,17,17); bits = rows[clamp(row,0,6)]; }
        if (letter == 5) { int rows[7] = int[7](16,16,16,16,16,16,31); bits = rows[clamp(row,0,6)]; }
        if (letter == 6) { int rows[7] = int[7](31,4,4,4,4,4,31); bits = rows[clamp(row,0,6)]; }
        if (letter == 7) { int rows[7] = int[7](17,25,21,19,17,17,17); bits = rows[clamp(row,0,6)]; }
        if (letter == 8) { int rows[7] = int[7](31,16,16,30,16,16,31); bits = rows[clamp(row,0,6)]; }
        if (letter == 9) { int rows[7] = int[7](0,0,0,0,0,0,0); bits = rows[clamp(row,0,6)]; }
        if (letter == 10) { int rows[7] = int[7](16,16,16,16,16,16,31); bits = rows[clamp(row,0,6)]; }
        if (letter == 11) { int rows[7] = int[7](14,17,17,17,17,17,14); bits = rows[clamp(row,0,6)]; }
        if (letter == 12) { int rows[7] = int[7](15,16,16,23,17,17,15); bits = rows[clamp(row,0,6)]; }
        if (letter == 13) { int rows[7] = int[7](31,4,4,4,4,4,31); bits = rows[clamp(row,0,6)]; }
        if (letter == 14) { int rows[7] = int[7](15,16,16,14,1,1,30); bits = rows[clamp(row,0,6)]; }
        if (letter == 15) { int rows[7] = int[7](31,4,4,4,4,4,4); bits = rows[clamp(row,0,6)]; }
        if (letter == 16) { int rows[7] = int[7](31,4,4,4,4,4,31); bits = rows[clamp(row,0,6)]; }
        if (letter == 17) { int rows[7] = int[7](15,16,16,16,16,16,15); bits = rows[clamp(row,0,6)]; }
        if (letter == 18) { int rows[7] = int[7](15,16,16,14,1,1,30); bits = rows[clamp(row,0,6)]; }
        if (col < 5) { ink = max(ink,float((bits >> (4-col)) & 1)); }
    }
    if (uv.x >= 0.055 && uv.x < 0.7250000000000001 && uv.y >= 0.17 && uv.y < 0.21500000000000002) {
        vec2 cell = (uv-vec2(0.055,0.17))/vec2(0.67,0.045)*vec2(96.0,7.0);
        int letter = int(cell.x)/6;
        int col = int(cell.x)%6;
        int row = int(cell.y);
        int bits = 0;
        if (letter == 0) { int rows[7] = int[7](30,17,17,30,20,18,17); bits = rows[clamp(row,0,6)]; }
        if (letter == 1) { int rows[7] = int[7](31,16,16,30,16,16,31); bits = rows[clamp(row,0,6)]; }
        if (letter == 2) { int rows[7] = int[7](15,16,16,23,17,17,15); bits = rows[clamp(row,0,6)]; }
        if (letter == 3) { int rows[7] = int[7](31,4,4,4,4,4,31); bits = rows[clamp(row,0,6)]; }
        if (letter == 4) { int rows[7] = int[7](14,17,17,17,17,17,14); bits = rows[clamp(row,0,6)]; }
        if (letter == 5) { int rows[7] = int[7](17,25,21,19,17,17,17); bits = rows[clamp(row,0,6)]; }
        if (letter == 6) { int rows[7] = int[7](14,17,17,31,17,17,17); bits = rows[clamp(row,0,6)]; }
        if (letter == 7) { int rows[7] = int[7](16,16,16,16,16,16,31); bits = rows[clamp(row,0,6)]; }
        if (letter == 8) { int rows[7] = int[7](0,0,0,0,0,0,0); bits = rows[clamp(row,0,6)]; }
        if (letter == 9) { int rows[7] = int[7](31,16,16,30,16,16,16); bits = rows[clamp(row,0,6)]; }
        if (letter == 10) { int rows[7] = int[7](30,17,17,30,20,18,17); bits = rows[clamp(row,0,6)]; }
        if (letter == 11) { int rows[7] = int[7](31,16,16,30,16,16,31); bits = rows[clamp(row,0,6)]; }
        if (letter == 12) { int rows[7] = int[7](31,4,4,4,4,4,31); bits = rows[clamp(row,0,6)]; }
        if (letter == 13) { int rows[7] = int[7](15,16,16,23,17,17,15); bits = rows[clamp(row,0,6)]; }
        if (letter == 14) { int rows[7] = int[7](17,17,17,31,17,17,17); bits = rows[clamp(row,0,6)]; }
        if (letter == 15) { int rows[7] = int[7](31,4,4,4,4,4,4); bits = rows[clamp(row,0,6)]; }
        if (col < 5) { ink = max(ink,float((bits >> (4-col)) & 1)); }
    }
    if (uv.x >= 0.055 && uv.x < 0.655 && uv.y >= 0.29 && uv.y < 0.345) {
        vec2 cell = (uv-vec2(0.055,0.29))/vec2(0.6,0.055)*vec2(78.0,7.0);
        int letter = int(cell.x)/6;
        int col = int(cell.x)%6;
        int row = int(cell.y);
        int bits = 0;
        if (letter == 0) { int rows[7] = int[7](31,16,16,30,16,16,16); bits = rows[clamp(row,0,6)]; }
        if (letter == 1) { int rows[7] = int[7](14,17,17,17,17,17,14); bits = rows[clamp(row,0,6)]; }
        if (letter == 2) { int rows[7] = int[7](30,17,17,30,20,18,17); bits = rows[clamp(row,0,6)]; }
        if (letter == 3) { int rows[7] = int[7](0,0,0,0,0,0,0); bits = rows[clamp(row,0,6)]; }
        if (letter == 4) { int rows[7] = int[7](0,0,0,0,0,0,0); bits = rows[clamp(row,0,6)]; }
        if (letter == 5) { int rows[7] = int[7](30,17,17,17,17,17,30); bits = rows[clamp(row,0,6)]; }
        if (letter == 6) { int rows[7] = int[7](31,16,16,30,16,16,31); bits = rows[clamp(row,0,6)]; }
        if (letter == 7) { int rows[7] = int[7](30,17,17,30,16,16,16); bits = rows[clamp(row,0,6)]; }
        if (letter == 8) { int rows[7] = int[7](14,17,17,17,17,17,14); bits = rows[clamp(row,0,6)]; }
        if (letter == 9) { int rows[7] = int[7](31,4,4,4,4,4,4); bits = rows[clamp(row,0,6)]; }
        if (letter == 10) { int rows[7] = int[7](0,0,0,0,0,0,0); bits = rows[clamp(row,0,6)]; }
        if (letter == 11) { int rows[7] = int[7](14,17,19,21,25,17,14); bits = rows[clamp(row,0,6)]; }
        if (letter == 12) { int rows[7] = int[7](2,6,10,18,31,2,2); bits = rows[clamp(row,0,6)]; }
        if (col < 5) { ink = max(ink,float((bits >> (4-col)) & 1)); }
    }
    if (uv.x >= 0.055 && uv.x < 0.745 && uv.y >= 0.41 && uv.y < 0.475) {
        vec2 cell = (uv-vec2(0.055,0.41))/vec2(0.69,0.065)*vec2(78.0,7.0);
        int letter = int(cell.x)/6;
        int col = int(cell.x)%6;
        int row = int(cell.y);
        int bits = 0;
        if (letter == 0) { int rows[7] = int[7](31,4,4,4,4,4,4); bits = rows[clamp(row,0,6)]; }
        if (letter == 1) { int rows[7] = int[7](14,17,17,17,17,17,14); bits = rows[clamp(row,0,6)]; }
        if (letter == 2) { int rows[7] = int[7](0,0,0,0,0,0,0); bits = rows[clamp(row,0,6)]; }
        if (letter == 3) { int rows[7] = int[7](15,16,16,16,16,16,15); bits = rows[clamp(row,0,6)]; }
        if (letter == 4) { int rows[7] = int[7](30,17,17,30,20,18,17); bits = rows[clamp(row,0,6)]; }
        if (letter == 5) { int rows[7] = int[7](14,17,17,17,17,17,14); bits = rows[clamp(row,0,6)]; }
        if (letter == 6) { int rows[7] = int[7](15,16,16,14,1,1,30); bits = rows[clamp(row,0,6)]; }
        if (letter == 7) { int rows[7] = int[7](15,16,16,14,1,1,30); bits = rows[clamp(row,0,6)]; }
        if (letter == 8) { int rows[7] = int[7](30,17,17,30,20,18,17); bits = rows[clamp(row,0,6)]; }
        if (letter == 9) { int rows[7] = int[7](14,17,17,17,17,17,14); bits = rows[clamp(row,0,6)]; }
        if (letter == 10) { int rows[7] = int[7](14,17,17,31,17,17,17); bits = rows[clamp(row,0,6)]; }
        if (letter == 11) { int rows[7] = int[7](30,17,17,17,17,17,30); bits = rows[clamp(row,0,6)]; }
        if (letter == 12) { int rows[7] = int[7](15,16,16,14,1,1,30); bits = rows[clamp(row,0,6)]; }
        if (col < 5) { ink = max(ink,float((bits >> (4-col)) & 1)); }
    }
    if (uv.x >= 0.055 && uv.x < 0.5650000000000001 && uv.y >= 0.52 && uv.y < 0.5650000000000001) {
        vec2 cell = (uv-vec2(0.055,0.52))/vec2(0.51,0.045)*vec2(60.0,7.0);
        int letter = int(cell.x)/6;
        int col = int(cell.x)%6;
        int row = int(cell.y);
        int bits = 0;
        if (letter == 0) { int rows[7] = int[7](30,17,17,30,20,18,17); bits = rows[clamp(row,0,6)]; }
        if (letter == 1) { int rows[7] = int[7](14,17,17,17,17,17,14); bits = rows[clamp(row,0,6)]; }
        if (letter == 2) { int rows[7] = int[7](17,17,17,17,17,17,14); bits = rows[clamp(row,0,6)]; }
        if (letter == 3) { int rows[7] = int[7](31,4,4,4,4,4,4); bits = rows[clamp(row,0,6)]; }
        if (letter == 4) { int rows[7] = int[7](31,16,16,30,16,16,31); bits = rows[clamp(row,0,6)]; }
        if (letter == 5) { int rows[7] = int[7](0,0,0,0,0,0,0); bits = rows[clamp(row,0,6)]; }
        if (letter == 6) { int rows[7] = int[7](14,17,19,21,25,17,14); bits = rows[clamp(row,0,6)]; }
        if (letter == 7) { int rows[7] = int[7](2,6,10,18,31,2,2); bits = rows[clamp(row,0,6)]; }
        if (letter == 8) { int rows[7] = int[7](0,0,0,31,0,0,0); bits = rows[clamp(row,0,6)]; }
        if (letter == 9) { int rows[7] = int[7](30,17,17,30,17,17,30); bits = rows[clamp(row,0,6)]; }
        if (col < 5) { ink = max(ink,float((bits >> (4-col)) & 1)); }
    }
    if (uv.x >= 0.055 && uv.x < 0.7050000000000001 && uv.y >= 0.78 && uv.y < 0.8250000000000001) {
        vec2 cell = (uv-vec2(0.055,0.78))/vec2(0.65,0.045)*vec2(72.0,7.0);
        int letter = int(cell.x)/6;
        int col = int(cell.x)%6;
        int row = int(cell.y);
        int bits = 0;
        if (letter == 0) { int rows[7] = int[7](17,25,21,19,17,17,17); bits = rows[clamp(row,0,6)]; }
        if (letter == 1) { int rows[7] = int[7](16,16,16,16,16,16,31); bits = rows[clamp(row,0,6)]; }
        if (letter == 2) { int rows[7] = int[7](0,0,0,31,0,0,0); bits = rows[clamp(row,0,6)]; }
        if (letter == 3) { int rows[7] = int[7](14,17,19,21,25,17,14); bits = rows[clamp(row,0,6)]; }
        if (letter == 4) { int rows[7] = int[7](2,6,10,18,31,2,2); bits = rows[clamp(row,0,6)]; }
        if (letter == 5) { int rows[7] = int[7](14,17,19,21,25,17,14); bits = rows[clamp(row,0,6)]; }
        if (letter == 6) { int rows[7] = int[7](14,16,16,30,17,17,14); bits = rows[clamp(row,0,6)]; }
        if (letter == 7) { int rows[7] = int[7](0,0,0,31,0,0,0); bits = rows[clamp(row,0,6)]; }
        if (letter == 8) { int rows[7] = int[7](14,17,1,2,4,8,31); bits = rows[clamp(row,0,6)]; }
        if (letter == 9) { int rows[7] = int[7](14,17,17,14,17,17,14); bits = rows[clamp(row,0,6)]; }
        if (letter == 10) { int rows[7] = int[7](4,12,4,4,4,4,14); bits = rows[clamp(row,0,6)]; }
        if (letter == 11) { int rows[7] = int[7](14,17,17,14,17,17,14); bits = rows[clamp(row,0,6)]; }
        if (col < 5) { ink = max(ink,float((bits >> (4-col)) & 1)); }
    }
    if (uv.x >= 0.055 && uv.x < 0.505 && uv.y >= 0.89 && uv.y < 0.935) {
        vec2 cell = (uv-vec2(0.055,0.89))/vec2(0.45,0.045)*vec2(48.0,7.0);
        int letter = int(cell.x)/6;
        int col = int(cell.x)%6;
        int row = int(cell.y);
        int bits = 0;
        if (letter == 0) { int rows[7] = int[7](17,18,20,24,20,18,17); bits = rows[clamp(row,0,6)]; }
        if (letter == 1) { int rows[7] = int[7](31,16,16,30,16,16,31); bits = rows[clamp(row,0,6)]; }
        if (letter == 2) { int rows[7] = int[7](31,16,16,30,16,16,31); bits = rows[clamp(row,0,6)]; }
        if (letter == 3) { int rows[7] = int[7](30,17,17,30,16,16,16); bits = rows[clamp(row,0,6)]; }
        if (letter == 4) { int rows[7] = int[7](0,0,0,0,0,0,0); bits = rows[clamp(row,0,6)]; }
        if (letter == 5) { int rows[7] = int[7](30,17,17,17,17,17,30); bits = rows[clamp(row,0,6)]; }
        if (letter == 6) { int rows[7] = int[7](30,17,17,30,20,18,17); bits = rows[clamp(row,0,6)]; }
        if (letter == 7) { int rows[7] = int[7](17,17,10,4,4,4,4); bits = rows[clamp(row,0,6)]; }
        if (col < 5) { ink = max(ink,float((bits >> (4-col)) & 1)); }
    }
    float bars = step(0.43,hash3(vec3(floor(uv.x*180.0),2.0,1.0)))*step(0.06,uv.x)*step(uv.x,0.94)*step(0.62,uv.y)*step(uv.y,0.75);
    float rules = (1.0-step(0.003,abs(uv.y-0.245))) + (1.0-step(0.003,abs(uv.y-0.59))) + (1.0-step(0.003,abs(uv.y-0.855)));
    return clamp(max(ink,max(bars,rules)),0.0,1.0);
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
    // Silver-grey cloth-backed duct tape with a fine woven reinforcement.
    float weave = sin(p.z*1050.0)*sin(p.x*1050.0) * top + sin(p.y*1050.0)*sin(p.x*1050.0)*end_face;
    vec3 adhesive = vec3(0.43,0.45,0.46) * (0.92+0.10*mottling+0.035*weave);
    paper = mix(paper, adhesive, tape*0.99);
    float tape_edge = smoothstep(0.067,0.074,abs(p.x-0.5)) * strip * max(top,end_face*smoothstep(0.67,0.71,p.y));
    paper *= 1.0 - seam*0.19 - tape_edge*0.09;
    // A faded shipping slip with broken rules and barcode on the front.
    float front = smoothstep(0.65,0.92,n.z);
    float slip = front*step(0.12,p.x)*step(p.x,0.40)*step(0.24,p.y)*step(p.y,0.58);
    vec2 label_uv = vec2((p.x-0.12)/0.28, (0.58-p.y)/0.34);
    vec3 slip_color = mix(vec3(0.64,0.59,0.48),vec3(0.055,0.052,0.045),label_print(clamp(label_uv,vec2(0.0),vec2(0.99999))));
    slip_color *= 0.87 + 0.13*fibre;
    ALBEDO = mix(paper,slip_color,slip*0.96);
    ROUGHNESS = mix(0.89 + 0.09 * fibre, 0.58 + 0.10 * mottling, tape);
    SPECULAR = mix(0.12,0.32,tape);
}
