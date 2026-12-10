shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// Faded form ruling printed on the authored curled paper, not a new item.
uniform float ink_strength = 0.72;
float hash2(vec2 p) {
    vec3 q=fract(vec3(p.xyx)*0.1031);
    q+=dot(q,q.yzx+33.33);
    return fract((q.x+q.y)*q.z);
}
void fragment() {
    vec2 p=UV;
    float grain=hash2(floor(p*vec2(280.0,400.0)));
    float edge=min(min(p.x,1.0-p.x),min(p.y,1.0-p.y));
    float age=1.0-smoothstep(0.0,0.12,edge);
    vec3 paper=mix(vec3(0.65,0.61,0.51),vec3(0.43,0.36,0.25),age*0.37);
    float body=step(0.10,p.x)*step(p.x,0.90)*step(0.18,p.y)*step(p.y,0.77);
    float row=floor(p.y*18.0);
    float line=(1.0-smoothstep(0.024,0.055,abs(fract(p.y*18.0)-0.5)));
    float stop=0.52+0.36*hash2(vec2(row,2.0));
    float broken=step(0.16,hash2(vec2(floor(p.x*69.0),row)));
    float typed=body*line*step(p.x,stop)*broken;
    float heading=step(0.10,p.x)*step(p.x,0.58)*(1.0-smoothstep(0.004,0.009,abs(p.y-0.86)));
    float rule=step(0.10,p.x)*step(p.x,0.90)*(1.0-smoothstep(0.001,0.004,abs(p.y-0.80)));
    float ink=max(typed,max(heading,rule))*ink_strength;
    ALBEDO=mix(paper*(0.94+grain*0.10),vec3(0.16,0.17,0.14),ink);
    ROUGHNESS=0.98;
    SPECULAR=0.08;
}
