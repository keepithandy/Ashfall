shader_type spatial;
render_mode cull_back, specular_disabled;

uniform bool show_grid = true;
uniform bool circuit = false;
uniform float belt = 0.0;
uniform vec3 left_boot;
uniform vec3 right_boot;
uniform vec3 backdrop : source_color = vec3(0.0863, 0.1059, 0.1176);
uniform vec3 charcoal : source_color = vec3(0.29, 0.32, 0.33);
uniform vec3 brass : source_color = vec3(0.91, 0.71, 0.42);
varying vec2 world;
varying vec2 local_point;

void vertex() {
    world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
    local_point = world - MODEL_MATRIX[3].xz;
}

float contact(vec3 boot) {
    vec2 d = (world - boot.xz) * vec2(6.5, 5.0);
    return exp(-dot(d,d)) * (1.0 - smoothstep(0.065, 0.27, boot.y));
}

float grid_line(vec2 point) {
    vec2 pixel = max(fwidth(point),vec2(0.0001));
    vec2 dist = abs(fract(point + 0.5) - 0.5) / pixel;
    return 1.0 - smoothstep(0.0, 1.0, min(dist.x,dist.y));
}

void fragment() {
    float radius = length(local_point);
    float fade = smoothstep(1.0, 5.8, radius);
    vec2 grid = world - vec2(0.0, belt);
    vec3 tone = charcoal;
    if (show_grid) {
        float fine = grid_line(grid * 5.0) * (1.0 - smoothstep(1.2, 3.2, radius));
        tone *= 1.0 + 0.20 * fine + 0.26 * grid_line(grid);
        if (circuit) {
            // x = a sin(t), z = -a sin(t) cos(t), a = 3.6 metres.
            vec2 p = world / 3.6;
            float path = p.y*p.y - p.x*p.x*(1.0 - p.x*p.x);
            float width = max(fwidth(path),0.00001);
            tone = mix(tone, brass, 0.55 * (1.0 - smoothstep(0.2, 1.4, abs(path)/width)));
        }
    }
    tone *= 1.0 - 0.48 * max(contact(left_boot),contact(right_boot));
    ALBEDO = tone * (1.0 - fade);
    EMISSION = backdrop * fade;
    ROUGHNESS = 1.0;
    SPECULAR = 0.0;
}
