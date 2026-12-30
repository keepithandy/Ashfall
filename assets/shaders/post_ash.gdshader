shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
// A repeated 14 m volume. Each flake is fixed in world space between wrap points.
uniform float seconds;
uniform float intensity;
uniform float daylight;
varying float opacity;
varying float gray;
float seed(float id) { return fract(sin(id*43.895)*3731.71); }
void vertex() {
    float id = float(INSTANCE_ID+1);
    float rate = seed(id+5.);
    float t = seconds * (.46+.6*rate);
    vec3 p = 14.*vec3(seed(id),seed(id+122.),seed(id+453.));
    p += vec3(t*.6+sin(t+id)*.28,-t*.52,cos(t*.72+id)*.45);
    vec3 rel = mod(p-CAMERA_POSITION_WORLD+7.,14.)-7.;
    vec3 center = (VIEW_MATRIX*vec4(rel+CAMERA_POSITION_WORLD,1.)).xyz;
    float size = mix(.003,.018,seed(id+56.));
    vec2 v = VERTEX.xy * size * vec2(.5+.4*sin(id+t*2.),1.);
    float a = id + t*1.37;
    v = mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*v;
    POSITION = PROJECTION_MATRIX*vec4(center+vec3(v,0.),1.);
    float d = length(rel);
    opacity = smoothstep(.28,1.25,d)*(1.-smoothstep(4.,7.,d))*intensity;
    gray = (.21+.73*seed(id+411.))*(.19+.81*daylight);
}
void fragment() {
    ALBEDO = gray * vec3(1.,.97,.9);
    ALPHA = (1.-smoothstep(.12,.49,length(UV-.5)))*opacity;
}
