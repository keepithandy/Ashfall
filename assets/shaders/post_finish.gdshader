shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Drawn below all HUD layers, after transparent world surfaces and the native environment.
uniform sampler2D frame : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform int debug_view;
uniform float temperature;
uniform float tint;
uniform float vibrance;
uniform float lift;
uniform float gamma;
uniform float gain;
uniform float shadows;
uniform float highlights;
uniform float shadow_tint;
uniform float highlight_tint;
uniform float local;
uniform float meter;
uniform float wood;
uniform float greens;
uniform float cyan;
uniform float bleach;
uniform float fxaa;
uniform float sharp;
uniform float clarity;
uniform float fringe;
uniform float distortion;
uniform float zoom_blur;
uniform float vignette;
uniform float opening;
uniform float soft;
uniform float bloom;
uniform float threshold;
uniform float spread;
uniform float halation;
uniform float streak;
uniform float flare;
uniform float dirt;
uniform float grain;
uniform float grain_size;
uniform float grain_rate;
uniform float dither;
uniform float fade;
uniform float sepia;
uniform float gate;
uniform float aspect;
uniform float scan;
uniform float chroma_bleed;
uniform float tracking;
uniform float dust;
uniform float grade_weight = 1.;
uniform sampler2D table_tex : filter_linear, repeat_disable;
uniform float table_size = 0.;
uniform float lut_mix;
uniform bool freeze = false;
uniform float fixed_time = 0.;
uniform bool reduced_motion = false;

