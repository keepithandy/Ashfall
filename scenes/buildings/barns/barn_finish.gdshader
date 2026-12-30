shader_type spatial;
render_mode cull_disabled, diffuse_burley;

// Use the barn's own frame for water runs. Translating or turning an
// instance never changes the weathering pattern. All surfaces use slot 0.
instance uniform vec4 barn_variation : instance_index(0) = vec4(0.0, 0.63, -1.0, 0.0);
uniform sampler2D scan : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D dust : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 pigment : source_color = vec4(.55,.51,.45,1.);
uniform vec4 oxide : source_color = vec4(.357,.222,.135,1.);
uniform vec4 moss : source_color = vec4(.234,.246,.136,1.);
uniform float rain : hint_range(0.,1.) = .3;
uniform int coating = 0; // timber, paint, zinc, patch, iron, hay, thatch, linen
varying vec3 local;

void vertex(){
    local = VERTEX;
}

float fleck(vec2 p){
    vec3 q=fract(vec3(p.xyx)*vec3(.107,.131,.0967));
    q+=dot(q,q.yzx+22.47);
    return fract((q.x+q.y)*q.z);
}

float blot(vec2 p){
    vec2 u=floor(p);
    vec2 f=fract(p);
    f=f*f*(3.-2.*f);
    return mix(mix(fleck(u),fleck(u+vec2(1.,0.)),f.x),
               mix(fleck(u+vec2(0.,1.)),fleck(u+vec2(1.,1.)),f.x),f.y);
}

