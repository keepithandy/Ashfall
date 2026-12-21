shader_type spatial;

// The glove's vertex colours encode linear pigment and contact occlusion.
// Sample the grain in local space so it stays fixed while the player moves.
varying vec3 point_mm;
varying vec3 pigment;

void vertex() {
    point_mm = VERTEX * 1000.0;
    pigment = COLOR.rgb;
}

float grain(vec3 p) {
    vec3 q = fract(p * vec3(.1031, .1030, .0973));
    q += dot(q, q.yxz + 33.33);
    return fract((q.x + q.y) * q.z);
}

void fragment() {
    float footprint = max(length(dFdx(point_mm)), length(dFdy(point_mm)));
    float fine = 1.0 - smoothstep(.25, 1.05, footprint);
    float noise = grain(floor(point_mm * 2.1)) - .5;
    float creases = sin(point_mm.y * 1.6 + 1.4 * sin(point_mm.z * .66) + point_mm.x * .3);
    vec3 linear_color = pigment * (0.94 + fine * (noise * .31 + creases * .045));
    ALBEDO = OUTPUT_IS_SRGB ? pow(linear_color, vec3(1.0 / 2.2)) : linear_color;
    ROUGHNESS = .78 + fine * noise * .18;
    SPECULAR = .25;
}
