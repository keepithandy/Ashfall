shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;

#include "res://assets/shaders/woodland/woodland_wind.gdshaderinc"

uniform sampler2D bark : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D paper : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
// Garden trees share the same meshes as field stands. A garden sets
// its wall directions, half extents and world-space roof centre once.
uniform vec4 house_axes = vec4(0.0);
uniform vec3 roof_centre = vec3(0.0);
varying float shade;
varying float near_detail;
varying float foot;

void vertex() {
    // UV2 distinguishes the flexible parts from old bark and pale bark.
    vec3 p = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
    near_detail = 1.-smoothstep(17.,62.,length(CAMERA_POSITION_WORLD-p));
    foot = smoothstep(.08,.79,VERTEX.y+.122*sin(p.x*23.04+p.z*17.911));
    float sway = 0.58*near_detail;
    VERTEX += woodland_bend(VERTEX,MODEL_MATRIX,TIME,sway);
    if (UV2.x>.5) {
        vec2 flutter = vec2(sin(2.19*TIME+p.z*1.53+p.x*2.63),cos(1.82*TIME+p.x-p.y*1.58));
        VERTEX.xz += flutter*UV.y*UV.y*sway*.029;
    }
    if (house_axes.z > 0.) {
        // Taper the inner boughs toward the standing walls. The other
        // side stays full, and the crown can spread over the eaves.
        vec2 right = house_axes.xy;
        vec2 front = vec2(-right.y,right.x);
        vec2 offset = roof_centre.xz - MODEL_MATRIX[3].xz;
        vec2 toward = vec2(dot(offset,right),dot(offset,front));
        toward -= clamp(toward,-house_axes.zw,house_axes.zw);
        float gap = length(toward);
        if (gap > .22) {
            vec2 inward = (toward.x*right+toward.y*front)/gap;
            vec2 axis = vec2(dot(inward,MODEL_MATRIX[0].xz),dot(inward,MODEL_MATRIX[2].xz));
            float limit = gap-.19 + 1.32*max(p.y-roof_centre.y,0.);
            float over = max(0.,dot(VERTEX.xz,axis)-limit*.46);
            VERTEX.xz -= axis*(over*over/((limit*.54+over)*dot(axis,axis)));
        }
    }
    shade = .92+.138*sin(dot(p,vec3(1.27,1.82,2.61)))+.083*sin(p.z*4.32-p.x*2.1);
}
void fragment() {
    vec3 c = COLOR.rgb;
    NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
    if (UV2.x>.5) {
        c = OUTPUT_IS_SRGB ? pow(c,vec3(.60)) : c;
        float vein = (1.-smoothstep(.0,.031,abs(UV.x-.5)))*near_detail;
        c *= shade*(.856+vein*.12);
        BACKLIGHT = c*.251;
    } else {
        if (!OUTPUT_IS_SRGB) { c = pow(c,vec3(2.2)); }
        if (UV2.y>.66) {
            vec3 grain = texture(paper,UV*vec2(.86,3.13)).rgb;
            c *= mix(vec3(.926),.58+grain*.452,near_detail);
            c *= mix(.487,1.,foot);
        } else if (UV2.y>.22) {
            vec3 grain = texture(bark,UV*vec2(2.1,.724)).rgb;
            c *= mix(vec3(1.),.274+grain*1.93,near_detail);
        }
        c *= .884+shade*.105;
    }
    ROUGHNESS = .953;
    ALBEDO = c;
}
