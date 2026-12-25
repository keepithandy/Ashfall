shader_type spatial;
render_mode cull_disabled;

uniform bool cuff = false;
uniform float elbow_support : hint_range(0.0, 1.0) = 0.0;
varying vec2 cloth;

void vertex() {
    cloth = UV;
    if (!cuff) {
        // Compress the cloth toward the gathered wrist and the bent elbow.
        float angle = UV.x * 6.283185;
        float crease = sin(90.0 * UV.y + 2.7*sin(3.0*angle+UV.y*6.0));
        float fold = .0034*crease + .0019*sin(56.0*UV.y + 3.2*cos(2.0*angle));
        float elbow = smoothstep(.25,.45,UV.y)*(1.0-smoothstep(.56,.73,UV.y));
        // The eating preview restores volume where linear skinning flattens the bent jacket.
        float joint = smoothstep(.34,.49,UV.y)*(1.0-smoothstep(.51,.67,UV.y));
        VERTEX += normalize(NORMAL) * (.012 * elbow_support * joint);
        fold *= 1.0 - .55 * elbow_support * joint;
        VERTEX += NORMAL * fold * (.4+elbow+smoothstep(.74,.91,UV.y)) * (1.0-smoothstep(.85,.93,UV.y));
    }
}

void fragment() {
    float angle = cloth.x * 6.283185;
    float along = cloth.y;
    float weave = sin(angle*100.0)*sin(along*1550.0);
    float fade = 1.0-smoothstep(.001,.004,fwidth(along));
    vec3 color = vec3(.079,.091,.067);
    if (cuff) {
        float rib = sin(angle*64.0);
        color = vec3(.033,.039,.030) * (1.0 + .21*rib);
        if (along < .39) {
            color = vec3(.083,.053,.031);
        }
        if (along > .45 && along < .85) {
            color = vec3(.048,.043,.033);
            float stitch = min(abs(along-.49),abs(along-.81));
            if (stitch < .007 && fract(cloth.x*63.0)<.65) {
                color = vec3(.25,.17,.092);
            }
        }
        color *= .72+.28*smoothstep(.0,.12,abs(along-.4));
    } else {
        float edge = abs(fract(cloth.x*2.0+.1)-.5);
        color *= .76+.24*smoothstep(.003,.022,edge);
        color *= .84 + .10*sin(along*90.0 + 2.7*sin(3.0*angle + along*6.0));
        color *= 1.0 - .42*smoothstep(.84,.94,along);
    }
    color *= 1.0 + .14*weave*fade;
    ALBEDO = OUTPUT_IS_SRGB ? pow(color,vec3(1.0/2.2)) : color;
    ROUGHNESS = .9;
    SPECULAR = .16;
}
