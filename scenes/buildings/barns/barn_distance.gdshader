shader_type spatial;
render_mode cull_disabled, diffuse_burley;

// Single pass across the lower-detail building. The vertex alpha is
// a surface ID, independent of the local pigment and board brightness.
instance uniform vec4 barn_variation : instance_index(0) = vec4(0.,.63,-1.,0.);
uniform sampler2D timber : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D covering : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D dust : source_color, repeat_enable, filter_linear_mipmap;
uniform float rain : hint_range(0.,1.) = .3;
varying vec3 local;
varying vec3 direct;

void vertex() {
    local=VERTEX;
    direct=NORMAL;
}

void fragment() {
    vec2 slip=fract(vec2(barn_variation.x)*vec2(.357,.819))*13.76;
    float wet=barn_variation.z<0. ? rain : barn_variation.z;
    float age=barn_variation.y;
    vec2 wall=vec2(abs(direct.x)>.7 ? local.z : local.x,local.y);
    vec2 pos=COLOR.a>.875 || COLOR.a<.375 ? wall : local.xz;
    float patch=texture(dust,(pos+slip)*.256).g;
    // Use two grain scales so a zoomed sight can still pick out oxidation.
    float streak=texture(timber,(pos+slip)*vec2(.326,.162)).r;
    float flake=texture(timber,(pos+slip)*vec2(1.49,.842)).g;
    float ageing=.48*streak+.31*flake+.21*patch;
    float edge=1.-smoothstep(.06,.18+1.04*ageing,local.y);
    vec3 albedo=COLOR.rgb;
    if (COLOR.a>.875) {
        float grain=texture(timber,wall*vec2(.78,.553)).g;
        albedo*=.266+.98*grain+.312*ageing;
        albedo*=1.-edge*(.48+.264*age);
        albedo*=.796+.204*smoothstep(.42,2.364,local.y);
    } else if (COLOR.a>.625) {
        float scan=texture(covering,local.xz*vec2(.41,.346)).g;
        float rust=smoothstep(.408,.55,ageing+.232*(age-.5));
        float rib=local.x*44.83;
        float shade=1.-.192*cos(rib)*(1.-smoothstep(.57,2.65,fwidth(rib)));
        vec3 stain=vec3(.352,.213,.131);
        if (!OUTPUT_IS_SRGB) {stain=pow(stain,vec3(2.2));}
        albedo=mix(albedo*(.663+.87*scan+.281*ageing),stain*(.69+.724*ageing),rust)*shade;
    } else if (COLOR.a>.375) {
        float reed=texture(covering,local.xz*vec2(.362,.442)).g;
        float damp=1.-smoothstep(2.61,4.04,local.y);
        albedo*=(.426+.862*reed+.316*ageing)*(1.-damp*(.177+.26*wet));
    } else {
        albedo*=(.653+.418*patch+.386*ageing)*(1.-edge*.276);
    }
    if(!FRONT_FACING){NORMAL=-NORMAL;}
    ALBEDO=albedo*(1.-wet*.143);
    ROUGHNESS=.95-.21*wet;
    SPECULAR=.121;
}
