shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;
#include "res://assets/shaders/woodland/woodland_wind.gdshaderinc"
uniform float wind_strength : hint_range(0.0,1.0) = 0.7;
uniform float flutter_strength : hint_range(0.0,1.0) = 0.6;

void vertex() {
    vec3 p = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
    VERTEX += woodland_bend(VERTEX,MODEL_MATRIX,TIME,wind_strength);
    float tip = UV.y*UV.y;
    float fade = 1.0-smoothstep(35.0,85.0,length(p-CAMERA_POSITION_WORLD));
    vec3 flutter = vec3(sin(TIME*2.1+p.x*1.9+p.z*1.3),0.0,sin(TIME*1.64+p.x+p.y));
    VERTEX += flutter*tip*0.018*flutter_strength*fade;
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
