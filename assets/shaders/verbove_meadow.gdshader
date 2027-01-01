shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;

uniform sampler2D ground : filter_nearest, repeat_disable;
uniform sampler2D mask_map : filter_linear, repeat_disable;
uniform sampler2D footprint : filter_linear, repeat_disable, hint_default_black;
uniform float sway : hint_range(0.,2.) = .73;
uniform float growth : hint_range(0.,1.5) = 1.;
uniform float straw : hint_range(0.,1.) = .43;
uniform vec3 ranges = vec3(16.,36.,74.);
uniform vec2 storm_wind;
uniform float soaked;
varying vec3 hue;
varying float light;

void vertex() {
    vec2 p=MODEL_MATRIX[3].xz+UV2;
    vec2 at=(p+vec2(700.,750.))*.5;
    vec2 f=fract(at);
    ivec2 cell=clamp(ivec2(floor(at)),ivec2(0),ivec2(699,749));
    vec4 a=texelFetch(ground,cell,0);
    vec4 b=texelFetch(ground,cell+ivec2(1,0),0);
    vec4 c=texelFetch(ground,cell+ivec2(0,1),0);
    vec4 d=texelFetch(ground,cell+ivec2(1,1),0);
    vec4 g=mix(mix(a,b,f.x),mix(c,d,f.x),f.y);
    g.r=(f.x+f.y<=1.) ? (a.r*(1.-f.x-f.y)+b.r*f.x+c.r*f.y) : (d.r*(f.x+f.y-1.)+b.r*(1.-f.y)+c.r*(1.-f.x));
    vec4 road=textureLod(mask_map,(p+vec2(700.,750.))/vec2(1400.,1500.),0.);
    float margin=1.-smoothstep(.303,.44,road.r);
    margin*=1.-smoothstep(.311,.562,max(road.g,road.b));
    float dst=length(CAMERA_POSITION_WORLD-vec3(p.x,g.r,p.y));
    float scale=clamp(g.g*1.22,0.,1.37)*margin*growth;
    scale*=1.-smoothstep(ranges.y,ranges.z,dst);
    scale*=1.-smoothstep(.0,.162,UV.x)*(smoothstep(ranges.x,ranges.y,dst)*.381);
    scale*=1.-.22*g.a;
    scale*=1.-smoothstep(.0,.26,max(abs(p.x)-699.,abs(p.y)-749.));
    float barley=smoothstep(.545,.82,g.b);
    float hay=smoothstep(.215,.492,g.b)*(1.-barley);
    float ear=step(1.5,UV.x);
    scale*=1.+.287*hay+1.422*barley;
    // Old grain parcels have short lodged patches among the taller heads.
    float lay=smoothstep(.73,1.4,sin(.438*p.x+.627*p.y)+.67*cos(.92*p.y-.15*p.x));
    scale*=1.-lay*barley*.437;
    scale*=mix(1.,barley*1.16*(1.-smoothstep(16.,29.,dst)),ear);
    scale*=.63+.37*smoothstep(-.415,.02,g.b);
    float area=sin(p.x*.348+p.y*.269)+.64*sin(.817*p.x-.34*p.y);
    scale*=.994+.178*area;
    // Press down the blades beneath small objects. The outer fringe is
    // soft so it runs into the weeds in the reusable group scenes.
    float pressed=0.;
    if(dst<42.){
        pressed=textureLod(footprint,(p+vec2(700.,750.))/vec2(1400.,1500.),0.).r;
        pressed*=1.-smoothstep(29.,42.,dst);
    }
    scale*=1.-.971*pressed;
    float dry_band=sin(p.x*.238+p.y*.177)+.61*cos(.594*p.y-.193*p.x);
    float flex=sin(.81*TIME-p.x*.301-p.y*.133)+.26*sin(2.41*TIME+p.x*.73+p.y*.99);
    float len=VERTEX.y*scale;
    vec2 bend=vec2(.213,.077)*len*flex*UV.y*sway;
    bend+=storm_wind*(.071+.016*flex)*len*UV.y;
    bend+=vec2(.376,-.182)*lay*barley*len*UV.y;
    vec2 local=VERTEX.xz-UV2;
    VERTEX.xz=UV2+local*min(scale*1.67,1.46)+bend;
    VERTEX.y=g.r+len-.023;
    float age=clamp(straw+area*.164+COLOR.b*.3-.18,0.,1.);
    vec3 green=mix(vec3(.122,.208,.073),vec3(.346,.367,.135),COLOR.r);
    vec3 dry=mix(vec3(.263,.227,.103),vec3(.546,.489,.268),COLOR.g);
    hue=mix(green,dry,age);
    float autumn_patch=smoothstep(.08,1.426,dry_band+.364*area+COLOR.g-.525);
    float wilt=(.32+.529*straw)*autumn_patch*(1.-.806*barley);
    hue=mix(hue,vec3(.436,.294,.133)*(.608+.62*COLOR.g),wilt);
    hue=mix(hue,vec3(.168,.213,.092)*(.75+.482*COLOR.r),
        (1.-smoothstep(-1.376,-.178,dry_band))*COLOR.b*.529);
    hue*=1.-.22*pressed;
    hue=mix(hue,vec3(.492,.418,.235)*(.742+.37*COLOR.g),barley*.767);
    hue=mix(hue,vec3(.509,.405,.245)*(.613+.391*COLOR.g+.118*COLOR.b),ear);
    light=(.44+.68*UV.y)*(1.-g.a*.18);
}

void fragment() {
    ALBEDO=hue*light*(1.-soaked*.16);
    if(UV.x>1.5 && UV.y>.965) {
        float r=UV.y*1813.+UV.x*5.3;
        float kernel=.75+.25*sin(r)*clamp(1.-fwidth(r)*.33,0.,1.);
        ALBEDO*=kernel;
    }
    ROUGHNESS=.958;
    BACKLIGHT=hue*.192;
    NORMAL=FRONT_FACING ? NORMAL : -NORMAL;
}
