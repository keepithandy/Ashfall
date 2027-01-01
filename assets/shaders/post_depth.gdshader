shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled;
// Runs before transparent overlays. The depth and screen copies contain opaque geometry.
uniform sampler2D frame : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D zbuf : hint_depth_texture, filter_nearest, repeat_disable;
uniform int debug_view;
uniform int taps = 16;
uniform float ao;
uniform float radius;
uniform float bias;
uniform float reach;
uniform float contact;
uniform float contact_length;
uniform float bounce;
uniform float ssr;
#include "res://assets/shaders/verbove/water_film.gdshaderinc"
#include "res://assets/shaders/verbove/rain_cover.gdshaderinc"
uniform sampler2D wet_routes : filter_linear, repeat_disable;
uniform sampler2D wet_ground : filter_linear, repeat_disable;
float wet_mask(vec3 pos) {
    vec2 c=(pos.xz+vec2(700.,750.))*.5;
    ivec2 i=clamp(ivec2(floor(c)),ivec2(0),ivec2(699,749));
    vec2 f=fract(c);
    float y1=texelFetch(wet_ground,i,0).r;
    float y2=texelFetch(wet_ground,i+ivec2(1,0),0).r;
    float y3=texelFetch(wet_ground,i+ivec2(0,1),0).r;
    float y4=texelFetch(wet_ground,i+ivec2(1),0).r;
    float y=f.x+f.y<=1. ? y1*(1.-f.x-f.y)+y2*f.x+y3*f.y :
        y4*(f.x+f.y-1.)+y2*(1.-f.y)+y3*(1.-f.x);
    if(abs(pos.y-y)>.059 || cover_height(pos.xz)>pos.y+.25) return .0;
    vec3 route=textureLod(wet_routes,c/vec2(700.,750.),.0).rgb;
    return standing_water(pos.xz,route);
}
uniform float dof;
uniform int af;
uniform float focus;
uniform float band;
uniform float near_blur;
uniform float far_blur;
uniform float motion;
uniform float cap;
uniform mat4 last_from_view;
uniform vec3 key_dir;
uniform float key_energy;
uniform float mist;
uniform float mist_height;
uniform vec2 ground_fog = vec2(0.);
uniform vec2 fog_flow = vec2(0.);
uniform float bank_density;
uniform vec3 bank_center;
uniform vec2 bank_slope;
uniform float lamp_range;
uniform vec3 lamp_light;
uniform vec3 lamp_origin;
uniform vec3 lamp_axis;
uniform float lamp_cos;
uniform float lamp_edge;
uniform float lamp_falloff;
uniform float drift;
uniform float seconds;
uniform vec3 mist_color;
uniform float shafts;
uniform vec3 fog_light_dir;
uniform bool village_fog=false;
varying vec2 solar_uv;
varying float solar_transmission;
uniform float sun_up;
uniform vec3 bank_sun;
uniform vec3 bank_moon = vec3(0.);
#include "res://assets/shaders/cloud_field.gdshaderinc"
uniform vec2 squall_drift;
uniform float open_sky = 0.;
uniform float cloud_strength;
uniform float cloud_cover;
uniform float cloud_fog_density;
#include "res://assets/shaders/verbove/solar_volume.gdshaderinc"
uniform float cloud_seconds;
uniform float scene_exposure = 1.;

