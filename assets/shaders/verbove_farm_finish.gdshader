shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// A two-sided skin for torn sheet edges and split planks. Weathering stays
// in the building's coordinates and can cross several individual boards.
uniform sampler2D scan : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D dust : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 pigment : source_color = vec4(.68,.63,.54,1.);
uniform vec4 oxide : source_color = vec4(.319,.223,.164,1.);
uniform vec4 lichen : source_color = vec4(.269,.289,.172,1.);
uniform vec4 wood : source_color = vec4(.555,.506,.421,1.);
uniform float rain : hint_range(0.,1.) = .3;
uniform int coating = 0; // sawn, painted, sheet, old patch
uniform float shower;
uniform float rain_clock;
varying vec3 local;

void vertex() {
    local=VERTEX;
}

float fleck(vec2 p) {
    vec3 q=fract(vec3(p.xyx)*vec3(.107,.131,.0967));
    q+=dot(q,q.yzx+22.47);
    return fract((q.x+q.y)*q.z);
}
float band(vec2 p) {
    vec2 v=floor(p);
    vec2 f=fract(p);
    f=f*f*(3.0-2.0*f);
    return mix(mix(fleck(v),fleck(v+vec2(1.,0.)),f.x),
               mix(fleck(v+vec2(0.,1.)),fleck(v+vec2(1.,1.)),f.x),f.y);
}

void fragment() {
    bool sheet=coating>=2;
    vec2 uv=sheet ? local.xz*.475 : UV*vec2(.773,.582);
    vec2 across=sheet ? local.xz : vec2(local.x+local.z,local.y);
    vec3 sample_rgb=texture(scan,uv).rgb;
    float value=dot(sample_rgb,vec3(.305,.574,.121));
    float dirt=texture(dust,uv*.531).g;
    float grain=texture(dust,uv*4.83+vec2(.291,.48)).r;
    float pool=band(across*vec2(1.124,.728));
    float runoff=band(across*vec2(10.194,.911));
    float pores=band(across*vec2(45.19,13.686));
    float fall=1.-smoothstep(.0,.475+pool*.716,local.y);
    float wear=.386*pool+.224*runoff+.116*pores+.148*grain+.126*dirt;
    vec3 coat;
    if (sheet) {
        float bloom=smoothstep(.506,.694,wear+.096*grain);
        float rust=smoothstep(.527,.712,wear+.088*pores+.141*(coating==3 ? 1. : 0.));
        coat=pigment.rgb*(.52+.64*value+.162*dirt);
        coat=mix(coat,lichen.rgb*(.57+.71*dirt),bloom*.75);
        coat=mix(coat,oxide.rgb*(.67+.826*grain),rust*.86);
        if (!FRONT_FACING) coat*=.62;
        METALLIC=.081;
    } else {
        float line=band(vec2(across.x*99.,across.y*3.951));
        vec3 base=wood.rgb*(.331+value*.79+line*.192+grain*.149);
        if (coating==1) {
            float lost=smoothstep(.435,.576,wear+.141*fall+line*.078);
            coat=mix(pigment.rgb*(.43+value*.96),base,lost);
        } else {
            coat=pigment.rgb*(.289+.936*value+grain*.153+line*.164);
        }
        coat*=.73+pool*.133+runoff*.18;
        coat=mix(coat,lichen.rgb*(.34+dirt),smoothstep(.518,.725,wear+.258*fall)*.627);
        coat*=1.-fall*(.316+.28*runoff);
    }
    float wet=rain*(sheet ? (FRONT_FACING ? .6+.4*pool : .13) : (.11+fall*.741)*(.361+runoff*.639));
    ALBEDO=coat*COLOR.rgb*(1.-.26*wet);
    ROUGHNESS=.866+.123*grain-(sheet ? .48 : .34)*wet;
    SPECULAR=.136;
    if (shower>.0 && FRONT_FACING && length(VERTEX)<28.) {
        vec2 flow=sheet ? vec2(local.x,local.z*-sign(local.z)) : across;
        float lane=band(flow*vec2(18.,.85)+vec2(.0,rain_clock*1.72));
        float water=shower*smoothstep(.57,.88,lane*.75+runoff*.25)*(sheet ? 1. : .36);
        ALBEDO*=1.-.18*water;
        ROUGHNESS=mix(ROUGHNESS,.19,water);
        SPECULAR+=.38*water;
    }
    NORMAL_MAP=texture(relief,uv).rgb;
    NORMAL_MAP_DEPTH=sheet ? .247 : .573;
}
