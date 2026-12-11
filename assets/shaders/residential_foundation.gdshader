shader_type spatial;
render_mode diffuse_burley;
uniform vec3 stone_tint : source_color = vec3(0.50,0.46,0.39);
varying vec3 local_pos;
varying vec3 local_normal;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise2(vec2 p){
    vec2 i=floor(p), f=fract(p); f=f*f*(3.0-2.0*f);
    return mix(mix(hash(i),hash(i+vec2(1.0,0.0)),f.x),mix(hash(i+vec2(0.0,1.0)),hash(i+vec2(1.0)),f.x),f.y);
}
void vertex(){local_pos=VERTEX; local_normal=NORMAL;}
void fragment(){
    float horizontal=abs(local_normal.x)>abs(local_normal.z)?local_pos.z:local_pos.x;
    vec2 p=vec2(horizontal,local_pos.y);
    float row=floor(p.y/0.16);
    float warp=(noise2(p*9.0)-0.5)*0.075;
    vec2 cell=vec2(p.x/0.33+mod(row,2.0)*0.5+warp,p.y/0.16+warp);
    vec2 f=fract(cell);
    float joint=min(min(f.x,1.0-f.x),min(f.y,1.0-f.y));
    float stone=smoothstep(0.035,0.105,joint);
    float tone=0.72+0.27*hash(floor(cell));
    vec3 surface=mix(vec3(0.22,0.21,0.18),stone_tint*tone*(0.84+0.16*noise2(p*180.0)),stone);
    float damp=(1.0-smoothstep(-0.15,0.18,local_pos.y))*(0.45+0.55*noise2(p*4.2));
    ALBEDO=mix(surface,surface*vec3(0.62,0.67,0.60),damp*0.65);
    ROUGHNESS=0.96;
    SPECULAR=0.14;
}
