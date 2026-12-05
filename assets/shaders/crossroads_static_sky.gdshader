shader_type sky;
// Stationary layered stratocumulus. No TIME input; the cloud pattern is fixed.
float hash2(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float noise2(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    vec2 u = f*f*(3.0-2.0*f);
    return mix(mix(hash2(i),hash2(i+vec2(1.0,0.0)),u.x),
        mix(hash2(i+vec2(0.0,1.0)),hash2(i+vec2(1.0,1.0)),u.x),u.y);
}
float cloud_noise(vec2 p) {
    return 0.55*noise2(p)+0.25*noise2(p*2.03+vec2(9.0,3.0))
        +0.13*noise2(p*4.1)+0.07*noise2(p*8.2);
}
void sky() {
    vec3 d = normalize(EYEDIR);
    float h = max(d.y,0.0);
    vec3 horizon = vec3(0.51,0.55,0.56);
    vec3 top = vec3(0.25,0.31,0.36);
    vec3 base = mix(horizon,top,pow(h,0.45));
    vec2 uv = d.xz / max(d.y+0.18,0.18);
    float broad = cloud_noise(uv*2.8+vec2(7.1,19.3));
    float fine = cloud_noise(uv*5.4+vec2(14.0,3.0));
    float clouds = smoothstep(0.25,0.70,broad*0.82+fine*0.18);
    vec3 cloud_color = mix(vec3(0.30,0.34,0.37),vec3(0.58,0.61,0.62),smoothstep(0.34,0.76,broad));
    vec3 above = mix(base,cloud_color,clouds*0.84*smoothstep(0.02,0.23,h));
    COLOR = mix(vec3(0.26,0.29,0.27),above,smoothstep(-0.14,0.04,d.y));
}
