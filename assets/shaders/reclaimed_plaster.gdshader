shader_type spatial;
render_mode diffuse_burley;
// Keep the scanned wall at two metres per tile. Only the undercoat,
// water and broken edges use additional lookups. Coordinates are in the
// house frame, so corners and wall segments share a continuous waterline.
uniform sampler2D limewash : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D coat_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D plaster : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D base_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D roughness_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D recess : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D masonry : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D brick_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 colour : source_color = vec3(.96,.93,.86);
uniform vec3 lower_paint : source_color = vec3(.71,.75,.67);
uniform vec4 failures[5];
uniform vec4 sills[7];
uniform float tide = .24;
uniform float rail_height = 1.01;
uniform int finish = 2;
varying vec3 p;

void vertex(){
    p = VERTEX;
}

// Continuous, low frequency variation in the outline of each single
// detached sheet. The scans supply all of the fine surface detail.
float drift(vec2 p2) {
    vec3 v = fract(vec3(p2.xyx)*vec3(.1031,.1153,.0973));
    v += dot(v,v.yzx+31.73);
    return fract((v.x+v.y)*v.z)-.5;
}
float wash(vec2 spot) {
    vec2 a = floor(spot);
    vec2 t = fract(spot);
    t = t*t*(3.-2.*t);
    return mix(mix(drift(a),drift(a+vec2(1.,0.)),t.x),
        mix(drift(a+vec2(0.,1.)),drift(a+1.),t.x),t.y);
}

