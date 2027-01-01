// Low ragged stratus below a second, slower storm deck.
uniform float storm_cover = 0.;
uniform vec2 storm_phase;
uniform vec3 storm_horizon;
uniform float storm_flash = 0.;
uniform vec3 strike_direction;
uniform float strike_seed;
uniform float strike_channel;
float channel_offset(float h,float seed) {
    vec2 p=vec2(h*6.,seed);
    return (noise2(p)-.5)*.126+(noise2(p*3.7)-.5)*.055
        +(noise2(p*12.1)-.5)*.023+(noise2(p*37.)-.5)*.011+(noise2(p*109.)-.5)*.004;
}
float filament(float x,float pixel) {
    float d=abs(x);
    return (1.-smoothstep(.00023,.00078+pixel,d))*1.9 + .74*exp(-d*268.) + .15*exp(-d*58.);
}
vec3 rain_sky(vec3 ray,vec3 original,float pixel) {
    float h=max(.0,ray.y);
    vec2 q=ray.xz/(h+.19);
    q+=vec2(.32,-.13)*h;
    vec2 drift=storm_phase;
    float distant=cloud_noise(q*.96-drift*.46+2.45);
    vec2 curl=vec2(distant,cloud_noise(q*1.29-drift*.73));
    vec2 base=q*1.86+curl*.96-drift;
    float lobe=cloud_noise(base);
    float tatters=cloud_noise(base*3.5-drift*.27+lobe);
    float shape=smoothstep(.26,.77,.55*lobe+.27*distant+.18*tatters);
    // A closed deck has no directional scattering, bright gaps or horizon shafts.
    // The last part of the transition thickens an already opaque rain ceiling.
    float thunder=smoothstep(.69,1.,storm_cover);
    vec3 overcast=mix(vec3(.47,.545,.635),vec3(.215,.258,.327),thunder);
    float density=.36+.54*shape+.16*tatters+.09*distant;
    vec3 deck=mix(vec3(.058,.074,.098),overcast,daylight)*density;
    vec3 sky=mix(storm_horizon,deck,smoothstep(.0,.21,h));
    vec3 color=mix(original,sky,smoothstep(0.,.68,storm_cover));
    if (storm_flash>.001) {
        float around=max(dot(ray,strike_direction),0.);
        float glow=(.105+pow(around,7.)*.38+pow(around,67.)*.64)*(.54+shape);
        float bolt=0.;
        if (strike_channel>.0 && around>.78 && h<.59) {
            vec3 side=normalize(cross(strike_direction,vec3(.0,1.,.0)));
            float lateral=dot(ray,side);
            float x=lateral-channel_offset(h,strike_seed);
            bolt=filament(x,pixel);
            // Branches share the trunk at their exact starting elevations.
            for(int i=0;i<4;i++){
                float f=float(i);
                float join_h=.12+.081*f;
                float l=join_h-h;
                if(l>.0 && l<.15){
                    float seed=strike_seed+4.73+f;
                    float split=channel_offset(join_h,strike_seed)+
                        .45*(channel_offset(h,seed)-channel_offset(join_h,seed));
                    split+=l*(mod(f,2.)-.5)*1.41;
                    bolt+=filament(lateral-split,pixel)*.48*(1.-smoothstep(.0,.15,l));
                }
            }
            bolt*=smoothstep(.0,.055,h)*(1.-smoothstep(.21,.53,h))*strike_channel;
        }
        color+=vec3(.71,.83,1.)*(glow+bolt)*storm_flash;
    }
    return color;
}
