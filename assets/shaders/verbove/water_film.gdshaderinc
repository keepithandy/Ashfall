// Shared, world-locked depressions for the ground material and reflection pass.
// These masks are independent of the camera and of animated rainfall.
uniform float film = 0.;
uniform float shower = 0.;
uniform float rain_clock = 0.;
// XZ contact, creation time and impulse of the last step from each boot.
uniform vec4 left_wake = vec4(0.);
uniform vec4 right_wake = vec4(0.);
bool live_wave(vec4 step_data) {
    float age=rain_clock-step_data.z;
    return step_data.w>.0 && age>=.0 && age<.72;
}
bool moving_water() {
    return shower>.001 || live_wave(left_wake) || live_wave(right_wake);
}
vec2 boot_wave(vec2 p,vec4 step_data) {
    if (!live_wave(step_data)) return vec2(0.);
    vec2 offset=p-step_data.xy;
    if (dot(offset,offset)>.31) return vec2(0.);
    float t=rain_clock-step_data.z;
    float d=length(offset);
    float front=.056+t*(.61-.103*t);
    float side=d-front;
    float packet=1.-smoothstep(.033,.098+.056*t,abs(side));
    float envelope=smoothstep(.0,.032,t)*(1.-smoothstep(.06,.72,t));
    float slope=sin(side*69.)*packet*envelope;
    return offset/max(d,.008)*slope*step_data.w*1.35;
}
float rain_hash(vec2 p) {
    vec3 v=fract(p.xyx*vec3(.1031,.103,.0973));
    v+=dot(v,v.yzx+33.33);
    return fract((v.x+v.y)*v.z);
}
float film_noise(vec2 p) {
    vec2 i=floor(p),u=fract(p);
    u=u*u*(3.-2.*u);
    return mix(mix(rain_hash(i),rain_hash(i+vec2(1.,0.)),u.x),
               mix(rain_hash(i+vec2(0.,1.)),rain_hash(i+1.),u.x),u.y);
}
float standing_water(vec2 p,vec3 route) {
    float road=smoothstep(.38,.52,route.x);
    float rut=(1.-smoothstep(.018,.124,abs(max(route.x,route.y)-.79)))*.165;
    float road_coverage=max(road,max(route.y,route.z)*.79);
    float basin=film_noise(p*.51)*.48+film_noise(p*1.42)*.26+film_noise(p*4.14)*.13;
    basin+=film_noise(p*.135)*.13+rut;
    basin+=(film_noise(p*9.41)-.5)*.081+(film_noise(p*19.97)-.5)*.042;
    float margin=.823-film*.266+.055*(1.-road);
    return smoothstep(margin-.047,margin+.047,basin)*road_coverage*film;
}
// Randomised centres stay inside the tile over the lifetime of a ring.
// A second rotated lattice hides the square sampling pattern.
vec2 drop_wave(vec2 q,float t) {
    vec2 cell=floor(q);
    float id=rain_hash(cell+10.);
    float phase=t*(1.18+id*.63)+id*53.;
    float generation=floor(phase);
    float age=fract(phase);
    vec2 offset=vec2(rain_hash(cell+generation),rain_hash(cell-generation-37.))-.5;
    vec2 v=fract(q)-.5-offset*.43;
    float dist=length(v);
    float wave_radius=.018+.254*age;
    float x=dist-wave_radius;
    float envelope=(1.-age)*smoothstep(0.,.055,age)*(1.-smoothstep(.022,.087,abs(x)));
    envelope*=1.-smoothstep(.22,.28,dist);
    return v/max(dist,.001)*sin(x*95.)*envelope;
}
vec2 rain_gradient(vec2 p,float metres) {
    mat2 spin=mat2(vec2(.8,.6),vec2(-.6,.8));
    vec2 slope=vec2(0.);
    if (shower>.001)
        slope=shower*(drop_wave(p*2.72,rain_clock)+drop_wave(spin*p*3.78,rain_clock*1.27)*spin);
    return (1.-smoothstep(4.,13.,metres))*(slope+boot_wave(p,left_wake)+boot_wave(p,right_wake));
}
