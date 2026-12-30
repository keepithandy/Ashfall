shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;
#include "res://assets/shaders/woodland/woodland_wind.gdshaderinc"
uniform float strength : hint_range(0.0,1.0) = 0.58;
uniform float flutter : hint_range(0.0,1.0) = 0.6;
varying float dapple;

void vertex() {
    vec3 p = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
    VERTEX += woodland_bend(VERTEX,MODEL_MATRIX,TIME,strength);
    float tip = UV.y * UV.y;
    float fade = 1.0 - smoothstep(28.0,64.0,length(p-CAMERA_POSITION_WORLD));
    vec3 wind = vec3(sin(TIME*2.1+p.x*1.9+p.z*1.3),0.0,sin(TIME*1.64+p.x+p.y));
    VERTEX += wind * tip * 0.015 * flutter * fade;
    dapple = 0.91 + 0.09*sin(dot(p,vec3(1.27,1.624,2.693))) + 0.05*sin(p.z*6.11+p.x);
}
void fragment() {
    float central = 1.0-smoothstep(0.006,0.034,abs(UV.x-0.5));
    float side = pow(abs(sin(UV.y*47.0+abs(UV.x-0.5)*17.0)),17.0);
    float edge = smoothstep(0.32,0.5,abs(UV.x-0.5));
    // Authored linear colours. The Compatibility renderer performs its
    // lighting in sRGB, so shadowed understory needs this conversion too.
    vec3 pigment = OUTPUT_IS_SRGB ? pow(COLOR.rgb,vec3(0.60)) : COLOR.rgb;
    ALBEDO = pigment * dapple * (0.829+central*0.097+side*0.031-edge*0.059);
    ROUGHNESS = 0.91;
    NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
    BACKLIGHT = pigment * 0.23;
}