float rand(vec2 p) {
    return fract(52.982 * fract(dot(p,vec2(.06711056,.00583715))));
}
vec3 position_at(vec2 uv, mat4 invp) {
    float z = textureLod(zbuf, uv, 0.).r;
    #if CURRENT_RENDERER == RENDERER_COMPATIBILITY
        z = z * 2. - 1.;
    #endif
    vec4 v = invp * vec4(uv * 2. - 1., z, 1.);
    return v.xyz / v.w;
}
vec2 project_uv(vec3 v, mat4 proj) {
    vec4 p = proj * vec4(v, 1.);
    return p.xy / max(.0001, p.w) * .5 + .5;
}
float rim(vec2 uv) {
    return smoothstep(0., .045, min(min(uv.x, uv.y), min(1.-uv.x,1.-uv.y)));
}
// Select the least discontinuous neighbor along each axis to avoid halos at silhouettes.
vec3 normal_at(vec2 uv, vec3 p, vec2 px, mat4 invp) {
    vec3 l = p - position_at(uv - vec2(px.x,0.),invp);
    vec3 r = position_at(uv + vec2(px.x,0.),invp) - p;
    vec3 u = p - position_at(uv - vec2(0.,px.y),invp);
    vec3 d = position_at(uv + vec2(0.,px.y),invp) - p;
    vec3 n = cross(abs(l.z) < abs(r.z) ? l : r, abs(u.z) < abs(d.z) ? u : d);
    return normalize(n * (dot(n,p) > 0. ? -1. : 1.) + vec3(0.,0.,1e-12));
}
float circle(float z, float f) {
    float delta = max(abs(z-f)-band, 0.);
    return smoothstep(0.,1.,delta / max(.05,z) * 1.6) * (z < f ? near_blur : far_blur);
}
vec3 defocus(vec2 uv, vec3 center, float z, float f, float coc, vec2 px, mat4 invp) {
    vec3 sum = center;
    float weight = 1.;
    vec2 ray = vec2(1.,0.);
    for (int i=0; i<24; i++) {
        if (i >= taps) break;
        float t = sqrt((float(i)+.5)/float(taps));
        vec2 q = uv + ray * px * t * dof * coc;
        float sample_z = -position_at(q,invp).z;
        // Keep sharp foreground silhouettes from leaking onto a blurred background.
        float w = sample_z < z - .08 ? smoothstep(.0,t,circle(sample_z,f)) : 1.;
        sum += textureLod(frame,q,0.).rgb * w;
        weight += w;
        ray = mat2(vec2(-.737369,.67549),vec2(-.67549,-.737369)) * ray;
    }
    return sum / weight;
}
vec4 occlusion(vec2 uv, vec3 p, vec3 n, vec2 scale, float seed, mat4 invp) {
    vec3 irradiance = vec3(0.);
    float occ = 0.;
    float angle = seed * 6.283185;
    vec2 ray = vec2(cos(angle),sin(angle));
    for (int i=0; i<24; i++) {
        if (i >= taps) break;
        float r = (float(i) + .5) / float(taps);
        vec2 q = uv + ray * scale * (.065 + .935*r*r);
        vec3 v = position_at(q,invp) - p;
        float len2 = max(dot(v,v),1e-8);
        float horizon = max(dot(n,v)*inversesqrt(len2) - bias, 0.);
        float w = horizon * (1.-smoothstep(.0,radius*radius,len2)) * rim(q);
        occ += w;
        if (bounce > .0 || debug_view == 6) {
            irradiance += textureLod(frame,q,0.).rgb * w;
        }
        ray = mat2(vec2(-.737369,.67549),vec2(-.67549,-.737369)) * ray;
    }
    return vec4(irradiance,occ) * ((1.-smoothstep(.65*reach,reach,-p.z))*3.4/float(taps));
}
float cast_contact(vec3 p, vec3 n, vec3 light, mat4 proj, mat4 invp, float seed) {
    if (dot(light,n) < .02) return 0.;
    float shade = 0.;
    for (int i=0; i<10; i++) {
        float t = (float(i)+seed+.25)/10.25;
        vec3 probe = p + n*.012 + light*contact_length*t;
        vec2 q = project_uv(probe,proj);
        float delta = position_at(q,invp).z - probe.z;
        float hit = smoothstep(.006,.018,delta)*(1.-smoothstep(.04,.11,delta));
        shade = max(shade,hit*rim(q)*(1.-t*t));
    }
    return shade * (1.-smoothstep(12.,36.,-p.z)) * smoothstep(.0,.18,key_energy);
}
vec4 wet_reflection(vec3 p, vec3 n, mat4 proj, mat4 invp) {
    vec3 view = normalize(p);
    vec3 ray = reflect(view,n);
    float facing = clamp(dot(-view,n),0.,1.);
    float prior = -1.;
    vec3 prev = p + n*.035;
    for (int i=1; i<=28; i++) {
        float k = float(i);
        vec3 v = p + n*.035 + ray*(.06*k+.023*k*k);
        vec2 q = project_uv(v,proj);
        if (rim(q) <= 0. || v.z > -.1) break;
        float delta = position_at(q,invp).z-v.z;
        if (delta > 0. && prior <= 0. && delta < .13+.05*k) {
            for(int j=0; j<4; j++) {
                vec3 mid = (prev+v)*.5;
                if(position_at(project_uv(mid,proj),invp).z > mid.z) v=mid;
                else prev=mid;
            }
            q = project_uv(v,proj);
            float weight = rim(q)*(1.-k/29.)*(.26+.74*pow(1.-facing,3.));
            return vec4(textureLod(frame,q,0.).rgb,weight);
        }
        prior = delta;
        prev = v;
    }
    return vec4(0.);
}
float fog_noise(vec2 p) {
    vec2 cell=floor(p);
    vec2 f=smoothstep(vec2(0.),vec2(1.),fract(p));
    return mix(mix(rand(cell),rand(cell+vec2(1.,0.)),f.x),
               mix(rand(cell+vec2(0.,1.)),rand(cell+vec2(1.)),f.x),f.y);
}
// Resolve leaf gaps more finely than the broad mist pattern.
float sun_in_slice(vec3 eye, vec3 ray, float start, float end, float seed) {
    float incident=0.;
    for (int j=0;j<4;j++) {
        float t=mix(start,end,(float(j)+.3+.4*seed)*.25);
        incident+=fog_sunlight(eye+ray*t,t);
    }
    return incident*.25;
}
float lamp_in_slice(vec3 point, float tau, float sum) {
    vec3 from_lamp=point-lamp_origin;
    float r=max(.001,length(from_lamp));
    float cone=dot(from_lamp,lamp_axis)/r;
    if (r>=lamp_range || cone<=lamp_cos) return 0.;
    float profile=pow(clamp((cone-lamp_cos)/(1.-lamp_cos),0.,1.),lamp_edge);
    float radial=pow(1.-r/lamp_range,lamp_falloff)*smoothstep(.12,.65,r);
    // Both the incident light and the return pass through the mist.
    return profile*radial*tau*exp(-2.*sum-tau);
}
// Low mist is a drifting layer, in world metres. Return both the amount
// of mist on this sightline and the part of it reached by the sun.
float mist_profile(vec3 point) {
    float layer=1.-smoothstep(mist_height-1.,mist_height+3.,point.y);
    vec2 v=point.xz*.09+vec2(seconds*.032*drift,0.);
    return layer*(.4+.45*fog_noise(v)+.15*fog_noise(v*3.37));
}
vec2 trace_mist(vec3 eye, vec3 ray, float far_t, bool lit, float seed) {
    float start=0.;
    float end=min(far_t,60.);
    float ceiling=mist_height+3.-eye.y;
    if (ray.y>.0001) end=min(end,ceiling/ray.y);
    else if (ray.y<-.0001) start=max(.0,ceiling/ray.y);
    else if (ceiling<=.0) return vec2(.0);
    vec2 result=vec2(0.);
    if (end>start) {
        float t0=start;
        float transmittance=exp(-.046*start);
        for (int i=0;i<16;i++) {
            float u=float(i+1)/16.;
            float t1=mix(start,end,u*(.44+.56*u));
            float next=exp(-.046*t1);
            float fog=mist_profile(eye+ray*((t0+t1)*.5))*(transmittance-next);
            result.x+=fog;
            if (lit && fog>.00001) {
                result.y+=fog*sun_in_slice(eye,ray,t0,t1,seed);
            }
            t0=t1;
            transmittance=next;
        }
    }
    if (far_t>60.) {
        result.x+=mist_profile(eye+ray*60.)*(exp(-.046*60.)-exp(-.046*far_t));
    }
    return result*mist;
}
// Sample the same two-metre terrain grid as the meadow. A soft surface
// works here, while wet_mask still fetches the exact ground triangles.
float ground_fog_profile(vec3 point) {
    vec2 grid=(point.xz+vec2(700.,750.))*.5;
    float ground=textureLod(wet_ground,(grid+.5)/vec2(textureSize(wet_ground,0)),0.).r;
    float h=point.y-ground;
    float valley=1.-smoothstep(2.,19.,ground);
    float depth=ground_fog.y*(.69+.58*valley);
    if (h>depth*1.48 || cover_height(point.xz)>point.y) return 0.;
    vec2 flow=point.xz-fog_flow;
    float bank=fog_noise(flow*.057+vec2(7.,-.8));
    float curl=fog_noise(flow*.21+h*vec2(.14,-.25)-fog_flow*.051);
    float billow=.72*bank+.28*curl;
    float top=depth*(.46+billow);
    float layer=1.-smoothstep(.12*top,top,h);
    return layer*(.18+1.14*smoothstep(.17,.81,billow))*(.65+.56*valley);
}
// Integrate extinction in metres, concentrating the steps near the eye.
// The three channels carry opacity, sunlit mist and flashlight scatter.
vec3 trace_ground_fog(vec3 eye, vec3 ray, float far_t, bool lit, float seed) {
    float end=min(far_t,96.);
    float sum=0.;
    float sunlight=0.;
    float lamp=0.;
    float t0=0.;
    for (int i=0;i<24;i++) {
        float u=float(i+1)/24.;
        float t1=end*u*(.28+.72*u);
        float t=mix(t0,t1,.42+.16*seed);
        vec3 point=eye+ray*t;
        float sigma=.050*ground_fog.x*ground_fog_profile(point)*(1.-smoothstep(68.,96.,t));
        float tau=sigma*(t1-t0);
        if (tau>.00001) {
            if (lit && t0<60.) {
                // Low sun crosses more mist before reaching this slice.
                float path=min(12.,ground_fog.y/max(.08,fog_light_dir.y));
                float scatter=exp(-sum-.4*path*sigma)*(1.-exp(-tau));
                sunlight+=scatter*sun_in_slice(eye,ray,t0,t1,seed);
            }
            if (lamp_range>0.) lamp+=lamp_in_slice(point,tau,sum);
            sum+=tau;
        }
        t0=t1;
    }
    return vec3(1.-exp(-sum),sunlight,lamp);
}
// Clip the view ray to a soft, terrain-aligned ellipsoid and the first
// opaque surface. Distances stay in metres, including when the eye is inside.
float local_fog(vec3 eye, vec3 ray, float far_t, bool lit, float seed, out float scatter, out float sunlight) {
    scatter = 0.;
    sunlight = 0.;
    vec3 world_ray = ray;
    vec3 origin = eye - bank_center;
    origin.y -= dot(origin.xz,bank_slope) + .65;
    ray.y -= dot(ray.xz,bank_slope);
    vec3 radii = vec3(8.5,3.2,8.5);
    vec3 o = origin / radii;
    vec3 d = ray / radii;
    float a = dot(d,d);
    float b = dot(o,d);
    float disc = b*b - a*(dot(o,o)-1.);
    if (disc <= 0.) return 0.;
    float half_chord = sqrt(disc);
    float start = max(0.,(-b-half_chord)/a);
    float end = min(far_t,(-b+half_chord)/a);
    if (end <= start) return 0.;

    vec2 wind = vec2(.22,.073) * seconds * drift;
    vec3 to_sun=fog_light_dir;
    to_sun.y-=dot(to_sun.xz,bank_slope);
    to_sun/=radii;
    float sun_length=max(1e-5,dot(to_sun,to_sun));
    float step_m = (end-start)/16.;
    float sum = 0.;
    for (int i=0; i<16; i++) {
        float t = start + (float(i)+.5)*step_m;
        vec3 q = origin + ray*t;
        vec3 unit = q / radii;
        vec2 flow = q.xz - wind;
        float cloud = fog_noise(flow*.31 + q.y*vec2(.17,-.33));
        float wisp = fog_noise(flow*.74 + vec2(q.y*1.2,q.y*.57) - wind*.23);
        float billow = .70*cloud + .30*wisp;
        float edge = 1.-smoothstep(.20,.99,dot(unit,unit));
        float height = 1.-smoothstep(.1,2.65,q.y + (.5-billow)*2.4);
        float tau = bank_density*.48*step_m*edge*height*(.19 + 1.42*smoothstep(.18,.83,billow));
        if (lit && tau>.00001 && t<60.) {
            // Use the same drifting density and optical depth as the visible
            // fog. Only this slice can scatter its share of incoming light.
            float along=dot(unit,to_sun);
            float exit_m=(sqrt(max(.0,along*along+sun_length*(1.-dot(unit,unit))))-along)/sun_length;
            // Estimate incoming extinction through the soft edge, then use
            // the measured optical depth back to the eye.
            float scattering=exp(-sum-.38*exit_m*tau/step_m)*(1.-exp(-tau));
            sunlight+=sun_in_slice(eye,world_ray,t-step_m*.5,t+step_m*.5,seed)*scattering;
        }
        if (lamp_range > 0.) {
            // Use the true world ray for lighting, not the slope-adjusted bank ray.
            scatter+=lamp_in_slice(eye+world_ray*t,tau,sum);
        }
        sum += tau;
    }
    return 1.-exp(-sum);
}

