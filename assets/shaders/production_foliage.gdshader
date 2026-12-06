shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;

// Curved geometry carries the silhouette; UVs follow each leaf base to tip.
void vertex() {
    vec3 p = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
    float flutter = sin(TIME*1.17+p.x*1.9+p.z*1.3);
    VERTEX.x += flutter*UV.y*UV.y*0.018;
    VERTEX.z += sin(TIME*0.83+p.x+p.y)*UV.y*0.010;
}
void fragment() {
    float midrib = 1.0-smoothstep(0.008,0.035,abs(UV.x-0.5));
    float veins = pow(abs(sin(UV.y*44.0+abs(UV.x-0.5)*20.0)),18.0);
    float edge = smoothstep(0.30,0.50,abs(UV.x-0.5));
    ALBEDO = COLOR.rgb*(0.94+midrib*0.09+veins*0.025-edge*0.06)*0.72;
    ROUGHNESS = 0.92;
    NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
    BACKLIGHT = COLOR.rgb*0.06;
}
