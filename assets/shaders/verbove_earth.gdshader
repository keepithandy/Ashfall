shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

// The four data components are road, cart lane, footpaths and field cover.
// They are sampled on the same ground as the character collision surface.
uniform sampler2D street_field : filter_linear_mipmap, repeat_disable;
uniform sampler2D turf : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D turf_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grit : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grit_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D leaf : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D leaf_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tar : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tar_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D farm_furrows_diffuse : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D farm_furrows_nor_gl : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D farm_furrows_rough : filter_linear_mipmap, repeat_enable;
uniform sampler2D farm_soil_diffuse : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D farm_soil_nor_gl : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D farm_soil_rough : filter_linear_mipmap, repeat_enable;
uniform sampler2D drift : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_black;
uniform float rain : hint_range(0,1) = .30;
uniform float autumn : hint_range(0,1) = .43;
uniform float road_wear : hint_range(0,1) = .67;
uniform float verge : hint_range(0,1) = .64;
#include "res://assets/shaders/verbove/water_film.gdshaderinc"
#include "res://assets/shaders/verbove/rain_cover.gdshaderinc"
uniform vec3 reflected_sky;
varying vec3 wp;
varying vec2 field_axis;

float hash2(vec2 p) {
    vec3 v=fract(p.xyx*vec3(.1031,.103,.0973));
    v+=dot(v,v.yzx+33.33);
    return fract((v.x+v.y)*v.z);
}
float noise2(vec2 p) {
    vec2 i=floor(p);
    vec2 u=fract(p);
    u=u*u*(3.-2.*u);
    return mix(mix(hash2(i),hash2(i+vec2(1,0)),u.x),
               mix(hash2(i+vec2(0,1)),hash2(i+vec2(1,1)),u.x),u.y);
}

void vertex(){
    wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    field_axis=UV2;
}

