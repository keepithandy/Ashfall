shader_type spatial;
render_mode cull_disabled, diffuse_burley;

// Vertex color carries depth, local riffle intensity, and shore proximity
// sampled against the actual terrain. Opaque compatibility-renderer water;
// no screen-space refraction or global transparency sorting dependency.
void fragment() {
    vec2 p = UV;
    float depth = clamp(COLOR.r,0.0,1.0);
    float riffle = clamp(COLOR.g,0.0,1.0);
    float shore = clamp(COLOR.b,0.0,1.0);
    float slow_a = sin(p.y*5.7+p.x*2.2+TIME*1.1);
    float fast_a = sin(p.y*5.7+p.x*2.2+TIME*2.5);
    float slow_b = sin(p.y*11.0-p.x*4.2+TIME*1.55);
    float fast_b = sin(p.y*11.0-p.x*4.2+TIME*3.52);
    float a = mix(slow_a,fast_a,riffle);
    float b = mix(slow_b,fast_b,riffle);
    float c = sin(p.x*9.1+p.y*2.3+TIME*0.8);
    float amplitude = mix(0.42,1.0,riffle)*(1.0-shore*0.55);
    NORMAL_MAP = vec3(0.5+0.065*(a+c)*amplitude,0.5+0.045*(b-a)*amplitude,1.0);
    // Distant ripples fall below a pixel. Broaden their highlights so direct
    // sunlight does not turn the creek into a strip of white flicker.
    float distance_fade = smoothstep(24.0,125.0,length(VERTEX));
    NORMAL_MAP_DEPTH = mix(0.62,0.12,distance_fade);
    vec3 shallow = vec3(0.14,0.155,0.116);
    vec3 deep = vec3(0.035,0.064,0.061);
    vec3 water = mix(shallow,deep,smoothstep(0.04,0.76,depth));
    water *= 0.90+0.10*a+0.065*b;
    // Broken narrow riffle highlights, concentrated over shallow runs.
    // No solid white foam bands or ocean-wave displacement.
    float broken = smoothstep(0.55,0.96,a*0.62+b*0.38);
    float foam = broken*riffle*(1.0-smoothstep(0.22,0.78,depth))*(1.0-shore)*0.38;
    ALBEDO = mix(water,vec3(0.46,0.49,0.43),foam);
    float roughness = mix(0.32,0.50,clamp(riffle*0.65+shore*0.22,0.0,1.0));
    ROUGHNESS = mix(roughness,0.82,distance_fade);
    SPECULAR = 0.38;
    METALLIC = 0.0;
}
