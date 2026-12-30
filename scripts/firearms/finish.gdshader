shader_type spatial;

uniform vec3 tint : source_color;
uniform sampler2D timber : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool wood;
uniform bool paint;
uniform bool checkered;
uniform bool wrap;
uniform bool luminous;
varying vec3 mm;
varying vec3 normal_local;

void vertex() {
    mm = VERTEX * 1000.0;
    normal_local = NORMAL;
}

float grain(vec3 p) {
    vec3 q = fract(p * vec3(.1031, .1030, .0973));
    q += dot(q, q.yxz + 33.33);
    return fract((q.x + q.y) * q.z);
}

void fragment() {
    float fleck = grain(floor(mm * 1.9)) - .5;
    float wear = grain(floor(mm * .53));
    float fade = 1. - smoothstep(.5, 2.2, length(fwidth(mm)));
    vec3 n = abs(normalize(normal_local));
    float edge = 1.0 - smoothstep(.72, .90, max(n.x, max(n.y, n.z)));
    float wave = sin(mm.z * .037 + sin(mm.y * .24));
    vec3 tone = tint;
    if (wood) {
        float vein = mm.y + mm.x * .59 + 2.5 * wave + sin(mm.y * .41 + mm.z * .015);
        vec2 uv = vec2(mm.z * .0012, vein * .003);
        vec3 pores = texture(timber, uv).rgb;
        tone *= vec3(.39, .44, .49) + .38 * pores + .052 * sin(vein * .86) + .028 * sin(vein * 4.) * fade;
        tone += vec3(.039, .029, .017) * edge;
    } else if (!paint && !luminous) {
        tone += vec3(.135, .125, .105) * (edge * (.42 + wear * .53) + step(.99, wear) * fade * .35);
        tone *= .97 + .035 * wave;
    }
    if (checkered) {
        vec2 diamond = vec2(mm.y + mm.z * 1.4, mm.y - mm.z * 1.4);
        tone *= .58 + .27 * (cos(diamond.x * 2.25) + cos(diamond.y * 2.25)) * fade;
    }
    if (wrap) tone *= .81 + .19 * sin(mm.z * 7.) * fade;
    ALBEDO = max(tone * (1. + fleck * fade * .27), vec3(0.));
    ROUGHNESS = (wood ? .44 : .37) + .13 * fleck * fade + .13 * wear;
    METALLIC = (paint || wood || luminous) ? .03 : .52;
    if (luminous) EMISSION = tint * .54;
}
