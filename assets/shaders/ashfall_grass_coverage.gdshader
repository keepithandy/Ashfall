shader_type spatial;
render_mode cull_disabled, specular_disabled, world_vertex_coords;
uniform bool detail_active = false;
uniform float detail_blend : hint_range(0.0,1.0) = 0.0;
uniform float wind_strength : hint_range(0.0,1.0) = 0.4;
uniform vec2 wind_direction = vec2(0.819,0.574);
uniform vec2 viewer_xz = vec2(0.0);
uniform vec3 fade_distances = vec3(22.0,57.0,120.0);
uniform float ground_integration : hint_range(0.0,1.0) = 0.0;
uniform bool ground_litter = false;
uniform float interaction_strength : hint_range(0.0,1.0) = 0.0;
uniform vec4 active_source = vec4(0.0);
uniform vec4 source_motion = vec4(0.0);
uniform int trail_count = 0;
uniform vec4 trail_start[32];
uniform vec4 trail_end[32];
uniform vec4 trail_weight[32];
uniform vec4 trail_bounds = vec4(0.0);
uniform vec3 root_shade : source_color = vec3(0.105,0.223,0.118);
uniform vec3 root_meadow : source_color = vec3(0.186,0.322,0.169);
varying float dry_amount;
varying float root_patch;
varying float woodland_amount;
// Closest point on a horizontal trail segment, with a height gate to
// prevent disturbances passing through raised floors or across banks.
vec3 segment_effect(vec3 root, vec4 a, vec4 b, vec2 weights) {
    vec2 lo = min(a.xz,b.xz)-vec2(a.w);
    vec2 hi = max(a.xz,b.xz)+vec2(a.w);
    if (root.x<lo.x || root.z<lo.y || root.x>hi.x || root.z>hi.y) {
        return vec3(0.0);
    }
    vec2 ab = b.xz-a.xz;
    float t = clamp(dot(root.xz-a.xz,ab)/max(dot(ab,ab),0.0001),0.0,1.0);
    vec3 nearest = mix(a.xyz,b.xyz,t);
    vec2 offset = root.xz-nearest.xz;
    float d = length(offset);
    float influence = (1.0-smoothstep(a.w*0.25,a.w,d))*(1.0-smoothstep(0.45,1.15,abs(root.y-nearest.y)));
    vec2 along = ab/max(length(ab),0.001);
    vec2 away = offset/max(d,0.001);
    vec2 bend = (away*0.65+along*0.35)*weights.x*influence;
    return vec3(bend,weights.y*influence);
}
void vertex() {
    if (detail_active) {
        // Transition-only meshes encode the coarse endpoint in otherwise
        // unused UV components; see grass_geometry.transition_mesh.
        int packed = int(UV2.x*8388607.0+0.5);
        vec3 coarse_ratio = vec3(float(packed & 31),float((packed >> 5) & 31),float((packed >> 10) & 31))*(3.0/31.0);
        float coarse_uv = float((packed >> 15) & 15)/15.0;
        float coarse_morph = float((packed >> 19) & 3)/3.0;
        float fine_morph = float((packed >> 21) & 3)/3.0;
        int packed_xz = int(UV.x*4194303.0+0.5);
        vec2 coarse_xz = vec2(float((packed_xz >> 11) & 2047),float(packed_xz & 2047))/2047.0-0.5;
        vec3 coarse_vertex = (MODEL_MATRIX * vec4(coarse_xz.x,UV2.y,coarse_xz.y,1.0)).xyz;
        VERTEX = mix(VERTEX,coarse_vertex,detail_blend);
        vec3 mixed_normal = mix(TANGENT,NORMAL,detail_blend);
        NORMAL = dot(mixed_normal,mixed_normal)>0.000001 ? normalize(mixed_normal) : TANGENT;
        COLOR.rgb *= mix(vec3(1.0),coarse_ratio,detail_blend);
        UV.y = mix(UV.y,coarse_uv,detail_blend);
        UV2.x = mix(fine_morph,coarse_morph,detail_blend);
    }
    dry_amount = INSTANCE_CUSTOM.x;
    woodland_amount = INSTANCE_CUSTOM.y;
    vec3 root = MODEL_MATRIX[3].xyz;
    root_patch = 0.5+0.5*sin(root.x*0.087+sin(root.z*0.049)*1.7)*sin(root.z*0.071+root.x*0.023);
    float distance_to_viewer = length(root.xz - viewer_xz);
    float cutoff = fade_distances.z;
    if (INSTANCE_CUSTOM.z > 0.75) {
        cutoff = fade_distances.x;
    } else if (INSTANCE_CUSTOM.z > 0.25) {
        cutoff = fade_distances.y;
    }
    // Shrink surplus roots before chunk-tier swaps, without transparent cards.
    float fade_width = min(8.0,cutoff * 0.40);
    float fade = 1.0 - smoothstep(cutoff - fade_width,cutoff,distance_to_viewer);
    float outer = 1.0 - smoothstep(fade_distances.z - min(12.0,fade_distances.z * 0.45),fade_distances.z,distance_to_viewer);
    float scale_factor = min(fade,outer);
    VERTEX = root + (VERTEX - root) * scale_factor;
    // A light, continuous breeze with slow travelling swells. Keep roots
    // planted; wind_strength remains the single control for later balancing.
    vec2 direction = normalize(wind_direction);
    vec2 crosswind = vec2(-direction.y,direction.x);
    float phase = dot(root.xz,direction);
    float gust = 0.78 + 0.22 * sin(TIME * 0.38 - phase * 0.11);
    float sway = 0.075 + 0.055 * sin(TIME * 1.05 - phase * 0.42);
    float flutter = 0.014 * sin(TIME * 1.8 + dot(root.xz,crosswind) * 0.6);
    // Fine flutter gradually disappears at distance; slow gusts remain.
    flutter *= 1.0-smoothstep(fade_distances.x,fade_distances.y+0.01,distance_to_viewer);
    vec2 wind = (direction*sway*gust+crosswind*flutter)*UV.y*UV.y*wind_strength*INSTANCE_CUSTOM.w*scale_factor;
    vec2 bend = vec2(0.0);
    float flatten = 0.0;
    // Entirely skip history for distant roots and when disabled. Fixed
    // 32-entry upper bound; no per-blade physics or per-chunk trail uploads.
    if (interaction_strength>0.0 && distance_to_viewer<32.0) {
        vec2 offset = root.xz-active_source.xz;
        float dsq = dot(offset,offset);
        if (active_source.w>0.001 && dsq<9.0) {
            float d = sqrt(dsq);
            float height_gate = 1.0-smoothstep(0.45,1.15,abs(root.y-active_source.y));
            float influence = (1.0-smoothstep(source_motion.z*0.3,3.0,d))*height_gate;
            vec2 away = offset/max(d,0.001);
            bend = (away*0.72+source_motion.xy*0.28)*active_source.w*influence;
            flatten = active_source.w*source_motion.w*(1.0-smoothstep(0.15,max(source_motion.z,0.16),d))*height_gate;
        }
        if (trail_count>0 && root.x>=trail_bounds.x && root.z>=trail_bounds.y && root.x<=trail_bounds.z && root.z<=trail_bounds.w) {
            for (int i=0; i<32; i++) {
                if (i>=trail_count) { break; }
                vec3 effect = segment_effect(root,trail_start[i],trail_end[i],trail_weight[i].xy);
                // Select the strongest direction; overlapping segments
                // cannot sum into an excessive displacement.
                if (dot(effect.xy,effect.xy)>dot(bend,bend)) { bend=effect.xy; }
                flatten=max(flatten,effect.z);
            }
        }
        float local_fade = 1.0-smoothstep(24.0,32.0,distance_to_viewer);
        bend *= interaction_strength*local_fade;
        flatten *= interaction_strength*local_fade;
    }
    float morph = floor(clamp(UV2.x,0.0,1.0)*3.0+0.5);
    float flexibility = (morph<0.5 ? 0.85 : (morph<1.5 ? 1.0 : (morph<2.5 ? 0.72 : 0.38)))*mix(1.0,0.70,clamp(dry_amount,0.0,1.0));
    float resistance = morph>2.5 ? 0.52 : 1.0;
    // Short/dormant grass is less displaced, yet flattened mats retain
    // the longer-lived trail recovery. Keep blade bases fixed.
    float height = max(VERTEX.y-root.y,0.0);
    float reach = min(height*0.95,0.23*scale_factor);
    float compression = clamp(flatten*resistance,0.0,0.78);
    if (ground_litter) {
        VERTEX.xz += bend*0.018*scale_factor;
    } else {
        VERTEX.xz += bend*reach*flexibility*UV.y;
        VERTEX.y -= height*compression*UV.y;
        VERTEX.xz += wind*(1.0-compression*0.80);
    }
}
void fragment() {
    vec3 dry_tint = vec3(0.28,0.25,0.13) * mix(0.77,1.0,UV.y);
    vec3 green = COLOR.rgb * mix(vec3(1.0),vec3(0.72,0.82,0.70),woodland_amount);
    // Restrained pigment variation without emission or extra textures.
    float pigment = clamp(dry_amount,0.0,1.0);
    vec3 plant = mix(green,dry_tint,pigment*mix(0.60,0.79,UV.y));
    plant *= mix(0.92,1.04,root_patch);
    vec3 root_color = mix(root_shade,root_meadow,root_patch);
    root_color = mix(root_color,vec3(0.16,0.13,0.075),max(woodland_amount,dry_amount)*0.65);
    ALBEDO = ground_litter ? COLOR.rgb : mix(plant,root_color,(1.0-smoothstep(0.0,0.48,UV.y))*ground_integration*0.48);
    // Keep the existing world lights authoritative. A restrained upward
    // normal blend makes thin blades less harsh under low-angle moonlight.
    ROUGHNESS = 1.0;
    METALLIC = 0.0;
    SPECULAR = 0.0;
    NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
    vec3 up_view = normalize((VIEW_MATRIX * vec4(0.0,1.0,0.0,0.0)).xyz);
    if (!ground_litter) {
        // Avoid near-zero normals if a back face opposes the upward blend.
        vec3 blended = mix(NORMAL,up_view,ground_integration*0.28);
        NORMAL = blended*inversesqrt(max(dot(blended,blended),0.0001));
        AO = mix(0.72,1.0,smoothstep(0.0,0.55,UV.y)*ground_integration+(1.0-ground_integration));
    }
}



