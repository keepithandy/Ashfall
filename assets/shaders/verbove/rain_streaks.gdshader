shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://assets/shaders/verbove/rain_cover.gdshaderinc"
// Thin, world-anchored drops. Integrate the wind instead of multiplying
// elapsed time by gust speed, so a change of wind never teleports a drop.
uniform vec2 travel;
uniform vec2 wind;
uniform float seconds;
uniform float span;
uniform float wet_light;
uniform float backlight;
uniform float strength;
uniform vec3 lamp_origin;
uniform vec3 lamp_direction;
uniform float lamp_cos;
uniform float lamp_range;
varying float opacity;
varying vec3 scatter;

void vertex(){
    vec4 s = INSTANCE_CUSTOM;
    float size = s.w;
    float speed = mix(5.9,9.5,size);
    float drag = .98-.24*size;
    vec3 p = (s.xyz-.5)*span + vec3(travel.x*drag,-seconds*speed,travel.y*drag);
    vec3 eye = CAMERA_POSITION_WORLD;
    vec3 delta = mod(p-eye+span*.5,span)-span*.5;
    p = eye+delta;
    float dist = length(delta);
    vec3 dir = normalize(delta + vec3(.0001));
    vec3 vel = vec3(wind.x*drag,-speed,wind.y*drag);
    float weight = smoothstep(.18,.95,strength);
    float exposure = mix(.010,.019,size)*mix(.82,1.64,weight);
    float visible = smoothstep(.46,1.5,dist)*(1.-smoothstep(span*.35,span*.495,dist));
    if (span>30.) visible *= smoothstep(6.,11.,dist);
    // Hide the entire streak below a sheet even when viewed through a window.
    visible *= smoothstep(.015,.16,p.y-cover_height(p.xz));
    vec3 side = cross(dir,vel);
    float transverse = length(side);
    side /= max(transverse,.0001);
    float meter_per_pixel = 2.*dist/(PROJECTION_MATRIX[1][1]*VIEWPORT_SIZE.y);
    float diameter = .0019 + size*size*.0034;
    float width = max(diameter,meter_per_pixel*mix(2.35,4.2,weight));
    vec3 pos = p + side*VERTEX.x*width + vel*VERTEX.y*exposure;
    POSITION = PROJECTION_MATRIX*VIEW_MATRIX*vec4(pos,1.);
    float beam = 0.;
    if (lamp_range>.01) {
        vec3 r = p-lamp_origin;
        float cone = dot(normalize(r),lamp_direction);
        beam = smoothstep(lamp_cos,1.,cone)*(1.-smoothstep(.5,lamp_range,length(r)));
    }
    float graze = clamp(.35+transverse*.086,0.,1.);
    float fill = min(1.,diameter/width*1.7);
    opacity = visible*graze*(.16+.56*fill)*(.70+.65*strength)*(.55+.45*size);
    opacity *= .55+wet_light*.6+beam*.55;
    scatter = vec3(.85,.9,.95)*(wet_light*.84+backlight*.21) + vec3(1.,.95,.83)*beam*.78;
}
void fragment() {
    vec2 uv = abs(UV*2.-1.);
    float profile = (1.-smoothstep(.02,1.,uv.x))*(1.-smoothstep(.37,1.,uv.y));
    ALBEDO = scatter;
    ALPHA = min(.88,profile*opacity);
}