void vertex() {
    POSITION = vec4(VERTEX.xy, 1., 1.);
    // The current sky disc supplies the direction, even during lightning.
    solar_transmission = 0.;
    solar_uv = vec2(-1.);
    if (shafts > 0. && fog_light_dir.y > 0. && debug_view == 0) {
        // Match the visible cloud deck even when looking away from the light.
        vec2 pos = fog_light_dir.xz/(fog_light_dir.y+.18);
        vec2 wind = cloud_wind(TIME*cloud_speed);
        float broad = broad_clouds(pos,wind);
        float fine = cloud_noise((pos-wind*1.18)*5.4+vec2(14.,3.));
        float clouds = smoothstep(.25,.70,broad*.82+fine*.18+cloud_cover);
        solar_transmission = 1.-smoothstep(.30,.96,clouds);
        // Only the Crossroads lab still uses the screen-space fallback.
        if (solar_span==0.) {
            vec4 source = PROJECTION_MATRIX * VIEW_MATRIX * vec4(fog_light_dir,0.);
            if (source.w>.001) solar_uv=source.xy/source.w*.5+.5;
            solar_transmission*=rim(solar_uv);
        }
    }
}
void fragment() {
    vec2 uv = SCREEN_UV;
    vec2 px = 1. / VIEWPORT_SIZE;
    vec3 col = textureLod(frame,uv,0.).rgb;
    vec3 p = position_at(uv,INV_PROJECTION_MATRIX);
    float z = max(.001,-p.z);
    float seed = rand(floor(FRAGCOORD.xy));
    float f = af == 1 ? min(100.,-position_at(vec2(.5),INV_PROJECTION_MATRIX).z) : focus;
    float coc = circle(z,f);
    if (dof > .0 && coc*dof > .35 && debug_view == 0) {
        col = defocus(uv,col,z,f,coc,px,INV_PROJECTION_MATRIX);
    }
    vec2 velocity = vec2(0.);
    if (motion > .0 || debug_view == 13) {
        vec3 last = (last_from_view*vec4(p,1.)).xyz;
        velocity = project_uv(last,PROJECTION_MATRIX) - uv;
        velocity *= min(1.,cap / max(.001,length(velocity/px)));
        if (length(velocity/px)*motion > .45) {
            vec3 sum = vec3(0.);
            for(int i=0; i<8; i++) {
                sum += textureLod(frame,uv+velocity*motion*((float(i)+.5)/8.-.5),0.).rgb;
            }
            col = mix(col,sum*.125,1.-coc*min(1.,dof));
        }
    }
    vec3 n = vec3(0.);
    vec4 ambient = vec4(0.);
    float shadow = 0.;
    vec4 reflection = vec4(0.);
    vec3 light = mat3(VIEW_MATRIX)*key_dir;
    if (z < max(reach,40.) || debug_view==2) {
        n = normal_at(uv,p,px,INV_PROJECTION_MATRIX);
        if ((ao>0. || bounce>0. || debug_view==3 || debug_view==6) && z<reach) {
            vec2 size = abs(vec2(PROJECTION_MATRIX[0][0],PROJECTION_MATRIX[1][1])) * (.5*radius/z);
            ambient = occlusion(uv,p,n,min(size,px*86.),seed,INV_PROJECTION_MATRIX);
            col *= 1.-min(.82,ao*ambient.a);
            col += bounce * ambient.rgb * .58;
        }
        if (contact > .0 || debug_view==5) {
            shadow = cast_contact(p,n,light,PROJECTION_MATRIX,INV_PROJECTION_MATRIX,seed);
            col *= 1.-shadow*contact*.74;
        }
        if ((ssr > .0 || film>.001 || debug_view==7) && z < 30.) {
            float mask = smoothstep(.87,.98,(mat3(INV_VIEW_MATRIX)*n).y);
            if (mask>.0) {
                float pool=.0;
                vec3 tilt=n;
                if (film>.001 && debug_view==0) {
                    vec3 pos=(INV_VIEW_MATRIX*vec4(p,1.)).xyz;
                    pool=wet_mask(pos);
                    if(pool>.01 && z<13. && moving_water()) {
                        vec2 ripple=rain_gradient(pos.xz,z);
                        tilt=normalize(n+mat3(VIEW_MATRIX)*vec3(ripple.x,.0,ripple.y)*.055);
                    }
                }
                if (ssr>.0 || pool>.014 || debug_view==7){
                    reflection = wet_reflection(p,tilt,PROJECTION_MATRIX,INV_PROJECTION_MATRIX);
                    if (pool>.014 && debug_view==0) {
                        // When a ray exits the finite march, use the distant
                        // tree line or sky if the sample is behind the pool.
                        vec3 across=reflect(normalize(p),tilt);
                        vec2 sample_uv=project_uv(p+across*56.,PROJECTION_MATRIX);
                        float background=-position_at(sample_uv,INV_PROJECTION_MATRIX).z;
                        float valid=rim(sample_uv)*smoothstep(z+.2,z+4.,background);
                        float grazing=1.-clamp(dot(tilt,-normalize(p)),0.,1.);
                        float distant=valid*(.21+.58*grazing*grazing);
                        if (distant>reflection.a)
                            reflection=vec4(textureLod(frame,sample_uv,0.).rgb,distant);
                    }
                    reflection.a *= mask*(1.-smoothstep(18.,30.,z));
                    col = mix(col,reflection.rgb,reflection.a*max(ssr,pool*.91));
                }
            }
        }
    }
    if (cloud_strength > 0. && debug_view == 0 && z < 600.) {
        // Project the sky's broad layer along the sun onto opaque world surfaces.
        vec3 world = (INV_VIEW_MATRIX*vec4(p,1.)).xyz;
        vec2 ground = world.xz - world.y*key_dir.xz/max(key_dir.y,.18);
        vec2 cloud_uv = ground/105. + key_dir.xz/(key_dir.y+.18);
        float broad = broad_clouds(cloud_uv,cloud_wind(cloud_seconds*cloud_speed));
        float shade = smoothstep(.38,.69,broad+.26*cloud_cover);
        float fade = smoothstep(.7,2.,z)*(1.-smoothstep(340.,600.,z));
        // Keep already dark areas and distant haze from taking the full shadow.
        float lit = smoothstep(.045,.34,dot(col,vec3(.2126,.7152,.0722)));
        fade *= lit*exp(-cloud_fog_density*length(p));
        col *= 1. - vec3(.38,.35,.30)*(shade*cloud_strength*fade);
    }
    bool lit_fog = village_fog && solar_span>0. && shafts>0. && solar_transmission>.001;
    vec3 view_ray=mat3(INV_VIEW_MATRIX)*normalize(p);
    float fog_light_path=0.;
    if (mist > .0 && debug_view==0) {
        float dist=length(p);
        if (village_fog) {
            vec2 air=trace_mist(CAMERA_POSITION_WORLD,view_ray,dist,lit_fog,seed);
            col=mix(col,mist_color,air.x);
            fog_light_path=air.y*38.;
        } else {
            vec3 sample_p=CAMERA_POSITION_WORLD+view_ray*min(55.,dist);
            col=mix(col,mist_color,mist*mist_profile(sample_p)*(1.-exp(-dist*.046)));
        }
    }
    if (ground_fog.x>0. && debug_view==0) {
        vec3 air=trace_ground_fog(CAMERA_POSITION_WORLD,view_ray,length(p),lit_fog,seed);
        vec3 tint=mist_color*.79+mix(vec3(.038,.048,.068),vec3(.21,.21,.20),sun_up);
        col=mix(col,tint,air.x)+lamp_light*air.z;
        fog_light_path=fog_light_path*(1.-air.x)+air.y*11.;
    }
    if (shower>.001 && debug_view==0) {
        vec3 ray=mat3(INV_VIEW_MATRIX)*normalize(p);
        float length_m=length(p);
        if (length_m>8. && textureLod(zbuf,uv,0.).r>.000002) {
            // Two wind-driven curtains, registered to different depths.
            vec3 column=CAMERA_POSITION_WORLD+ray*min(42.,length_m*.82);
            vec2 crosswind=column.xz*.14-squall_drift*6.5;
            float a=fog_noise(crosswind+column.y*.047);
            float b=fog_noise(crosswind*2.7+squall_drift*4.+column.y*.11);
            float veil=smoothstep(.27,.79,a*.64+b*.36);
            float depth=smoothstep(8.,64.,length_m)*(1.-smoothstep(.18,.55,ray.y));
            col=mix(col,mist_color*1.11,shower*depth*(.035+.215*veil));
        }
        if (lamp_range>.0 && open_sky>.0) {
            float extent=min(length_m,lamp_range*.76);
            float cone=.0;
            for(int i=0;i<5;i++) {
                float t=extent*(float(i)+.54)/5.;
                vec3 spot=CAMERA_POSITION_WORLD+ray*t-lamp_origin;
                float edge=dot(normalize(spot),lamp_axis);
                cone+=smoothstep(lamp_cos,1.,edge)*smoothstep(.18,.93,t)/(1.+t*.52);
            }
            col+=lamp_light*(extent*.019*cone*open_sky*shower);
        }
    }
    if (bank_density > 0. && debug_view == 0) {
        float scatter;
        float sunlight;
        float opacity = local_fog(CAMERA_POSITION_WORLD,view_ray,length(p),lit_fog,seed,scatter,sunlight);
        vec3 fog_light = mist_color*.82 + mix(vec3(.048,.058,.076),vec3(.23,.22,.20),sun_up);
        col = mix(col,fog_light,opacity) + lamp_light*scatter;
        fog_light_path=fog_light_path*(1.-opacity)+sunlight*9.;
    }
    if (lit_fog) {
        float volume=.71*(1.-exp(-solar_phase(view_ray)*fog_light_path));
        // The moon already uses the weaker night key. Keep its cool light
        // separate from the warm tint applied to the setting sun.
        vec3 light_color=bank_sun*vec3(1.,.89,.71)+bank_moon*vec3(1.17,1.36,1.56);
        vec3 scatter=light_color*(shafts*solar_transmission*volume);
        col+=scatter*max(vec3(.0),1.-.74*col);
    } else if (!village_fog && shafts>0. && solar_transmission>.001) {
        // Reversed Z. The sky draws at the far plane. A wall, roof or
        // tree over the solar disc blocks this sample before the loop.
        // Measure the visible fraction of the actual solar disk. A twig
        // across its center should not extinguish the whole shaft.
        vec2 radius_uv = .0035*vec2(PROJECTION_MATRIX[0][0],PROJECTION_MATRIX[1][1]);
        float visible_sun = 0.;
        for(int j=0;j<8;j++) {
            float angle = float(j)*.785398;
            vec2 tap = solar_uv+radius_uv*vec2(cos(angle),sin(angle));
            visible_sun += .125*(1.-step(.000002,textureLod(zbuf,tap,0.).r));
        }
        if (visible_sun>0.) {
            vec2 diff = solar_uv-uv;
            float gaps = 0.;
            for(int i=0;i<40;i++) {
                vec2 q = uv+diff*((float(i)+seed)/40.);
                gaps += 1.-step(.000002,textureLod(zbuf,q,0.).r);
            }
            gaps /= 40.;
            // Shafts need both an opening and an intervening silhouette.
            // Leave an uninterrupted patch of sky to the sky shader.
            float scatter = smoothstep(.01,.62,gaps)*(1.-smoothstep(.82,1.,gaps));
            float facing = max(0.,dot(normalize(p),mat3(VIEW_MATRIX)*fog_light_dir));
            col += bank_sun*(shafts*mix(.34,.62,shafts)*solar_transmission*visible_sun*scatter*pow(facing,5.)*
                smoothstep(.8,6.,z));
        }
    }
    if (debug_view==1) col = vec3(log2(z+1.)/log2(1.+reach));
    if (debug_view==2) col = n*.5+.5;
    if (debug_view==3) col = vec3(1.-min(1.,ambient.a*max(ao,1.)));
    if (debug_view==4) col = mix(vec3(.32,.8,.56),z<f ? vec3(1.,.39,.15) : vec3(.18,.42,.88),coc);
    if (debug_view==5) col = vec3(1.-shadow);
    if (debug_view==6) col = ambient.rgb;
    if (debug_view==7) col = reflection.rgb*min(1.,reflection.a*3.);
    if (debug_view==13) col = vec3(.5+velocity/px/(2.*cap),length(velocity/px)/cap);
    ALBEDO = clamp(col,vec3(0.),vec3(1.)) / pow(scene_exposure,1./2.2);
    ALPHA = 1.;
}
