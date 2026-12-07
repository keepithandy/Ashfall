shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform int preset = 0;
uniform vec2 footprint = vec2(3.0, 2.0);
uniform float variation = 0.0;
float hash(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float noise2(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f*f*(3.0-2.0*f);
    return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
void fragment() {
    vec2 p = (UV-0.5)*2.0;
    vec2 metres = (UV-0.5)*footprint;
    float n = noise2(metres*11.0+vec2(variation));
    float broad = noise2(metres*2.6+vec2(variation));
    float edge = 1.0-smoothstep(0.70,0.99,length(p)+0.13*(broad-0.5));
    float coverage = edge;
    vec3 tint = mix(vec3(0.095,0.065,0.043),vec3(0.19,0.13,0.085),n);
    float rough = 0.94;
    if (preset == 1) {
        // Two irregular parallel tire impressions, not raised geometry.
        float rut = abs(abs(metres.x)-0.70);
        float stripe = 1.0-smoothstep(0.10,0.20,rut+0.035*(n-0.5));
        float tread = smoothstep(0.18,0.55,abs(fract(metres.y*5.5+metres.x*1.7)-0.5)*2.0);
        coverage *= stripe * mix(0.55,1.0,tread);
        tint *= 0.66;
        rough = 0.82;
    } else if (preset == 2) {
        // Shallow standing-water appearance; no planar reflection promise.
        tint = mix(vec3(0.075,0.09,0.10),vec3(0.12,0.14,0.14),broad);
        rough = 0.14 + n*0.07;
        coverage *= 0.72;
    } else if (preset == 3) {
        // Narrow branching fissures, feathered at the stamp boundary.
        float offset = (noise2(vec2(metres.y*2.0,variation))-0.5)*0.65;
        float fissure = abs(metres.x-offset);
        float branch = abs(metres.x-offset-(metres.y-0.15)*0.48);
        float line = 1.0-smoothstep(0.006,0.025,min(fissure,branch));
        coverage *= line;
        tint = vec3(0.035,0.032,0.029)*(0.8+n*0.3);
        rough = 1.0;
    } else if (preset == 5) {
        // Fragmented moss colonies, with mottled rather than uniform coverage.
        float colonies = noise2(metres*6.0+vec2(variation));
        float grain = noise2(metres*42.0+vec2(variation));
        coverage *= smoothstep(0.30,0.64,colonies*0.72+grain*0.28);
        tint = mix(vec3(0.075,0.115,0.048),vec3(0.21,0.25,0.105),grain);
        rough = 0.98;
    }
    ALBEDO = tint;
    ROUGHNESS = rough;
    METALLIC = 0.0;
    SPECULAR = preset == 2 ? 0.65 : 0.22;
    ALPHA = clamp(coverage * (preset == 2 ? 1.0 : 0.85),0.0,1.0);
}