void fragment(){
    // The local normal and real UVs survive the static room batches.
    vec2 uv = UV * .50;
    vec2 wall = vec2(p.x+p.z,p.y);
    vec3 coat = texture(limewash,uv).rgb;
    vec3 plaster_n = texture(coat_normal,uv).rgb;
    vec3 brick = texture(masonry,uv).rgb;
    vec3 brick_n = texture(brick_normal,uv).rgb;
    vec3 skim = texture(plaster,uv*.823+vec2(.214,.317)).rgb;
    vec3 skim_n = texture(base_normal,uv*.823+vec2(.214,.317)).rgb;
    float pits = texture(recess,uv).r;
    float rough = texture(roughness_map,uv).r;
    // Read the scan in display space for the masks in either renderer.
    float flake = OUTPUT_IS_SRGB ? skim.g : pow(max(.0,skim.g),.455);
    float grit = texture(roughness_map,uv*2.77+vec2(.156,.793)).r;
    float strand = texture(roughness_map,wall*vec2(1.95,.107)+vec2(.716,.389)).r;
    float flow = texture(roughness_map,wall*vec2(.79,.178)+vec2(.379,.271)).r;
    float scroll = sin(p.x*3.61+p.z*4.73+.65*sin(p.z*1.7-p.x*2.73));
    float fibre = (flake-.522)*.143+(grit-rough)*.048+(skim_n.x-.50)*.021;
    vec2 course = vec2(wall.x+.27*wall.y,wall.y-wall.x*.149);
    float slab = wash(course*vec2(2.41,1.931)+.74);
    float tear = wash((course+slab*.113)*vec2(6.35,8.34));
    float rind = wash(wall*vec2(27.944,17.87)+slab*1.47);
    float tracks = wash(wall*vec2(18.9,1.19)+tear*.165);
    float height = p.y - .052*scroll - fibre*.37 - .15*(flow-.64) - slab*.21 - tear*.098;
    float base = (1.-smoothstep(-.08,tide+.07,height));
    float line = 1.-smoothstep(.002,.043,abs(height-tide*.82));
    float breakage = -1.;
    float seep = 0.;
    // Broken parapets and washouts are sparse, placed on the actual plan.
    for(int i=0;i<5;i++){
        vec4 f = failures[i];
        vec3 d = p - vec3(f.x,f.y,f.z);
        // A split at roof level opens towards the eaves. A wet footing
        // sheds plaster upward from the skirting. Both follow brick courses.
        float along = length(d.xz)/f.w;
        float back = mix(d.y,-d.y,smoothstep(.55,1.19,f.y))/f.w;
        float drop = max(.0,back*.862+.071);
        float falloff = max(along*.965,drop)+.253*min(along,drop);
        breakage = max(breakage,.862-falloff);
        float sheet = 1.-smoothstep(.108,1.16,along+slab*.38+tracks*.27);
        seep = max(seep,sheet * (1.-smoothstep(.17,1.765,back)));
    }
    float bleed = 0.;
    float hairline = 0.;
    float aa = max(.0009,fwidth(wall.x)*.63);
    for(int i=0;i<7;i++){
        vec4 s = sills[i];
        float down = s.y-p.y;
        float offset = length(p.xz-s.xz)-s.w;
        float under = smoothstep(.0,.041,down)*(1.-smoothstep(.15,.83,down));
        float rim = 1.-smoothstep(0.,.20,abs(offset-.01));
        bleed = max(bleed,under*(.27*(1.-smoothstep(-.18,.03,offset))+rim*.77));
        // Fine tapered cracks start at the corner of a sill.
        float ridge = offset-.185*down-.014*sin(32.*down+float(i))-.003*sin(107.*down)-tear*.022-fibre*.042;
        hairline = max(hairline,under*(1.-smoothstep(.0011,.0012+aa,abs(ridge)))*min(1.,.0028/aa));
    }
    float drip = smoothstep(.34,.85,.61*strand+.29*flow+fibre*.42+tracks*.49+slab*.47);
    float run = clamp((.43+drip*.73)*(bleed*.71+seep*.78),.0,1.);
    float top = smoothstep(1.91,2.76,p.y)*(.15+.56*seep);
    float wet = clamp(.58*base+.073*line+.51*run+top*.57,.0,1.);
    vec3 tint = colour;
    if(finish==2){
        float painted = 1.-smoothstep(rail_height-.003,rail_height+.003,p.y+fibre*.019);
        tint = mix(tint,lower_paint,painted*(.86-.18*rough));
    }
    vec3 face = coat*tint*(.989+.067*slab+.032*tear);
    // The old paint lifts around the larger pieces of lost plaster first.
    // Edge detail comes from both photographic scans, not cell clusters.
    float scar = breakage + .638*slab + .337*tear + .127*rind + fibre*.60
        + .054*scroll + .053*(flow-.73) + .035*(strand-.73);
    if(finish==9){
        // Stained plaster ceiling. A plaster ceiling has no brick backing.
        wet = clamp(.12+seep*.72+bleed*.21,.0,1.);
        scar = -1.;
        hairline = .0;
    }
    // Two thin mineral edges surround the exposed courses. A filtered
    // transition keeps the rim readable in motion and at oblique angles.
    float edge = clamp(fwidth(scar)*.85,.023,.129);
    float powder = smoothstep(.122-edge,.212+edge,scar+.023*wet+.076*tear);
    float exposed = smoothstep(.285-edge,.285+edge,scar);
    float lip = smoothstep(.227-edge,.266+edge,scar)*(1.-exposed);
    vec3 sand = mix(skim,coat,.36)*vec3(1.078,1.042,1.006);
    vec3 core = mix(sand,brick*vec3(.964,.819,.694),exposed);
    face = mix(face,core,powder);
    face *= 1.-.11*lip;
    vec3 norm = mix(plaster_n,skim_n,powder);
    norm = mix(norm,brick_n,exposed);
    if(finish==0){
        face = brick*colour;
        norm = brick_n;
        hairline = .0;
    }
    face *= mix(vec3(1.),vec3(.67,.622,.508),wet*(1.-.37*exposed));
    face *= 1.-hairline*.54;
    face *= mix(.957,1.015,rough);
    ALBEDO = face*COLOR.rgb;
    NORMAL_MAP = norm;
    NORMAL_MAP_DEPTH = finish==0 ? .42 : mix(.31,.5,powder);
    ROUGHNESS = clamp(.70+.27*rough-.11*wet,.62,.99);
    SPECULAR = .135;
    AO = mix(1.,pits,.43);
    AO_LIGHT_AFFECT = .11;
}
