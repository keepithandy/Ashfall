shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform vec4 finish = vec4(0.,.68,.36,0.);
varying vec4 age;
uniform sampler2D flecks : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D pulp : source_color, repeat_enable, filter_linear_mipmap;
varying vec3 pos;
void vertex(){
    // The marker is set only by the map's MultiMesh batches. Loose
    // instances in another level use the parent scene's local finish.
    age=abs(INSTANCE_CUSTOM.w-.625)<.01 ? INSTANCE_CUSTOM : finish;
    pos=VERTEX;}
float tooth(vec2 p){
    vec3 s=fract(p.xyx*vec3(.0821,.0991,.1218));
    s+=dot(s,s.yxz+17.73);
    return fract((s.x+s.y)*s.z);
}
float grain(vec2 p){
    vec2 k=floor(p);
    vec2 v=fract(p);
    v*=v*(3.-2.*v);
    return mix(mix(tooth(k),tooth(k+vec2(1,0)),v.x),mix(tooth(k+vec2(0,1)),tooth(k+1.),v.x),v.y);
}
void fragment(){
    vec2 shift=fract(age.x*vec2(.074,.671));
    vec2 q=vec2(pos.x+pos.z*.41,pos.y+.72*pos.z);
    float cloud=texture(flecks,q*1.683+shift).g;
    float grade=texture(flecks,UV*3.11+shift+.37).r;
    float cut=texture(pulp,UV*vec2(.92,2.67)+shift).g;
    float ring=texture(pulp,q*vec2(1.,8.)+shift).r;
    float salt=grain(q*293.+shift*326.);
    float fleck=grain(q*55.7+shift*29.);
    float eroded=grain(q*14.8+shift*9.);
    float pitting=eroded*.471+fleck*.329+salt*.2;
    float detail=1.-smoothstep(.004,.024,length(fwidth(q)));
    float profile=COLOR.a;
    float damp=1.-smoothstep(.008,.065+.165*cloud,pos.y);
    vec3 c=COLOR.rgb;
    if(!OUTPUT_IS_SRGB){c=pow(c,vec3(2.2));}
    float glint=.085;
    float rough=.94;
    if(profile>.91){
        // Split boards, painted slats and the end grain of fence rails.
        float run=grain((UV+shift)*vec2(24.,318.)+eroded*.33);
        float split=smoothstep(.62,.73,.36*run+.45*pitting+.19*cut+.15*(age.y-.6));
        vec3 timber=vec3(.4,.297,.212);
        if(!OUTPUT_IS_SRGB){timber=pow(timber,vec3(2.2));}
        float painted=step(.024,c.b-c.r)+step(.022,c.g-c.r);
        float worn=clamp(.34*split+.78*smoothstep(.473,.628,pitting)*min(1.,painted),0.,.88);
        c=mix(c,timber,worn*age.y);
        c*=(.321+.374*cut+.263*ring+.157*grade+.33*run)*(1.-.42*split);
    }else if(profile>.72){
        // Oxide and battered galvanising.
        float blot=smoothstep(.432,.66,pitting*.667+cloud*.29+.33*grade+.15*cut+(age.y-.59)*.472);
        vec3 iron=vec3(.312,.185,.116);
        if(!OUTPUT_IS_SRGB){iron=pow(iron,vec3(2.2));}
        c=mix(c*(.673+cut*.417),iron*(.59+.938*ring),blot*.857);
        METALLIC=.218*(1.-blot);
        glint=.276;
        rough=.764;
    }else if(profile>.52){
        // Dirty glass with darkened shoulders. Keep a solid core in the
        // distance so bottle silhouettes do not sort through the weeds.
        c*=.561+.594*grade+.198*cloud+.158*eroded;
        c*=1.-.45*smoothstep(.45,.68,pitting);
        rough=.295+.235*grade;
        glint=.441;
    }else if(profile>.31){
        // Brick, clay, fragments of limewash and the old enamel finish.
        c*=.295+.583*grade+.344*cloud+.339*pitting;
        c*=1.-.437*smoothstep(.411,.68,cut*.72+.45*grade)*age.y;
    }else{
        // Paper, warped fibres and seed heads have a softer response.
        c*=.282+.421*grade+.318*cut+.532*pitting;
        c*=1.-.31*smoothstep(.56,.76,pitting);
        BACKLIGHT=c*.092;
    }
    c*=mix(.921,.637+.411*salt+.149*fleck,detail);
    float scuff=(.459+.55*cloud)*damp;
    c*=1.-scuff*(.11+.28*age.y)-.092*age.z;
    ALBEDO=c;
    if(!FRONT_FACING){NORMAL=-NORMAL;}
    ROUGHNESS=clamp(rough-.228*age.z,.273,1.);
    SPECULAR=glint;
}
