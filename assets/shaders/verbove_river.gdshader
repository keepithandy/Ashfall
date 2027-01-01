shader_type spatial;
render_mode cull_disabled, diffuse_burley;

// Ribbon follows the surveyed water stage. Vertex channels measure depth,
// distance from the bank and cast shade under decks and overhanging willow.
uniform float ripples : hint_range(0.,2.) = .86;
uniform float reflection : hint_range(0.,1.) = .53;
#include "res://assets/shaders/verbove/water_film.gdshaderinc"
#include "res://assets/shaders/verbove/rain_cover.gdshaderinc"
varying vec3 river_pos;
void vertex(){
    river_pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment() {
    float deep=smoothstep(0.,.66,COLOR.r);
    float close=1.-smoothstep(32.,136.,length(VERTEX));
    float t=TIME;
    vec2 p=UV;
    float a=sin(p.x*1.29+p.y*6.28+t*1.38+sin(p.y*2.05+p.x*.87+t*.31));
    float b=sin(p.x*2.93-p.y*9.84-t*1.74+1.3*sin(p.x*.98-p.y*1.28));
    float c=sin(p.x*11.4+p.y*14.6+t*2.92+.63*b);
    float d=sin(p.x*14.97-p.y*7.25-t*1.68+.57*a);
    vec2 xy=vec2(.029*(a-c)+.012*d,.025*(b-d)+.016*c)*ripples*(.34+.66*close);
    vec2 wave=vec2(0.);
    if (moving_water() && length(VERTEX)<13. && cover_height(river_pos.xz)<river_pos.y+.05) {
        wave=rain_gradient(river_pos.xz,length(VERTEX));
        xy+=wave*.16;
    }
    NORMAL_MAP=vec3(.5+xy,1.);
    float fr=pow(1.-clamp(dot(NORMAL,VIEW)+xy.x+xy.y,.0,1.),3.);
    vec3 soil=mix(vec3(.166,.167,.109),vec3(.052,.097,.092),deep);
    vec3 sky=vec3(.419,.506,.536)+vec3(a+b+c)*.029;
    vec3 wet=mix(soil,sky,fr*reflection+.076)*(.947+.037*a+.037*b);
    float foam=smoothstep(.986,1.98,a+.65*b+.45*c)*(1.-smoothstep(.05,.4,COLOR.r));
    ALBEDO=mix(wet,vec3(.51,.47,.354),.39*foam)*COLOR.b;
    ROUGHNESS=mix(.63,.24,close)+.16*(1.-deep);
    ALBEDO+=vec3(.16,.19,.21)*(wave.y+wave.x*.5);
    SPECULAR=.38;
}
