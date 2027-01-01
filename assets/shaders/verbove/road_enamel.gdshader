shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

// Vertex colours carry the baked enamel, metal and timber palette. Keep the
// surface wear in world metres, including on the small hand-lettered plates.
varying vec3 world_point;
varying float height;

float hash_grid(vec2 p) {
    vec3 t=fract(p.xyx*vec3(.1031,.103,.0973));
    t+=dot(t,t.yzx+33.33);
    return fract((t.x+t.y)*t.z);
}

float patch(vec2 p) {
    vec2 i=floor(p);
    vec2 u=fract(p);
    u=u*u*(3.-2.*u);
    return mix(mix(hash_grid(i),hash_grid(i+vec2(1,0)),u.x),
               mix(hash_grid(i+vec2(0,1)),hash_grid(i+vec2(1)),u.x),u.y);
}

void vertex() {
    world_point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    height=VERTEX.y;
}

void fragment() {
    vec2 p=world_point.xz+world_point.y*vec2(.437,1.29);
    float detail=1.-smoothstep(14.,55.,distance(world_point,CAMERA_POSITION_WORLD));
    float streak=patch(world_point.xz*7.1+world_point.y*vec2(.34,1.9));
    float grain=patch(p*58.0);
    float scale=patch(p*5.1);
    float age=streak*.35+grain*.34+scale*.31;
    float chips=smoothstep(.695,.805,age)*detail;
    float grime=(1.-smoothstep(.0,.56,height))*(.37+.48*scale);
    vec3 coat=COLOR.rgb*(.77+.18*streak+.13*scale+.17*(grain-.5)*detail);
    vec3 patina=mix(vec3(.155,.132,.103),vec3(.399,.254,.151),streak);
    coat=mix(coat,patina,chips*.86);
    coat=mix(coat,coat*vec3(.62,.56,.48)+vec3(.056,.049,.038),grime);
    ALBEDO=OUTPUT_IS_SRGB ? coat : pow(max(coat,vec3(0.)),vec3(2.2));
    ROUGHNESS=.64+.24*age+.08*grime;
    SPECULAR=.27;
}
