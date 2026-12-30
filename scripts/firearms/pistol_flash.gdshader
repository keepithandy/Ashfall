shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, fog_disabled;

uniform sampler2D field : repeat_enable, filter_linear;
uniform vec2 offset;
uniform float age;
varying vec3 entry;
varying vec3 eye;

void vertex() {
    // Box faces are at +/-1 in the integration coordinates.
    entry = VERTEX * 2.0;
    eye = (inverse(MODELVIEW_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xyz * 2.0;
}

float turbulence(vec2 p) {
    return textureLod(field, p + offset, 0.0).r - 0.5;
}

void fragment() {
    vec3 ray = normalize(entry - eye);
    vec3 exit_dist = (vec3(1.0) - sign(ray) * entry) / max(abs(ray), vec3(0.00001));
    float span = min(exit_dist.x, min(exit_dist.y, exit_dist.z));
    float ignition = exp(-age * 124.0) * (1.0 - smoothstep(0.012, 0.024, age));
    float gas = smoothstep(0.0, 0.021, age) * (1.0 - smoothstep(0.028, 0.165, age));
    int steps = ignition > 0.0 ? 16 : 7;
    float stride = span / float(steps);
    float heat = 0.0;
    float haze = 0.0;
    float smoke = 0.0;
    for (int i = 0; i < steps; i++) {
        vec3 p = entry + ray * (float(i) + 0.5) * stride;
        float z = 1.0 - p.z;
        vec2 q = p.xy;
        vec2 flow = q * vec2(0.26, 0.33) + vec2(z * 0.084, -z * 0.11 + age * 0.82);
        float curl = turbulence(flow);
        float detail = turbulence(flow.yx * 2.85 + vec2(0.47, age * 0.66));
        float cloud = curl + 0.43 * detail;
        float r2 = dot(q, q);
        if (ignition > 0.0) {
            // Diverging strands of light, glossy near the bore and torn at the edges.
            vec2 cone = q / (0.28 + z);
            float strand = turbulence(cone * 0.52 + vec2(0.03 * z, age * 2.8));
            vec2 axis = q - vec2(0.065 * z, -0.04 * z) - 0.15 * z * vec2(curl, detail);
            float radius = 0.058 + 0.34 * z;
            float radial = length(axis) / radius;
            float plume = smoothstep(0.0, 0.17, z) * (1.0 - smoothstep(0.48, 1.74, z));
            float tongues = max(0.0, 0.92 - radial + 1.63 * strand + 1.6 * cloud);
            float core = exp(-r2 / (0.004 + z * 0.018) - z * 2.7);
            heat += (core * 6.4 + tongues * tongues * plume * 2.9) * stride;
            haze += exp(-r2 * 5.3 - 2.3 * (z - 0.74) * (z - 0.74)) * stride;
        }
        // A translucent wisp outlasts the light. Leave the sight picture legible.
        float envelope = exp(-r2 * 3.3 - 2.7 * (z - 0.72) * (z - 0.72));
        smoke += envelope * smoothstep(-0.105, 0.36, cloud) * stride;
    }

    float energy = ignition * (heat + 0.11 * haze);
    float a = 1.0 - exp(-2.15 * energy);
    float s = min(0.18, gas * 0.27 * smoke) * (1.0 - a);
    vec3 flame = mix(vec3(1.0, 0.44, 0.13), vec3(1.0, 0.85, 0.54), smoothstep(0.02, 0.52, energy));
    flame = mix(flame, vec3(1.0, 0.994, 0.934), smoothstep(0.45, 1.52, energy));
    vec3 mist = mix(vec3(0.68, 0.70, 0.72), vec3(0.98, 0.76, 0.50), ignition);
    float alpha = a + s;
    vec3 color = (a * flame + s * mist) / max(0.0001, alpha);
    ALBEDO = OUTPUT_IS_SRGB ? color : pow(color, vec3(2.2));
    ALPHA = alpha;
}
