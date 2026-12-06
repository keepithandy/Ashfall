shader_type sky;
// Stable lighting-only gradient. Animated visual clouds live in a spatial
// material, so their TIME dependency never invalidates this radiance cubemap.
uniform bool night_mode = false;
void sky() {
    vec3 d = normalize(EYEDIR);
    float h = max(d.y,0.0);
    vec3 horizon = night_mode ? vec3(0.12,0.16,0.23) : vec3(0.68,0.74,0.77);
    vec3 top = night_mode ? vec3(0.025,0.045,0.085) : vec3(0.39,0.53,0.65);
    vec3 base = mix(horizon,top,pow(h,0.45));
    COLOR = mix(night_mode ? vec3(0.035,0.05,0.07) : vec3(0.37,0.44,0.35),base,smoothstep(-0.14,0.04,d.y));
}
