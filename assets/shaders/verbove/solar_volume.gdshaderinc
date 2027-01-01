// The light-space map stores packed opening depth, path length and transmission.
// Integrate only between the eye and the first visible surface.
uniform sampler2D solar_map : filter_linear, repeat_disable;
uniform sampler2D prior_map : filter_linear, repeat_disable;
uniform mat3 prior_axes;
uniform float solar_blend = 1.;
uniform mat3 solar_axes;
uniform vec3 solar_origin;
uniform float solar_span = 0.;

// Sample sun or moon light at one point in the participating medium. Both light
// maps use the same origin and are evaluated at this exact world position.
float sun_column(sampler2D atlas, vec3 point) {
    vec4 mask=textureLod(atlas,point.xy,.0);
    float from_gap=(dot(mask.rg,vec2(1.,1./255.))-point.z)*solar_span;
    return mask.a*smoothstep(-.35,1.3,from_gap)*smoothstep(-.10,.35,mask.b*48.-from_gap);
}
float fog_sunlight(vec3 point, float t) {
    vec3 relative=point-solar_origin;
    float visibility=sun_column(solar_map,.5+solar_axes*relative);
    if (solar_blend<1.) {
        float before=sun_column(prior_map,.5+prior_axes*relative);
        visibility=mix(before,visibility,solar_blend);
    }
    float fade=smoothstep(.25,1.35,t)*(1.-smoothstep(40.,60.,t));
    return visibility*fade*exp(-cloud_fog_density*t);
}
float solar_phase(vec3 ray) {
    float cosine=dot(ray,fog_light_dir);
    return .91+.12*cosine*cosine+.50*pow(max(.0,cosine),6.);
}
