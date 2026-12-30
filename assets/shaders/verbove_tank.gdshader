shader_type spatial;
render_mode cull_disabled, diffuse_burley;
varying vec3 local_pos;
varying vec3 local_normal;

void vertex() {
    local_pos=VERTEX;
    local_normal=NORMAL;
}

float hash_weld(vec2 point) {
    vec3 t=fract(vec3(point.xyx)*vec3(.1381,.1181,.1549));
    t+=dot(t,t.yzx+19.27);
    return fract((t.x+t.z)*t.y);
}
float plate(vec2 point) {
    vec2 i=floor(point);
    vec2 f=fract(point);
    f=f*f*(3.-2.*f);
    return mix(mix(hash_weld(i),hash_weld(i+vec2(1,0)),f.x),
               mix(hash_weld(i+vec2(0,1)),hash_weld(i+vec2(1)),f.x),f.y);
}

void fragment() {
    // Periodic projection around the stem. Rain washes oxide off the lip
    // and into vertical streaks without adding rings to the silhouette.
    vec3 p=local_pos;
    float y=p.y;
    vec2 uv=vec2(p.x+.61*p.z,y);
    vec2 side=vec2(p.z-.79*p.x,y);
    float a=plate(uv*vec2(1.84,.86)+1.23);
    float b=plate(side*vec2(4.97,1.35)+a*.38);
    float c=plate(uv*18.64)+plate(side*38.1)*.42;
    float grain=plate(uv*89.4)*.62+plate(side*118.6)*.38;
    float streak=plate(uv*vec2(38.,.612)+b*.37)*plate(side*vec2(21.86,.831));
    float shoulder=1.-smoothstep(.0,.4,abs(y-11.86));
    float rim=smoothstep(14.8,16.21,y);
    float muck=1.-smoothstep(.12,1.72,y);
    float stain=.19*muck+.108*shoulder+.139*rim+.281*streak;
    float rust=smoothstep(.526,.728,.251*a+.27*b+.142*c+.077*grain+stain);
    vec3 paint=mix(vec3(.236,.289,.268),vec3(.454,.461,.412),.34+.34*a+.118*b);
    vec3 oxide=mix(vec3(.168,.098,.075),vec3(.361,.213,.127),.46*b+.48*grain);
    vec3 enamel=mix(paint,oxide,rust);
    enamel*=.819+.131*grain+.118*b-.191*muck-.244*streak;
    // The tapered tank bottom is shaded by the overhang.
    ALBEDO=enamel*mix(.695,1.,smoothstep(-.9,-.07,local_normal.y));
    METALLIC=.13-.082*rust;
    ROUGHNESS=.665+.234*rust+.05*b;
    SPECULAR=.36;
}