float luma(vec3 c) { return dot(c,vec3(.2126,.7152,.0722)); }
float hash(vec2 p) {
    vec3 q = fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
    q += dot(q,q.yzx+33.33);
    return fract((q.x+q.y)*q.z);
}
vec3 rgb(vec2 uv) { return textureLod(frame,uv,0.).rgb; }
vec3 blur(vec2 uv,float level) { return textureLod(frame,uv,level).rgb; }
float light_mask(vec3 c) {
    return smoothstep(threshold*.72,threshold*1.18,luma(c));
}
vec3 glow(vec3 c) { return c*light_mask(c); }
vec3 fast_aa(vec2 uv, vec2 px, vec3 c) {
    float a = luma(rgb(uv+px*vec2(-1.,-1.)));
    float b = luma(rgb(uv+px*vec2(1.,-1.)));
    float d = luma(rgb(uv+px*vec2(-1.,1.)));
    float e = luma(rgb(uv+px*vec2(1.,1.)));
    float lo = min(luma(c),min(min(a,b),min(d,e)));
    float hi = max(luma(c),max(max(a,b),max(d,e)));
    if (hi-lo < max(.028,hi*.095)) return c;
    vec2 axis = vec2(d+e-a-b,a+d-b-e);
    float cutoff = max(.008,(a+b+d+e)*.032);
    axis = px * clamp(axis/(min(abs(axis.x),abs(axis.y))+cutoff),vec2(-6.),vec2(6.));
    vec3 inner = (rgb(uv-axis*.16667)+rgb(uv+axis*.16667))*.5;
    vec3 outer = inner*.5+(rgb(uv-axis*.5)+rgb(uv+axis*.5))*.25;
    return luma(outer)<lo || luma(outer)>hi ? inner : outer;
}
vec3 grade(vec3 c) {
    c = max(vec3(0.),c);
    float y = luma(c);
    float warm = smoothstep(.015,.14,c.r-c.b)*smoothstep(-.02,.06,c.g-c.b);
    float green = smoothstep(.0,.12,c.g-max(c.r*.91,c.b));
    float blue = smoothstep(.01,.16,c.b-c.r)*smoothstep(-.06,.05,c.b-c.g);
    float chroma = max(c.r,max(c.g,c.b))-min(c.r,min(c.g,c.b));
    float scale = 1.+warm*(wood-1.)+green*(greens-1.)+blue*(cyan-1.);
    c = mix(vec3(y),c,max(0.,scale*(1.+vibrance*(1.-smoothstep(.05,.5,chroma)))));
    float shade = 1.-smoothstep(.09,.62,y);
    float bright = smoothstep(.38,.92,y);
    c *= vec3(1.,1.,1.) + vec3(.19,.026,-.24)*temperature + vec3(.06,-.115,.08)*tint;
    c *= vec3(1.)+shade*shadow_tint*vec3(-.29,.025,.31)+bright*highlight_tint*vec3(.16,.05,-.19);
    c *= 1.+shade*shadows*.56;
    c += vec3(lift)*(1.-smoothstep(0.,.6,y));
    c = pow(max(c,vec3(0.)),vec3(1./gamma))*gain;
    c /= vec3(1.)+max(c-vec3(.54),vec3(0.))*.78*highlights;
    vec3 silver = mix(2.*c*y,1.-2.*(1.-c)*(1.-y),smoothstep(.35,.65,y));
    c = mix(c,silver,bleach);
    c = mix(c,vec3(.085,.103,.092)+c*.79,fade);
    c = mix(c,luma(c)*vec3(1.17,1.0,.76),sepia);
    if (table_size>1. && lut_mix>0.) {
        vec3 index = clamp(c,vec3(0.),vec3(1.))*(table_size-1.);
        vec2 coords = (index.rg+.5)/table_size;
        coords.x = (coords.x+floor(index.b))/table_size;
        vec3 lower = textureLod(table_tex,coords,0.).rgb;
        vec3 upper = textureLod(table_tex,coords+vec2(1./table_size,0.),0.).rgb;
        c = mix(c,mix(lower,upper,fract(index.b)),lut_mix);
    }
    return c;
}
float smudges(vec2 uv) {
    float marks = .0;
    for(int i=0;i<3;i++) {
        vec2 g = uv*vec2(12.,8.)*(1.+float(i)*1.63);
        vec2 cell = floor(g);
        vec2 center = vec2(hash(cell),hash(cell+7.))*.6+.2;
        float r = length(fract(g)-center);
        marks += (1.-smoothstep(.02,.21,r))*pow(hash(cell-2.),3.);
    }
    return marks;
}
vec3 false_color(float y) {
    if (y<.025) return vec3(.34,.06,.57);
    if (y<.1) return vec3(.14,.32,.81);
    if (y<.175) return vec3(.2,.68,.81);
    if (y<.235) return vec3(.24,.83,.45);
    if (y<.7) return vec3(y);
    if (y<.9) return vec3(.96,.79,.12);
    return vec3(.99,.19,.12);
}
void fragment() {
    vec2 px = SCREEN_PIXEL_SIZE;
    vec2 uv = SCREEN_UV;
    vec2 delta = uv-.5;
    float r2 = dot(delta,delta)*2.;
    float t = freeze ? fixed_time : TIME;
    float phase = reduced_motion ? 0. : t;
    vec3 raw = rgb(uv);
    vec3 c = raw;
    if (debug_view!=12) {
        uv = .5+delta*(1.+r2*distortion)/max(1.,1.+distortion);
        if (gate>.0) uv += px*gate*vec2(sin(phase*4.7),cos(phase*7.2));
        if (tracking>.0) {
            float h = fract(uv.y+phase*.17);
            uv.x += .024*tracking*exp(-abs(h-.55)*65.)*sin(uv.y*230.+phase*9.);
        }
        c = rgb(uv);
        if (fxaa>0.) c = mix(c,fast_aa(uv,px,c),fxaa);
        if (sharp>0.) {
            vec3 avg = .25*(rgb(uv+vec2(px.x,0.))+rgb(uv-vec2(px.x,0.))+rgb(uv+vec2(0.,px.y))+rgb(uv-vec2(0.,px.y)));
            c += clamp(c-avg,vec3(-.08),vec3(.08))*sharp*1.7;
        }
        if (fringe>0.) {
            vec2 offset = delta*px*fringe*r2*2.;
            c.rb += vec2(rgb(uv+offset).r, rgb(uv-offset).b)-rgb(uv).rb;
        }
        if (zoom_blur>0.) {
            vec3 sum = vec3(0.);
            for(int i=0;i<8;i++) sum += rgb(uv-delta*(float(i)*.012*r2*zoom_blur));
            c = mix(c,sum*.125,min(1.,zoom_blur*2.));
        }
        if (chroma_bleed>0.) {
            vec3 smear = blur(uv-vec2(4.*px.x,0.),2.);
            c = mix(c,vec3(luma(c))+smear-luma(smear),chroma_bleed);
        }
        if (abs(clarity)>.0) c += clamp(c-blur(uv,2.5),vec3(-.15),vec3(.15))*clarity;
        if (local>.0) c *= clamp(1.+(.42-luma(blur(uv,5.)))*local,.72,1.34);
        if (meter>.0) {
            float luminance = 0.;
            for(int i=0; i<4; i++) {
                for(int j=0; j<3; j++) {
                    luminance += luma(blur((vec2(float(i),float(j))+.5)/vec2(4.,3.),6.));
                }
            }
            c *= mix(1.,clamp(.34/max(.015,luminance/12.),.72,1.45),meter);
        }
        c = mix(c,grade(c),grade_weight);
        if (bloom+halation+streak+flare+dirt>0.) {
            vec3 mid = glow(blur(uv,spread));
            vec3 broad = glow(blur(uv,spread+1.65));
            vec3 halo = mid*.58+broad*.42;
            vec3 light = halo*bloom*.75;
            light += vec3(1.,.32,.11)*halation*max(0.,luma(halo)-luma(glow(raw)));
            if (dirt>0.) light += broad*smudges(uv)*dirt*.95;
            if (streak>0.) {
                for(int i=1;i<=6;i++) {
                    vec2 off = vec2(float(i*i)*px.x*2.,0.);
                    light += (glow(blur(uv+off,2.))+glow(blur(uv-off,2.)))*streak*vec3(.042,.059,.092)*(1.-float(i)*.12);
                }
            }
            if (flare>0.) {
                light += flare*(glow(blur(.5-delta*.86,3.))*vec3(.11,.17,.15)
                    +glow(blur(.5-delta*.52,3.))*vec3(.15,.08,.047));
            }
            c += light*max(vec3(0.),vec3(1.)-c);
        }
        float v = smoothstep(opening,opening+soft,sqrt(r2)*1.4142);
        c *= 1.-v*vignette;
        float tick = floor(phase*grain_rate);
        vec2 pix = floor(SCREEN_UV/px);
        if (grain>0.) c += (hash(floor(pix/grain_size)+tick*13.7)-.5)*grain*(.22+.78*sin(3.14159*clamp(luma(c),0.,1.)));
        if (dither>0.) c += (hash(pix+19.)-hash(pix+37.))*dither/255.;
        if (dust>0.) {
            vec2 p = pix/4.;
            c += dust*.46*step(.9985,hash(floor(p)+floor(phase*12.)))*(1.-smoothstep(.1,.49,length(fract(p)-.5)));
        }
        c *= 1.-scan*mod(pix.y,2.);
        if(aspect>0.) {
            float ratio = px.y/px.x;
            if (abs(delta.y)>.5*ratio/aspect || abs(delta.x)>.5*aspect/ratio) c=vec3(0.);
        }
    }
    if (debug_view==8) c=vec3(luma(c));
    else if (debug_view==9) c=max(c.r,max(c.g,c.b))>=.985 ? vec3(1.,.18,.08) : (luma(c)<.022 ? vec3(.09,.37,1.) : vec3(luma(c)));
    else if (debug_view==10) c=false_color(luma(c));
    else if (debug_view==11) c=vec3(abs(luma(raw)-luma(blur(uv,1.5)))*5.);
    else if (debug_view==12) c=vec3(light_mask(blur(uv,spread)));
    COLOR=vec4(clamp(c,vec3(0.),vec3(1.)),1.);
}
