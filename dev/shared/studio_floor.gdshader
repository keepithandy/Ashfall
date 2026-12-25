shader_type spatial;
render_mode cull_back, specular_disabled;

uniform bool show_grid = true;
uniform bool turntable = true;
uniform float cell_width = 0.1;
uniform vec3 backdrop : source_color = vec3(0.0863, 0.1059, 0.1176);
uniform vec3 charcoal : source_color = vec3(0.285, 0.308, 0.315);
uniform vec3 brass : source_color = vec3(0.90, 0.72, 0.46);

varying vec2 point;

void vertex() {
    point = VERTEX.xz;
}

void fragment() {
    // Local units are fractions of the subject's span, including for tiny props.
    float radius = length(point);
    float fade = turntable ? smoothstep(0.3, 2.5, radius) : 0.0;
    vec3 floor_tone = charcoal * (1.0 - 0.30 * smoothstep(0.0, 1.0, radius));
    if (show_grid) {
        vec2 grid = point / cell_width;
        vec2 pixels = max(fwidth(grid), vec2(0.0001));
        vec2 edge = abs(fract(grid + 0.5) - 0.5) / pixels;
        float line = 1.0 - smoothstep(0.0, 0.9, min(edge.x, edge.y));
        if (turntable) line *= 1.0 - smoothstep(0.5, 1.2, radius);
        floor_tone += line * charcoal * 0.31;
    }
    if (show_grid && turntable) {
        // Fine turntable ring and eight long registration marks.
        float pixel = max(fwidth(radius), 0.0001);
        float ring = 1.0 - smoothstep(0.0, pixel * 1.2, abs(radius - 0.72));
        float angle = atan(point.y, point.x);
        float mark = 1.0 - smoothstep(0.0, pixel * 6.0, abs(sin(angle * 4.0)));
        float ticks = mark * (1.0 - smoothstep(0.018, 0.018 + pixel, abs(radius - 0.72)));
        floor_tone = mix(floor_tone, brass, max(0.19 * ring, 0.65 * ticks));
    }
    ALBEDO = floor_tone * (1.0 - fade);
    EMISSION = backdrop * fade;
    SPECULAR = 0.0;
    ROUGHNESS = 1.0;
}
