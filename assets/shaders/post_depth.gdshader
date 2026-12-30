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
uniform float sun_up;
uniform vec3 bank_sun;
#include "res://assets/shaders/cloud_field.gdshaderinc"
uniform float cloud_strength;
uniform float cloud_cover;
uniform float cloud_fog_density;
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
// Clip the view ray to a soft, terrain-aligned ellipsoid and the first
// opaque surface. Distances stay in metres, including when the eye is inside.
float local_fog(vec3 eye, vec3 ray, float far_t, out float scatter) {
    scatter = 0.;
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
        if (lamp_range > 0.) {
            // Use the true world ray for lighting, not the slope-adjusted bank ray.
            vec3 from_lamp = (eye-lamp_origin) + world_ray*t;
            float r = max(.001,length(from_lamp));
            float cone = dot(from_lamp,lamp_axis)/r;
            if (r < lamp_range && cone > lamp_cos) {
                float profile = pow(clamp((cone-lamp_cos)/(1.-lamp_cos),0.,1.),lamp_edge);
                float radial = pow(1.-r/lamp_range,lamp_falloff)*smoothstep(.12,.65,r);
                // Both the incident light and the return pass through the mist.
                scatter += profile * radial * tau * exp(-2.*sum-tau);
            }
        }
        sum += tau;
    }
    return 1.-exp(-sum);
}

void vertex() {
    POSITION = vec4(VERTEX.xy, 1., 1.);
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
        if ((ssr > .0 || debug_view==7) && z < 30.) {
            float mask = smoothstep(.87,.98,(mat3(INV_VIEW_MATRIX)*n).y);
            if (mask>.0) {
                reflection = wet_reflection(p,n,PROJECTION_MATRIX,INV_PROJECTION_MATRIX);
                reflection.a *= mask*(1.-smoothstep(18.,30.,z));
                col = mix(col,reflection.rgb,reflection.a*ssr);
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
    if (mist > .0) {
        vec3 world = (INV_VIEW_MATRIX*vec4(p,1.)).xyz;
        vec3 from_cam = world - CAMERA_POSITION_WORLD;
        float dist = length(from_cam);
        vec3 sample_p = CAMERA_POSITION_WORLD + from_cam * min(1.,55./max(dist,.01));
        float density = 1.-smoothstep(mist_height-1.,mist_height+3.,sample_p.y);
        vec2 v = sample_p.xz*.09 + vec2(seconds*.032*drift,0.);
        float bank = .4+.45*fog_noise(v)+.15*fog_noise(v*3.37);
        col = mix(col,mist_color,mist*density*bank*(1.-exp(-dist*.046)));
    }
    float opacity = 0.;
    if (bank_density > 0. && debug_view == 0) {
        vec3 ray = mat3(INV_VIEW_MATRIX)*normalize(p);
        float scatter;
        opacity = local_fog(CAMERA_POSITION_WORLD,ray,length(p),scatter);
        vec3 fog_light = mist_color*.82 + mix(vec3(.048,.058,.076),vec3(.23,.22,.20),sun_up);
        col = mix(col,fog_light,opacity) + lamp_light*scatter;
    }
    if (shafts>0. && light.z<-.1 && sun_up>.01) {
        vec2 sun = project_uv(light,PROJECTION_MATRIX);
        vec2 diff = sun-uv;
        float glow = .0;
        for(int i=0;i<24;i++) {
            float t = (float(i)+seed)/24.;
            vec2 q = uv + diff*t*.94;
            float sky = smoothstep(400.,600.,-position_at(q,INV_PROJECTION_MATRIX).z);
            glow += sky*rim(q)*(1.-t*.6);
        }
        float strength = shafts*rim(sun);
        col += vec3(1.,.89,.68)*glow*(.028*strength*sun_up)*exp(-length(diff)*3.)*(1.-opacity);
        if (opacity > 0.) {
            // Reuse the sky gaps between silhouettes along the ray to the sun.
            // Let shadowed mist stay cool and light up the sun-facing wisps.
            float gaps = smoothstep(1.,12.,glow);
            float facing = max(dot(normalize(p),light),0.);
            float lit = strength*opacity*(.25+.75*pow(facing,4.));
            col += bank_sun*lit*(gaps*.52-.14);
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
