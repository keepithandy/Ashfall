shader_type spatial;
render_mode cull_disabled, diffuse_burley;
void fragment() {
    // The shared terrain grade falls toward -Z. Two irregular waves
    // travel downstream at different speeds without moving the shore.
    vec2 p = UV;
    float a = sin(p.y*5.7+p.x*2.2+TIME*1.65);
    float b = sin(p.y*11.0-p.x*4.2+TIME*2.3);
    float c = sin(p.x*9.1+p.y*2.3+TIME*0.8);
    NORMAL_MAP = vec3(0.5+0.065*(a+c),0.5+0.045*(b-a),1.0);
    NORMAL_MAP_DEPTH = 0.6;
    ALBEDO = mix(vec3(0.055,0.075,0.066),vec3(0.12,0.145,0.127),0.5+0.25*a+0.17*b);
    ROUGHNESS = 0.23+0.08*c;
    SPECULAR = 0.7;
    METALLIC = 0.0;
}
