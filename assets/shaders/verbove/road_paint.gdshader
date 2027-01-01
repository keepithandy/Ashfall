shader_type spatial;
render_mode cull_back, diffuse_burley;

// Dry, broken paint. Holes show the actual tar underneath and preserve the
// ground's wet highlights. No transparent sorting or screen-space decals.
varying vec2 p;

float h(vec2 q) {
    vec3 v=fract(q.xyx*vec3(.1031,.103,.0973));
    v+=dot(v,v.yzx+33.33);
    return fract((v.x+v.y)*v.z);
}

float patches(vec2 q) {
    vec2 f=fract(q);
    vec2 a=floor(q);
    f=f*f*(3.-2.*f);
    return mix(mix(h(a),h(a+vec2(1,0)),f.x),
               mix(h(a+vec2(0,1)),h(a+vec2(1)),f.x),f.y);
}

void vertex(){
    p=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
}

void fragment(){
    float grain=patches(p*49.);
    float stain=patches(p*1.04);
    float wear=stain*.32+patches(p*8.)*.39+grain*.29;
    float edge=smoothstep(.6,1.,abs(UV.x*2.-1.));
    float mask=.346+edge*.108;
    if(wear<mask)discard;
    vec3 c=COLOR.rgb*(.5+wear*.55+grain*.17);
    ALBEDO=OUTPUT_IS_SRGB ? c : pow(c,vec3(2.2));
    SPECULAR=.16;
    ROUGHNESS=.91;
}
