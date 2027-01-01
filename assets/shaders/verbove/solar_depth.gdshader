shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled;

uniform float inverse_span;
uniform bool terrain;
uniform bool foliage;

void fragment() {
    // Use the same silhouette as the near leaves. No bark, weather or lighting pass.
    if (foliage && UV2.x > .5) {
        float tooth=sin(57.*UV.y+2.*cos(7.*UV.y))*.022;
        float width=sin(3.14159*clamp(UV.y,.0,1.))*(.398-.069*UV.y+tooth);
        if (abs(UV.x-.5)>width) discard;
    }
    // Distance towards the sun, packed for Compatibility's eight-bit render targets.
    float depth=clamp(1.+VERTEX.z*inverse_span,.0,1.)*255.;
    ALBEDO=vec3(floor(depth)/255.,fract(depth),terrain ? .0 : 1.);
}