void fragment(){
    bool sheet=coating==2 || coating==3;
    bool hay=coating==5 || coating==6;
    bool cloth=coating==7;
    float seed=barn_variation.x;
    float age=barn_variation.y;
    float wet=barn_variation.z<0. ? rain : barn_variation.z;
    vec2 slip=fract(vec2(seed*.357,seed*.819))*13.76;
    vec2 pos=(sheet || coating==6 ? local.xz : vec2(local.x+local.z,local.y))+slip;
    vec2 uv=sheet ? local.xz*vec2(.41,.346) : UV*vec2(.78,.553);
    if(hay){uv=UV*vec2(.362,.442);}
    if(coating==4){uv=UV*.82;}
    if(cloth){uv=UV*vec2(1.347,.808);}
    vec3 scanned=texture(scan,uv).rgb;
    float light=dot(scanned,vec3(.28,.57,.15));
    float grit=texture(dust,pos*.424+vec2(.073,.22)).g;
    float tooth=texture(dust,uv*3.84+vec2(.91,.57)).r;
    float broad=blot(pos*vec2(.627,.826));
    float lines=blot(pos*vec2(8.127,1.372));
    float rough=blot(pos*vec2(43.27,12.007));
    float tide=1.-smoothstep(.07,.46+.65*broad+.164*lines,local.y);
    float weather=.34*broad+.24*lines+.14*rough+.144*tooth+.136*grit+.31*(age-.52);
    vec3 coat;
    float damp;
    float relief_gain;
    float gloss=.138;
    if(cloth){
        // Coarse woven hemp with remnants of a dyed warp stripe. Fade
        // the threads once the weave becomes smaller than a pixel.
        vec2 weave=UV*vec2(128.,87.)*6.283185;
        vec2 weight=1.-smoothstep(vec2(.58),vec2(2.84),fwidth(weave));
        float nap=dot(cos(weave)*weight,vec2(.055,.068));
        float grime=blot(pos*vec2(7.81,4.91));
        float soil=(1.-smoothstep(.011,.259+.153*grime,UV.y));
        float warp=abs(fract(UV.x+.003*sin(UV.y*17.))-.25);
        float stripe=1.-smoothstep(.009,.013,warp);
        stripe+=1.-smoothstep(.002,.004,abs(warp-.021));
        float dye=clamp(.72-.48*grime+.247*tooth,0.,1.)*step(.1,floor(UV.x));
        coat=pigment.rgb*(.447+.533*light+.211*tooth+.166*grime+nap);
        coat*=1.-soil*(.316+.162*age);
        coat*=mix(vec3(1.),vec3(.725,.382,.294),stripe*dye);
        coat*=.71+.279*smoothstep(.015,.716,UV.y);
        gloss=.054;
        relief_gain=.273;
        damp=wet*(.084+.521*soil);
    } else if(hay){
        // Crossing wisps break up the tile without changing the lay of the reed.
        float fibre=texture(scan,uv*1.54+vec2(.217,.731)).g;
        float strand=blot(vec2(pos.x*112.,pos.y*4.1));
        float damp_edge=coating==6 ? (1.-smoothstep(2.6,4.04,local.y)) : tide;
        coat=pigment.rgb*(.354+.876*light+.323*fibre+.17*strand);
        float green=smoothstep(.61,.857,weather+damp_edge*.139);
        coat=mix(coat,moss.rgb*(.53+.62*tooth),green*(coating==6 ? .81 : .32));
        coat*=.804+.252*broad+.091*lines;
        if(coating==6){
            // Rain catches in low strips between reed bundles, especially at the eaves.
            float run=blot(vec2((pos.x+pos.y)*1.82,local.y*.42)+vec2(.11*rough,1.2));
            coat*=1.-smoothstep(.44,.84,run+.095*lines)*(.058+.284*age)*(.46+damp_edge);
        }
        damp=wet*(.174+.423*damp_edge);
        gloss=.064;
        relief_gain=coating==6 ? .504 : .73;
    } else if(sheet || coating==4){
        float pitted=weather+.135*rough+(coating==3 ? .135 : .0);
        float rust=smoothstep(.542,.699,pitted);
        float border=smoothstep(.49,.558,pitted)*(1.-rust);
        vec3 metal=pigment.rgb*(.496+.72*light+.134*grit);
        vec3 orange=oxide.rgb*(.629+.843*tooth+.21*rough);
        if(coating==4){orange*=.69;}
        coat=mix(metal,orange,rust*.91);
        coat*=1.-border*.247;
        coat=mix(coat,moss.rgb*(.64+.54*grit),smoothstep(.635,.872,weather+.105*lines)*.59);
        if(!FRONT_FACING){coat*=.634;}
        METALLIC=(1.-rust)*(sheet ? .142 : .276);
        damp=wet*(FRONT_FACING ? .53+.437*broad : .117);
        relief_gain=sheet ? .243 : .566;
        gloss=.216;
    } else {
        float vein=blot(vec2(pos.x*81.34+lines*2.4,pos.y*2.137));
        float split=smoothstep(.817,.961,vein+.067*tooth)*smoothstep(.32,.733,lines);
        float damp_edge=tide*(.68+.32*lines);
        float lifted=smoothstep(.447,.566,weather+.178*damp_edge+.071*vein-.092);
        vec3 stock=pigment.rgb;
        if(coating==1){
            vec3 bare=vec3(.492,.437,.362);
            if(!OUTPUT_IS_SRGB){bare=pow(bare,vec3(2.2));}
            stock=mix(stock,bare,lifted);
        }
        coat=stock*(.277+.93*light+.157*tooth+.177*vein);
        coat*=.726+.171*broad+.21*lines;
        coat*=1.-.382*split;
        coat=mix(coat,moss.rgb*(.427+.79*grit),smoothstep(.579,.788,weather+.232*damp_edge)*.63);
        coat*=1.-.473*damp_edge;
        damp=wet*(.14+.714*damp_edge)*(.447+.516*lines);
        relief_gain=.646;
    }
    if(!FRONT_FACING){NORMAL=-NORMAL;}
    ALBEDO=coat*COLOR.rgb*(1.-.247*damp);
    ROUGHNESS=clamp(.864+.119*tooth-(sheet ? .521 : .312)*damp,.29,1.);
    SPECULAR=gloss;
    NORMAL_MAP=texture(relief,uv).rgb;
    NORMAL_MAP_DEPTH=relief_gain;
}
