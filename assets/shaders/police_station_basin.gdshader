shader_type spatial;
render_mode diffuse_burley;
varying vec3 p;
float hash2(vec2 a) {
    vec3 q=fract(vec3(a.xyx)*0.1031);
    q+=dot(q,q.yzx+33.33);
    return fract((q.x+q.y)*q.z);
}
float noise2(vec2 a) {
    vec2 i=floor(a), f=fract(a);
    f=f*f*(3.0-2.0*f);
    return mix(mix(hash2(i),hash2(i+vec2(1,0)),f.x),
               mix(hash2(i+vec2(0,1)),hash2(i+vec2(1,1)),f.x),f.y);
}
void vertex() { p=VERTEX; }
void fragment() {
    vec2 q=p.xz;
    float mottled=noise2(q*42.0);
    float mineral=smoothstep(0.48,0.82,mottled);
    float rim=smoothstep(0.14,0.24,abs(q.y));
    float drain=1.0-smoothstep(0.05,0.18,length(q));
    float scale=max(rim*0.52,drain*0.34)*mineral;
    vec3 porcelain=vec3(0.57,0.59,0.54)*mix(0.88,1.04,noise2(q*12.0));
    ALBEDO=mix(porcelain,vec3(0.40,0.35,0.25),scale);
    ROUGHNESS=mix(0.47,0.91,scale);
    SPECULAR=0.25;
}
