// Common deterministic sky appearance, used by both native sky and animated foreground-safe overlay.
uniform bool night_mode = true;
// Apparent angular radius in radians; 0.024 keeps a restrained stylized full moon.
uniform float night_moon_radius : hint_range(0.024,0.16) = 0.024;
uniform float star_strength : hint_range(0.0,1.0) = 1.0;
uniform vec3 sun_direction = vec3(-0.366,0.5,-0.785);
#include "res://assets/shaders/cloud_field.gdshaderinc"
uniform float cover_offset = 0.0;
uniform bool village_sky = false;
// NASA LROC equirectangular lunar albedo (near side centered at longitude zero).
uniform sampler2D lunar_albedo : source_color, filter_linear_mipmap, repeat_disable;
// A deterministic spherical star map. Equal-area latitude bands and wrapped
// longitude keep positions fixed in world space, not attached to the camera.
// Jittered cells vary brightness, apparent size and restrained star color.
vec3 night_stars(vec3 d, float clouds, float moon_alignment, float pixel) {
    vec2 dims = vec2(512.0,256.0);
    vec2 spherical = vec2(atan(d.z,d.x)/6.2831853+0.5,d.y*0.5+0.5);
    vec2 cell = floor(spherical*dims);
    vec2 id = vec2(mod(cell.x,dims.x),cell.y);
    float seed = hash2(id+vec2(37.0,81.0));
    vec2 jitter = vec2(hash2(id+vec2(13.0,29.0)),hash2(id+vec2(71.0,19.0)));
    vec2 star_uv = (cell+mix(vec2(0.20),vec2(0.80),jitter))/dims;
    float longitude = (star_uv.x-0.5)*6.2831853;
    float sy = clamp(star_uv.y*2.0-1.0,-1.0,1.0);
    float ring = sqrt(max(0.0,1.0-sy*sy));
    vec3 star_dir = vec3(cos(longitude)*ring,sy,sin(longitude)*ring);
    float angular_distance = length(d-star_dir);
    float magnitude = pow(hash2(id+vec2(95.0,43.0)),3.0);
    float radius = mix(0.00070,0.00145,magnitude);
    float core = 1.0-smoothstep(max(radius-pixel,0.0),radius+pixel,angular_distance);
    float brightness = mix(0.09,0.48,magnitude);
    float cloud_visibility = 1.0-smoothstep(0.35,0.85,clouds)*0.96;
    float moon_visibility = mix(1.0,0.18,smoothstep(0.92,0.995,moon_alignment));
    float horizon_visibility = smoothstep(0.015,0.12,d.y);
    vec3 tint = mix(vec3(0.83,0.91,1.0),vec3(1.0,0.90,0.79),hash2(id+vec2(19.0,61.0)));
    return tint*core*brightness*step(0.84,seed)*cloud_visibility*moon_visibility*horizon_visibility*star_strength;
}
vec3 paint_sky(vec3 d, float cloud_time, float pixel, vec3 sun, vec3 moon, float day, float dusk) {
    float h = max(d.y,0.0);
    // Both palettes use the same cloud field through the entire transition.
    vec2 uv = d.xz / max(d.y+0.18,0.18);
    vec2 drift = cloud_wind(cloud_time);
    float broad = broad_clouds(uv,drift);
    float fine = cloud_noise((uv-drift*1.18)*5.4+vec2(14.0,3.0));
    float clouds = smoothstep(0.25,0.70,broad*0.82+fine*0.18+cover_offset);

    float horizon = smoothstep(-0.14,0.04,d.y);
    vec3 night_color = vec3(0.0);
    if (day < 1.0 && d.y > 0.0) {
        float cloud_mask = village_sky ? clouds : smoothstep(0.30,0.72,broad*0.78+fine*0.22);
        float cloud_detail = mix(0.35,1.0,smoothstep(0.30,0.75,fine));
        night_color = vec3(0.075,0.080,0.092)*cloud_mask*cloud_detail*smoothstep(0.02,0.18,h);
        float alignment = dot(d,moon);
        if (village_sky) {
            // Scattered moonlight above the horizon, in the same sky space
            // as the disc. The storm deck replaces this entire layer.
            float rise=smoothstep(.0,.13,moon.y);
            vec3 air=mix(vec3(.090,.125,.185),vec3(.026,.044,.092),smoothstep(0.,.7,h));
            float halo=pow(max(.0,alignment),24.)*.070+pow(max(.0,alignment),360.)*.115;
            night_color+=rise*(air+vec3(.66,.82,1.)*halo*(1.-clouds));
        }
        if (day < 0.24) {
            night_color += night_stars(d,clouds,alignment,pixel)*(1.0-smoothstep(0.0,0.24,day));
        }
        float radius = night_moon_radius;
        float disc = smoothstep(cos(radius),cos(radius*0.982),alignment);
        float lunar_detail = 1.0;
        if (disc > 0.0) {
            // Project the near-side hemisphere onto the apparent lunar disk.
            vec3 reference_up = abs(moon.y) > 0.99 ? vec3(0.0,0.0,1.0) : vec3(0.0,1.0,0.0);
            vec3 right = normalize(cross(moon,reference_up));
            vec3 up = normalize(cross(right,moon));
            vec2 disk = vec2(dot(d,right),dot(d,up))/sin(radius);
            float front = sqrt(max(0.0,1.0-dot(disk,disk)));
            vec2 lunar_uv = vec2(0.5+atan(disk.x,max(front,0.00001))/6.2831853,0.5-asin(clamp(disk.y,-1.0,1.0))/3.14159265);
            vec3 albedo = texture(lunar_albedo,lunar_uv).rgb;
            float gray = dot(albedo,vec3(0.2126,0.7152,0.0722));
            lunar_detail = mix(0.20,1.0,pow(clamp(gray,0.0,1.0),0.65));
        }
        float moonlight = village_sky ? 1.-smoothstep(.30,.96,clouds) : 1.-clouds*.10;
        float visibility = disc*moonlight*smoothstep(0.0,0.05,moon.y);
        night_color = mix(night_color,vec3(0.90,0.92,0.96)*0.58*lunar_detail,visibility);
    }
    night_color *= horizon;
    if (day <= 0.0) {
        return night_color;
    }

    vec3 base = mix(vec3(0.68,0.74,0.77),vec3(0.39,0.53,0.65),pow(h,0.45));
    vec3 cloud_color = mix(vec3(0.49,0.54,0.57),vec3(0.82,0.84,0.83),smoothstep(0.34,0.76,broad));
    vec3 above = mix(base,cloud_color,clouds*0.72*smoothstep(0.02,0.23,h));
    float alignment = max(dot(d,sun),0.0);
    float disc = smoothstep(cos(0.009),cos(0.0065),alignment);
    float transmission = 1.0-clouds*0.48;
    vec3 sunlight = mix(vec3(1.0,0.93,0.76),vec3(1.0,0.63,0.29),dusk);
    if (village_sky) {
        // Keep haze close to the ground and preserve blue between cloud banks.
        float altitude = 1.-exp(-3.75*h);
        vec3 air = mix(vec3(.76,.85,.94),vec3(.085,.405,.79),altitude);
        float mass = smoothstep(.12,.80,clouds);
        float lit_edge = (1.-mass)*smoothstep(.1,.8,alignment);
        vec3 cloud = mix(vec3(.59,.68,.79),vec3(1.08,1.08,1.04),
                         clamp(.16+.68*fine+.48*lit_edge+.34*broad,0.,1.));
        above = mix(air,cloud,mass*smoothstep(.015,.16,h));
        transmission = 1.-smoothstep(.30,.96,clouds);
    }
    above += sunlight * pow(alignment,160.0) * 0.10 * transmission;
    vec3 day_color = mix(vec3(0.37,0.44,0.35),above,horizon);
    // Preserve the original daylight haze without fogging the fullscreen quad.
    day_color = mix(day_color,vec3(0.66,0.71,0.70),village_sky ? .14*exp(-8.*h) : .16);
    vec3 sky = mix(night_color,day_color,day);

    // Cool upper sky, amber horizon and a warmer glow toward the rising
    // or setting sun. Thicker clouds soften the glow and the solar disc.
    float low_sky = 1.0-smoothstep(0.0,0.55,h);
    float glow = pow(alignment,6.0)*mix(0.85,transmission,smoothstep(0.0,0.10,h));
    sky += dusk*horizon*(vec3(0.025,0.045,0.13)
        +low_sky*(vec3(0.31,0.12,0.025)+vec3(0.48,0.22,0.045)*glow));
    return mix(sky,sunlight*1.65,disc*transmission*smoothstep(-0.01,0.015,sun.y));
}

// Static native preview and lighting fallback never read the scene clock.
vec3 crossroads_sky_color(vec3 d, float cloud_time, float pixel) {
    vec3 axis = normalize(sun_direction);
    return paint_sky(d,cloud_time,pixel,axis,axis,night_mode ? 0.0 : 1.0,0.0);
}
