shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;

#include "res://assets/shaders/woodland/woodland_wind.gdshaderinc"
uniform sampler2D bark : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D paper : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec2 storm_wind;
uniform float soaked;
varying float detail;
varying float shade;
varying float foot;
varying float season;
varying vec3 local_pos;

void vertex() {
    vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    local_pos=VERTEX;
    float distance_to_eye=length(CAMERA_POSITION_WORLD-p);
    detail=1.-smoothstep(14.,71.,distance_to_eye);
    foot=smoothstep(.07,1.39,VERTEX.y+.14*sin(23.04*p.x+17.911*p.z));
    shade=.907+.138*sin(dot(p,vec3(1.27,1.82,2.61)))+.093*sin(p.z*4.32-p.x*2.1);
    season=.5+.5*sin(dot(MODEL_MATRIX[3].xz,vec2(.339,.25))+.18*VERTEX.y);
    VERTEX+=woodland_bend(VERTEX,MODEL_MATRIX,TIME,.61*detail);
    float top=smoothstep(.5,9.,local_pos.y);
    float gust=.067+.024*sin(TIME*1.36-dot(MODEL_MATRIX[3].xz,vec2(.16,.07)));
    vec2 pressure=storm_wind*top*gust*detail;
    VERTEX+=inverse(mat3(MODEL_MATRIX))*vec3(pressure.x,0.,pressure.y);
    if (UV2.x>.5) {
        vec2 flutter=vec2(sin(2.19*TIME+p.z*1.53+p.x*2.63),cos(1.82*TIME+p.x-p.y*1.58));
        VERTEX.xz+=flutter*UV.y*UV.y*detail*.018;
    }
}

void fragment() {
    vec3 c=COLOR.rgb;
    NORMAL=FRONT_FACING ? NORMAL : -NORMAL;
    if (UV2.x>.5) {
        c=OUTPUT_IS_SRGB ? pow(c,vec3(.597)) : c;
        vec2 coord=vec2(abs(UV.x-.5),UV.y);
        float tooth=sin(57.*coord.y+2.*cos(7.*coord.y))*.022;
        float width=sin(3.14159*clamp(coord.y,.0,1.))*(.398-.069*coord.y+tooth);
        if (coord.x>mix(.51,width,smoothstep(.12,.63,detail))) { discard; }
        float central=1.-smoothstep(.004,.023,coord.x);
        float flutes=pow(.5+.5*cos(61.*coord.y-18.*coord.x),11.);
        c*=vec3(.866+.279*season,.935-.071*season,.853-.357*season);
        c*=shade*(.761+.162*coord.y+(.121*central+.065*flutes)*detail);
        BACKLIGHT=c*.194;
    } else {
        if (!OUTPUT_IS_SRGB) { c=pow(c,vec3(2.2)); }
        vec2 trunk=vec2(local_pos.x+local_pos.z*.74,local_pos.y);
        vec3 grain=texture(bark,trunk*vec2(1.53,.526)).rgb;
        if (UV2.y>.66) {
            vec3 white=texture(paper,UV*vec2(.631,2.18)).rgb;
            float seam=texture(bark,trunk*vec2(.631,4.41)).g;
            float scab=smoothstep(.114,.264,seam);
            c*=mix(vec3(.717),(.53+white*.481)*(.724+scab*.352),detail);
            c*=mix(.43,1.,foot);
        } else {
            c*=mix(vec3(.754),.25+grain*1.29,detail);
            c*=mix(.48,1.,foot);
        }
        c*=.763+shade*.162;
    }
    ROUGHNESS=.956-soaked*.31;
    ALBEDO=c*(1.-soaked*.18);
}
