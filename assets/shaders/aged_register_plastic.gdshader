shader_type spatial;
render_mode diffuse_burley, cull_disabled;
uniform vec4 body_color : source_color = vec4(0.64,0.60,0.49,1.0);
varying vec3 local_point;
float h(vec3 p) {
    p = fract(p*0.1031);
    p += dot(p,p.yzx+33.33);
    return fract((p.x+p.y)*p.z);
}
float n(vec3 p) {
    vec3 i=floor(p);
    vec3 f=fract(p);
    f=f*f*(3.0-2.0*f);
    return mix(mix(mix(h(i),h(i+vec3(1,0,0)),f.x),mix(h(i+vec3(0,1,0)),h(i+vec3(1,1,0)),f.x),f.y),
               mix(mix(h(i+vec3(0,0,1)),h(i+vec3(1,0,1)),f.x),mix(h(i+vec3(0,1,1)),h(i+vec3(1,1,1)),f.x),f.y),f.z);
}
void vertex() { local_point=VERTEX; }
void fragment() {
    float grain=n(local_point*4200.0);
    float age=n(local_point*19.0);
    float soil=smoothstep(0.52,0.87,n(local_point*95.0));
    float scratch=step(0.985,h(floor(local_point*vec3(850.0,1100.0,65.0))))*0.20;
    vec3 faded=body_color.rgb*(0.85+age*0.20+grain*0.065);
    faded=mix(faded,vec3(0.22,0.19,0.14),soil*0.19);
    ALBEDO=mix(faded,body_color.rgb*0.58,scratch);
    ROUGHNESS=0.68+0.17*grain;
    SPECULAR=0.28;
}
