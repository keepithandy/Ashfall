shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;
uniform float dampness : hint_range(0.0,1.0) = 0.4;
float hash(vec2 p) {return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise2(vec2 p) {
    vec2 i=floor(p), f=fract(p);
    f=f*f*(3.0-2.0*f);
    return mix(mix(hash(i),hash(i+vec2(1.0,0.0)),f.x),mix(hash(i+vec2(0.0,1.0)),hash(i+vec2(1.0)),f.x),f.y);
}
void fragment() {
    float edge=abs(UV2.x);
    float grain=noise2(UV*65.0);
    float patch=noise2(UV*5.0);
    if(edge>0.70+0.23*patch){discard;}
    vec3 soil=mix(vec3(0.17,0.135,0.094),vec3(0.085,0.078,0.058),dampness*(1.0-edge));
    vec3 grit=mix(vec3(0.20,0.19,0.15),vec3(0.36,0.33,0.27),grain);
    ALBEDO=mix(soil,grit,smoothstep(0.48,0.78,grain)*mix(0.45,0.85,patch));
    ROUGHNESS=0.97;
}
