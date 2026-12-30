shader_type spatial;
render_mode diffuse_burley;
// Metric UV1 from the house kit. Wear is fixed to each surface and never
// swims with the camera. The vertex stream carries baked contact shading.
uniform sampler2D paint : source_color, hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bump : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grit : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D backing : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec2 repeat = vec2(1.0);
uniform float relief = 0.43;
uniform float rough = 0.96;
uniform float metal = 0.0;
uniform int finish = 0;
uniform float exposure = 1.0;
varying vec3 p;

float speck(vec2 v) {
    vec3 q = fract(vec3(v.xyx)*vec3(0.1031,0.0973,0.0981));
    q += dot(q,q.yzx+33.33);
    return fract((q.x+q.y)*q.z);
}
float field(vec2 v) {
    vec2 g = floor(v);
    vec2 f = fract(v);
    f = f*f*(3.0-2.0*f);
    return mix(mix(speck(g),speck(g+vec2(1.,0.)),f.x),mix(speck(g+vec2(0.,1.)),speck(g+1.),f.x),f.y);
}

void vertex() {
    p = VERTEX;
    if (finish==3) { UV = p.xz; }
}

void fragment() {
    vec2 uv = UV * repeat;
    vec3 cover = texture(paint,uv).rgb*tint.rgb;
    vec3 norm = texture(bump,uv).rgb;
    float dirt = texture(grit,UV*0.96).r;
    float grain = texture(grit,UV*3.12+vec2(.114,.5)).g;
    float band = field(UV*vec2(1.38,1.03)+p.xz*.28);
    float streak = field(UV*vec2(14.24,1.83));
    float edges = field(UV*vec2(23.61,17.86));
    float blot = band*.47+streak*.18+edges*.21+dirt*.19+grain*.09;
    float waterline = 1.0-smoothstep(-.16,.5,p.y-.38*(band-.31));
    float ceiling = smoothstep(1.83,2.89,p.y);
    float damp = (.644*waterline+.381*ceiling)*mix(.45,1.0,streak);
    float seam = smoothstep(.36,.91,blot+.23*damp);
    float grime = clamp(.197+seam*.365+damp*.34,0.,.78)*exposure;
    vec3 green = vec3(.219,.253,.114);
    vec3 rust = vec3(.394,.211,.099);
    if (!OUTPUT_IS_SRGB) {
        green = pow(green,vec3(2.2));
        rust = pow(rust,vec3(2.2));
    }
    cover *= clamp(.782+.19*dirt+.12*grain+.17*band, .61,1.14);
    if (finish==3) {
        // Corrugated metal with a lichen tide and pitted exposed steel.
        float patina = smoothstep(.491,.71,blot+streak*.089);
        cover *= mix(1.06,.567,patina);
        cover = mix(cover,green*(.461+dirt),smoothstep(.65,.737,blot)*.863);
        cover = mix(cover,rust*(.417+grain),smoothstep(.673,.779,blot+grain*.09)*.518);
    } else if (finish==4) {
        // Paint loss runs with, and tapers along, the grain of the timber.
        float wear = (streak+edges)*.184 + field(UV*vec2(75.4,7.3))*.29 + grain*.29 + waterline*.098;
        float chip = smoothstep(.61,.69,wear+(.52-grain)*.17);
        cover = mix(cover,texture(backing,UV*.72).rgb*vec3(.81,.706,.58),chip*.779);
        cover *= 1.-grime*.327;
    } else if (finish==5) {
        float patina = smoothstep(.43,.813,blot);
        cover *= mix(.98,.836,patina);
        cover = mix(cover,green*grain,smoothstep(.679,.92,blot)*.174);
    } else if (finish==6) {
        cover *= mix(1.,.77,smoothstep(.409,.729,blot));
        cover = mix(cover,vec3(dirt)*vec3(.782,.717,.584),smoothstep(.55,.84,blot)*.265);
    } else if (finish==7) {
        // Worn fabric fades in broad folds. Preserve the source weave.
        float abrasion = field(UV*vec2(3.7,5.2))*.41+grain*.278+streak*.222;
        cover *= .891+.178*grain;
        cover = mix(cover,cover*vec3(.84,.759,.62),smoothstep(.195,.756,abrasion)*.652);
    } else if (finish==8) {
        cover = mix(cover,rust*mix(.51,1.32,grain),smoothstep(.28,.61,blot)*.88);
        cover *= mix(.67,1.15,edges);
    } else if (finish==10) {
        // Mineral streaks down the enamel. Most of the original glaze
        // survives above the splash line. No new texture per appliance.
        float runoff = field(UV*vec2(31.4,2.183));
        float scale = smoothstep(.276,.769,band*.354+streak*.23+runoff*.168+.212*waterline);
        cover *= mix(vec3(.976,.956,.905),vec3(.644,.558,.391),scale*exposure*.717);
        cover *= 1.-waterline*.161;
    } else if (finish==11) {
        float stain = smoothstep(.489,.859,band*.33+dirt*.287+streak*.39);
        cover = mix(cover*vec3(1.,1.042,1.101),rust,stain*exposure*.793);
    } else if (finish==12) {
        // Original basin mirror. Lose the silver at the clipped corners,
        // keep the centre cloudy and pale enough to read as old glass.
        vec2 rim = abs(p.zy-vec2(5.044,1.578))/vec2(.147,.345);
        float edge = smoothstep(.744,1.11,max(rim.x,rim.y)+.188*(streak+edges-.93));
        float haze = .801 + .165*(p.y-1.24) + .097*band + .042*streak;
        cover = mix(cover*haze,cover*vec3(.372,.342,.246),edge*.874);
        cover += vec3(.07,.093,.117)*pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),1.72);
    }
    ALBEDO = cover*COLOR.rgb;
    NORMAL_MAP = norm;
    NORMAL_MAP_DEPTH = relief;
    METALLIC = metal;
    ROUGHNESS = clamp(rough+grain*.088,finish>=10 ? .325 : .54,1.0);
    SPECULAR = .164;
}