void fragment(){
    vec2 p=wp.xz;
    vec4 paths=texture(street_field,(p+vec2(700.,750.))/vec2(1400.,1500.));
    paths*=1.-smoothstep(16.,95.,max(abs(p.x)-700.,abs(p.y)-750.));
    float near_detail=1.0-smoothstep(48.,146.,distance(wp,CAMERA_POSITION_WORLD));
    float clearing=noise2(p*.023);
    float patch=noise2(p*.127+4.6);
    float clump=noise2(p*.762+vec2(4.8,7.2));
    float mottling=noise2(p*2.51);
    float edge=((clump-.47)*.124+(mottling-.5)*.063)*near_detail;
    float height=wp.y-(.0045*p.y-.65);
    float damp=1.-smoothstep(.13,1.86,height+edge*3.);
    vec2 tu=p*.449;
    vec2 gu=mat2(vec2(.824,.566),vec2(-.566,.824))*p*.312;
    vec2 lu=p*.42;
    vec2 au=p*.221;
    vec3 green=texture(turf,tu).rgb;
    vec3 earth=texture(leaf,lu).rgb;
    vec3 gravel=texture(grit,gu).rgb;
    vec3 road=texture(tar,au).rgb;
    vec3 g_n=texture(turf_n,tu).rgb;
    vec3 l_n=texture(leaf_n,lu).rgb;
    vec3 r_n=texture(grit_n,gu).rgb;
    vec3 a_n=texture(tar_n,au).rgb;
    float fine=dot(green,vec3(.26,.58,.16));
    float light=dot(gravel,vec3(.26,.58,.16));
    float shade=clamp(.64*clearing+.27*patch+.19*clump,0.,1.);
    vec3 moss=mix(vec3(.129,.192,.103),vec3(.298,.338,.179),shade);
    moss=mix(moss,vec3(.413,.346,.201),autumn*smoothstep(.40,.84,patch)*.74);
    vec3 grass=mix(moss*(.52+fine*1.42),green*vec3(.69,.72,.61),.23);
    float forest=clamp(COLOR.r+smoothstep(.56,.83,1.-clearing)*.28+smoothstep(.70,.96,patch)*.41,0.,1.);
    // Wetter earth on the floodplain. Vary leaf density by canopy and root zone.
    vec3 loam=mix(earth*vec3(.79,.70,.57),vec3(.233,.198,.153)*(.58+light),.37);
    vec3 ground=mix(grass,loam,max(forest*.78,damp*.86));
    vec3 normal=mix(g_n,l_n,max(forest,damp));
    // Curved furrows and headlands derive from the same farm coordinates
    // used to place the apple trees. A few rut pairs survive in old stubble.
    float row=field_axis.x;
    // Traverse the middle of the scanned bed continuously. Its side borders
    // would otherwise tile into a grid across a curved field.
    vec2 beds=vec2(.5+.326*sin(UV.x*.639+row*.036),row*.17765+.014*clump);
    vec2 farmuv=gu*1.394;
    vec3 clods=texture(farm_soil_diffuse,farmuv).rgb;
    vec3 braid=texture(farm_furrows_diffuse,beds).rgb;
    vec3 clod_n=texture(farm_soil_nor_gl,farmuv).rgb;
    vec3 bed_n=texture(farm_furrows_nor_gl,beds).rgb;
    vec2 direction=vec2(cos(UV.y),sin(UV.y));
    bed_n.xy=mat2(direction,vec2(-direction.y,direction.x))*(bed_n.xy-.5)+.5;
    float runout=field_axis.y+near_detail*(clump-.51)*1.22;
    float cultivated=smoothstep(.063,.237,paths.a)*smoothstep(-.25,2.56,runout);
    float margin=1.-smoothstep(1.14,5.1,runout);
    float raked=smoothstep(.56,.69,paths.a)*(1.-smoothstep(.81,.94,paths.a));
    float pasture=smoothstep(.342,.47,paths.a)*(1.-smoothstep(.56,.69,paths.a));
    float orchard=smoothstep(.83,.96,paths.a);
    float furrows=.5+.5*cos(row*8.93+clump*.376+mottling*.115);
    float sidecut=(furrows-.5)*(1.-smoothstep(.083,.482,fwidth(row)));
    float ridge=.5+.5*sin(row*.966+.33*clump);
    float tyre=1.-smoothstep(.085,.32,abs(abs(mod(row+5.5,11.)-5.5)-.712));
    float trackwear=tyre*(1.-smoothstep(.04,.32,fwidth(row)))*smoothstep(.31,.63,patch)*.28;
    vec3 crop=mix(vec3(.401,.327,.167),vec3(.306,.288,.146),pasture);
    crop=mix(crop,mix(vec3(.256,.194,.132),loam,.38),raked);
    crop=mix(crop,mix(vec3(.191,.245,.123),grass,.55),orchard);
    crop*=.624+fine*.712+.199*clearing+(ridge-.5)*.122+sidecut*(.257+.373*raked-.19*orchard);
    float burrow=raked*(1.-margin)*(.511+.21*clump-.17*patch);
    vec3 old_rows=mix(clods,braid,burrow);
    crop=mix(crop,old_rows*(.912+.119*clearing),raked*.871);
    crop=mix(crop,clods,clamp(trackwear+.34*margin+.32*smoothstep(.48,.92,patch),0.,.89));
    ground=mix(ground,crop,cultivated*.94);
    normal=mix(normal,mix(clod_n,bed_n,burrow),cultivated*max(raked,margin)*.737);
    float soil_tex=mix(texture(farm_soil_rough,farmuv).r,texture(farm_furrows_rough,beds).r,burrow);
    // Distinct pale shoulders, eroded tarmac margins and two wheel ruts.
    float shoulders=smoothstep(.245,.415,paths.r+edge*1.14+(patch-.5)*.057);
    float asphalt=smoothstep(.474,.532,paths.r+(edge*1.35+(patch-.5)*.063)*road_wear);
    float lane=smoothstep(.288,.649,paths.g+edge*2.14);
    float walk=smoothstep(.28,.65,paths.b+edge*1.48);
    float track=1.-smoothstep(.034,.104,abs(paths.g-.778+edge*.39));
    float middle=smoothstep(.844,.969,paths.g+edge*.47);
    float tufts=middle*smoothstep(.22,.84,patch+edge)*verge;
    vec3 grit_stone=mix(gravel*vec3(.87,.806,.709),vec3(.349,.308,.249)*(.54+light),.331);
    vec3 shingle=mix(grit_stone,loam,.16)+vec3(.029,.024,.018);
    shingle*=.861+.19*patch+.18*clump;
    vec3 worn=mix(shingle,loam,.23+.269*track);
    worn=mix(worn,grass,tufts);
    ground=mix(ground,mix(worn,shingle,shoulders),max(lane,shoulders));
    ground=mix(ground,mix(shingle,loam,.54),walk*(1.-shoulders)*.91);
    ground=mix(ground,mix(loam,clods,.36),max(lane,walk)*.223);
    normal=mix(normal,r_n,max(max(lane,shoulders),walk));
    float cracks=clamp(road_wear*smoothstep(.79,.942,clump*.56+mottling*.38+fine*.099)*.549,0.,1.);
    float scars=(1.-smoothstep(.015,.069,abs(paths.r-.797+edge*.18)))*.53;
    vec3 tarred=mix(road*vec3(.855,.877,.838),vec3(.231,.238,.225)*(.795+light*.57),.39);
    tarred*=.902+.158*patch+.113*clump-.154*scars;
    ground=mix(ground,mix(tarred,mix(worn,tarred*.48,.62),cracks),asphalt);
    normal=mix(normal,a_n,asphalt);
    // Centimetre chips at the narrow seams of an old resurfacing job.
    // A filtered edge disappears before it can shimmer in the distance.
    float granules=noise2(p*16.78);
    float vein=noise2(p*.497+vec2(.25,-.433)*clump+vec2(.097,.073)*mottling);
    float crack=abs(vein-.456+(granules-.47)*.012);
    float aa=clamp(fwidth(vein)*.72,.00074,.06);
    float seam=(1.-smoothstep(.0015,.0032+aa,crack))*min(.0033/aa,1.);
    float faults=smoothstep(.33,.66,mottling*.17+patch*.38+.45*clump);
    float broken=seam*road_wear*faults*asphalt*near_detail;
    float chip=smoothstep(.61,.846,clump*.38+fine*.174+granules*.331+light*.205);
    float lane_edge=1.-smoothstep(.031,.259,abs(paths.r-.452));
    float verge_cover=smoothstep(.389,.724,patch*.462+granules*.19+mottling*.24+.108*clump);
    float mulch=clamp(verge_cover*(lane_edge*.89+max(lane,walk)*.58+forest*.25),.0,1.)*verge;
    ground=mix(ground,loam*(.88+.477*fine),mulch);
    normal=mix(normal,l_n,mulch);
    // Exposed stone on the beaten line. Silt collects in the wheel ruts
    // and the outermost shoulder breaks into old leaf litter.
    float tread=max(lane,walk)*(1.-asphalt);
    float fines=smoothstep(.41,.82,.41*clump+.38*mottling+.25*granules);
    float facets=.69+.44*granules+.49*(light-.38)+.24*fines;
    vec3 buff=vec3(.339,.287,.215)*facets;
    ground=mix(ground,buff,tread*(.39-.17*track+.116*chip));
    ground=mix(ground,mix(gravel,shingle,.47),tread*chip*.553);
    normal=mix(normal,r_n,tread*.574);
    float erode=(chip*.59+broken*.66)*(near_detail*road_wear)*asphalt;
    ground=mix(ground,gravel*vec3(.789,.732,.652),erode);
    normal=mix(normal,r_n,erode);
    // Old cart tracks break into two dusty strips at the field edge.
    // The road mask also clips the grass, leaving growth on the spine.
    float turnoff=(1.-COLOR.b)*(1.-asphalt)*(1.-walk);
    float print_wear=smoothstep(.23,.839,paths.g+edge*1.78);
    float packed=turnoff*max(print_wear,lane*.83);
    float crumbs=.749+.62*light+.164*granules+.146*(clump-.5);
    vec3 silt=mix(vec3(.384,.316,.213)*crumbs,clods*.849+.071,.366);
    silt=mix(silt,loam,.231*patch+.11*verge);
    ground=mix(ground,silt,packed*.794);
    normal=mix(normal,mix(clod_n,r_n,.314),packed*.825);
    // The same clay is carried out along gravel lanes by the fields.
    // The verge mask drops away in town. Leave asphalt and paths alone.
    float soft_lane=(1.-COLOR.a)*COLOR.b*(1.-asphalt)*(1.-shoulders)*(1.-walk)*lane;
    float stripe=1.-smoothstep(.012,.119,abs(paths.g-.785+edge*.692+.041*(patch-.5)));
    float grains=dot(clods,vec3(.28,.55,.17));
    float rut_tone=.781+.212*patch+.143*clump+.233*mottling-.146*stripe;
    float specks=.676+light*.528+grains*.321+.193*granules;
    vec3 dust=mix(vec3(.391,.329,.246)*specks,clods+.043,.247)*rut_tone;
    dust=mix(dust,loam,.114+.157*stripe*clump);
    float grassy=smoothstep(.849,.976,paths.g+edge*.55)*smoothstep(.371,.737,patch*.764+.385*clump+.16*mottling);
    dust=mix(dust,mix(grass,loam,.332),grassy*(.446+.364*verge));
    float spread=smoothstep(.27,.64,paths.g+edge*2.25+.138*(clump-.45));
    ground=mix(ground,dust,soft_lane*spread*(.813+.113*stripe+.066*granules));
    normal=mix(normal,mix(mix(r_n,clod_n,.558),g_n,grassy),soft_lane*.717);
    // Fallen leaves collect against rough ground, at the lips of the
    // ditches and under the orchard. Use the same dry bands as the grass.
    vec2 drift_uv=mat2(vec2(.887,.462),vec2(-.462,.887))*p*.532;
    drift_uv+=vec2(patch,clearing)*.37+vec2(clump,mottling)*.019;
    vec3 litter=texture(drift,drift_uv).rgb;
    float drift_luma=dot(litter,vec3(.294,.58,.126));
    float dry_band=sin(p.x*.238+p.y*.177)+.61*cos(.594*p.y-.193*p.x);
    float bank=1.-smoothstep(.09,.33,abs(max(paths.r,paths.g)-.323)+edge);
    float grassland=(1.-asphalt)*(1.-.84*tread)*(1.-.85*shoulders);
    float fallow=1.-cultivated*(1.-.93*orchard)*(1.-margin*.78);
    float wild=grassland*fallow;
    float dry=smoothstep(.29,.74,.398*patch+.22*clump+.227*clearing+.12*mottling+.136*dry_band);
    float lichen=smoothstep(.53,.81,.53*clump+.231*mottling+.27*(1.-patch)+.12*damp);
    float auburn=clamp(.13+.978*autumn,.13,1.);
    float pale=smoothstep(.37,.8,.32*clearing+.21*clump+.34*mottling+.24*granules);
    // Ochre stubble, pale crushed brick and muted moss alternate in the
    // openings. Preserve the tilled beds and the centre of the pavement.
    vec3 straw=mix(vec3(.338,.238,.135),vec3(.533,.401,.218),pale);
    straw*=.548+.632*fine+.417*grains+.124*granules;
    vec3 bog=mix(vec3(.125,.167,.089),vec3(.227,.271,.119),fine+.32*clump);
    ground=mix(ground,straw,dry*wild*(.411+.46*autumn)*(1.-.68*damp));
    ground=mix(ground,bog,lichen*wild*(.532+.282*damp));
    vec3 ash=mix(gravel*vec3(.99,.894,.789),vec3(.465,.418,.348)*facets,.474);
    float dusting=smoothstep(.564,.789,.367*patch+.245*mottling+.21*granules+.271*light);
    ground=mix(ground,ash,dusting*(.26*wild+.41*bank+.174*tread)*(1.-asphalt));
    float lee=clamp(.117+.482*forest+.26*damp+bank*.708*verge+orchard*.26,0.,1.);
    float speckle=.316*patch+.254*clump+.221*mottling+.174*granules+.04*dry_band;
    float windrow=smoothstep(.567,.754,speckle+.226*lee);
    float scrap=smoothstep(.61,.722,.195*patch+.335*mottling+.247*clump+.231*granules);
    float reach=clamp(wild+bank*verge*.76+tread*.117,0.,1.)*(1.-asphalt);
    float colour=smoothstep(.13,.46,drift_luma+.38*(litter.r-litter.b));
    float cover=clamp(.77*windrow+.46*scrap+.162*lee,0.,1.)*reach*(.53+.47*near_detail);
    cover*=smoothstep(.0,.047,drift_luma);
    vec3 russet=mix(vec3(.216,.137,.081),vec3(.593,.333,.134),colour);
    vec3 mast=mix(litter*vec3(1.078,.871,.697),russet*(.596+.863*drift_luma),.415*auburn);
    ground=mix(ground,mast,cover*(.63+.35*auburn));
    normal=mix(normal,l_n,cover*.68);
    // Cool silt in the wet hollows and clay along washed-out tracks.
    float silt_bank=smoothstep(.446,.771,.62*patch+.311*clump+.25*granules);
    vec3 clay=mix(clods*vec3(1.184,.894,.693),vec3(.337,.208,.117)*crumbs,.42);
    ground=mix(ground,clay,(.29*bank+.178*tread+.167*wild)*silt_bank*(1.-asphalt));
    ground*=mix(vec3(1.),vec3(.793,.876,.867),damp*(1.-asphalt)*(.36+.521*clump));
    ground*=1.-broken*.758;
    ground*=.913+.174*granules+.121*(mottling-.45);
    // Keep the authored baseline in the lee of roofs and bridge decks.
    bool exposed=film>.001 && cover_height(p)<wp.y+.25;
    float local_rain=exposed ? mix(rain,1.,film) : rain;
    float wet=clamp(local_rain*(.33+.48*patch+track*lane*.26+asphalt*scars*.52)+damp*.84,0.,1.);
    float puddle=smoothstep(.556,.719,patch*.52+clump*.29+scars*.23+track*lane*.17+mottling*.062)*local_rain;
    ALBEDO=ground*(1.-.278*wet-.17*puddle)*(.93+.11*clearing)*COLOR.g;
    NORMAL_MAP=normal;
    NORMAL_MAP_DEPTH=mix(.79,.56,asphalt)*(.69+.31*near_detail);
    ROUGHNESS=clamp(.967-.32*wet-.50*puddle-.062*asphalt,.14,.99);
    ROUGHNESS=mix(ROUGHNESS,max(.29,soil_tex-.12*wet),cultivated*.41);
    SPECULAR=.22+.24*wet;
    if (exposed && near_detail>.0) {
        float dst=length(VERTEX);
        float smooth_road=asphalt+.39*tread;
        float sheet=standing_water(p,paths.rgb)*near_detail;
        float film_wet=film*(.36+.51*smooth_road+.12*patch);
        float fresnel=pow(1.-clamp(dot(VIEW,NORMAL),0.,1.),3.);
        ALBEDO*=1.-.29*film_wet-.16*sheet;
        float gloss=(.032+.16*fresnel)*film_wet + sheet*(.095+.39*fresnel);
        EMISSION=reflected_sky*gloss;
        ROUGHNESS=mix(ROUGHNESS,.36-.15*asphalt,film_wet);
        ROUGHNESS=mix(ROUGHNESS,.105,sheet);
        SPECULAR=mix(SPECULAR,.61,max(film_wet,sheet));
        NORMAL_MAP_DEPTH*=1.-.91*sheet;
        if (dst<13. && moving_water() && smooth_road>.01) {
            vec2 slope=rain_gradient(p,dst);
            NORMAL_MAP.xy+=slope*.21;
            NORMAL_MAP_DEPTH+=sheet*.54;
            EMISSION+=reflected_sky*(slope.x+.5*slope.y)*(.064*asphalt+.34*sheet);
        }
    }
}
