shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, fog_disabled, shadows_disabled;
// Attach to the surviving glass geometry, including individual broken panes.
// Raindrops are in metres on the pane, independent of the viewer's motion.
uniform sampler2D behind : hint_screen_texture, filter_linear, repeat_disable;
uniform float beads;
uniform float slide;
uniform float daylight;
uniform vec2 wind;
varying vec2 pane;
varying float exposure;
float random_value(vec2 i) {
    vec3 r=fract(i.xyx*vec3(.1347,.1371,.1258));
    r+=dot(r.yzx,r+19.71);
    return fract((r.x+r.y)*r.z);
}
void vertex(){
    vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    vec3 n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
    pane=vec2(dot(p.xz,vec2(-n.z,n.x)),-p.y);
    exposure=(1.-smoothstep(.06,.55,abs(n.y)))*(.52+.48*min(1.,abs(dot(n.xz,wind))*.47));
}
vec3 droplet(vec2 p,float ppm){
    vec2 grid=p*ppm;
    vec2 id=floor(grid);
    float r=random_value(id);
    vec2 center=(vec2(random_value(id+5.),random_value(id-2.))-.5)*.71;
    vec2 d=(fract(grid)-.5-center)/(.034+.109*r);
    float body=(1.-smoothstep(.48,1.,length(d)))*smoothstep(.12,.41,r);
    return vec3(d*body,body);
}
void fragment(){
    vec2 p=pane;
    float scale=1.-smoothstep(1.4,6.8,length(VERTEX));
    float strength=exposure*scale*beads;
    if (strength<.01) discard;
    vec3 lens=droplet(p,19.)+.65*droplet(p+1.31,37.);
    float lane=floor(p.x*13.);
    float id=random_value(vec2(lane,1.));
    float descent=slide*(.24+.38*id);
    float side=(fract(p.x*13.)-.5-.43*(id-.5))*.077;
    side+=sin(p.y*40.+id*6.)*.0011+sin(p.y*14.+id*2.)*.0022;
    float delta=fract(p.y-descent+.018*sin(17.*descent+id*5.)+id+.5)-.5;
    float trace=(1.-smoothstep(.0004,.0017,abs(side)))*smoothstep(-.38,.0,delta)*step(delta,.0);
    vec2 drop=vec2(side*215.,delta*115.);
    float bead=1.-smoothstep(.52,1.,length(drop));
    lens+=vec3(drop*bead,bead);
    vec2 deflect=(lens.xy+vec2(trace*sign(side)*.2,0.))*.013;
    vec3 scene=textureLod(behind,clamp(SCREEN_UV+deflect,vec2(.001),vec2(.999)),0.).rgb;
    float glint=smoothstep(.09,.41,dot(lens.xy,vec2(.52,.86)));
    vec3 colour=scene*(.69+.44*lens.y)+vec3(.68,.79,.88)*daylight*(.62*glint+.21*trace);
    ALBEDO=colour;
    ALPHA=clamp((lens.z*.85+.37*trace)*strength,0.,.84);
}
