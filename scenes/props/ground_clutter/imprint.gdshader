shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never;
uniform vec4 finish = vec4(0.,.68,.36,0.);
varying vec4 age;
uniform sampler2D flecks : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec2 local;
varying float range_fade;
void vertex(){
    // The marker is set only by the map's MultiMesh batches. Loose
    // instances in another level use the parent scene's local finish.
    age=abs(INSTANCE_CUSTOM.w-.625)<.01 ? INSTANCE_CUSTOM : finish;

    local=VERTEX.xz;
    range_fade=1.-smoothstep(12.,19.,length((MODELVIEW_MATRIX*vec4(VERTEX,1.)).xyz));
}
void fragment(){
    vec2 p=local+fract(age.x*vec2(.632,.179));
    vec3 a=texture(flecks,p*.702).rgb;
    vec3 b=texture(flecks,vec2(p.y,-p.x)*1.952).rgb;
    vec2 q=UV*2.-1.;
    float grit=clamp((a.g*1.71+b.r*1.06),0.,1.);
    float mask=1.-smoothstep(.215,.89,length(q)+(grit-.46)*.361);
    vec3 c=COLOR.rgb;
    if(!OUTPUT_IS_SRGB){c=pow(c,vec3(2.2));}
    ALBEDO=c*(.38+grit*1.04)*(1.-age.z*.24);
    ROUGHNESS=.958-age.z*.34;
    SPECULAR=.114;
    // Soil and contact marks overlap after the fog pass. Keep the ground visible through the stack.
    ALPHA=mask*COLOR.a*range_fade*.27;
}
