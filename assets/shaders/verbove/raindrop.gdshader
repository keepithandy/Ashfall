shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_never, shadows_disabled;
uniform float wet_light;
uniform float backlight;
varying float alpha;
void vertex() {
    vec3 velocity=INSTANCE_CUSTOM.xyz;
    vec3 pos=MODEL_MATRIX[3].xyz;
    vec3 across=cross(CAMERA_POSITION_WORLD-pos,velocity);
    float width=max(.0045,distance(CAMERA_POSITION_WORLD,pos)*.0017);
    pos+=VERTEX.x*normalize(across+vec3(.00001))*width*INSTANCE_CUSTOM.w;
    pos+=VERTEX.y*velocity*.016;
    alpha=.39*INSTANCE_CUSTOM.w*smoothstep(.24,1.,length(CAMERA_POSITION_WORLD-pos));
    POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(pos,1.);
}
void fragment(){
    vec2 d=abs(UV*2.-1.);
    ALBEDO=vec3(.78,.86,.94)*(wet_light+backlight*.15);
    ALPHA=alpha*(1.-smoothstep(.06,1.,d.x))*(1.-smoothstep(.3,1.,d.y));
}
