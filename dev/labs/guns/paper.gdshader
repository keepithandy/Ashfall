shader_type spatial;
render_mode cull_back;

void fragment() {
    // One unit across the card equals a metre, as on the shot plot.
    vec2 p = (UV - 0.5) * vec2(1., 1.18);
    float d = length(p);
    float w = max(0.0025, fwidth(d) * .68);
    vec3 paper = vec3(.87, .835, .73);
    vec3 ink = vec3(.065, .078, .073);
    vec3 col = mix(ink, paper, smoothstep(.27-w, .27+w, d));
    float ring = abs(mod(d + .045, .09) - .045);
    if (d < .46 && d > .085) {
        col = mix(col, d < .265 ? paper : ink, 1. - smoothstep(.003, .003+w, ring));
    }
    if (d > .29 && min(abs(p.x), abs(p.y)) < .004 && d < .46) col = ink;
    if (d < .09) col = vec3(.86, .21, .06);
    if (d < .018) col = paper;
    vec2 border = abs(p) - vec2(.46, .55);
    if (abs(max(border.x, border.y)) < .004) col = ink;
    ALBEDO = OUTPUT_IS_SRGB ? col : pow(col, vec3(2.2));
    ROUGHNESS = .97;
}
