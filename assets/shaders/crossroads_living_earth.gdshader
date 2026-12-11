shader_type spatial;
render_mode cull_back, diffuse_burley, specular_disabled;

// One grass surface across the village and all four countryside meshes.
uniform sampler2D grass_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_roughness : filter_linear_mipmap, repeat_enable;
uniform sampler2D grass_ao : filter_linear_mipmap, repeat_enable;
uniform sampler2D woodland_mask : hint_default_black, filter_linear, repeat_disable;
uniform vec4 woodland_map_rect = vec4(-180.0, -210.0, 360.0, 420.0);
uniform sampler2D country_woodland_mask : hint_default_black, filter_linear, repeat_disable;
uniform sampler2D forest_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D forest_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D forest_roughness : filter_linear_mipmap, repeat_enable;
uniform sampler2D stone_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_roughness : filter_linear_mipmap, repeat_enable;

uniform vec3 shade_green : source_color = vec3(0.105, 0.223, 0.118);
uniform vec3 meadow_green : source_color = vec3(0.186, 0.322, 0.169);
uniform vec3 moss_green : source_color = vec3(0.279, 0.373, 0.187);

uniform vec4 crop_parcel = vec4(-82.0,-164.0,20.0,46.0);
uniform vec4 pasture_parcel = vec4(-82.0,118.0,21.0,49.0);

uniform vec2 crop_row_axis = vec2(1.0,0.0);
uniform float grass_ground_integration : hint_range(0.0,1.0) = 0.0;

varying vec2 ground_position;
varying vec3 ground_world_normal;

void vertex() {
    ground_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
    ground_world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

float ground_hash(vec2 p) {
    vec3 q = fract(vec3(p.xyx) * 0.1031);
    q += dot(q, q.yzx + 33.33);
    return fract((q.x + q.y) * q.z);
}

float ground_noise(vec2 p) {
    vec2 cell = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(
        mix(ground_hash(cell), ground_hash(cell + vec2(1.0, 0.0)), f.x),
        mix(ground_hash(cell + vec2(0.0, 1.0)), ground_hash(cell + vec2(1.0, 1.0)), f.x),
        f.y
    );
}

void fragment() {
    vec2 uv = ground_position * 0.5;
    vec2 offset_uv = uv + vec2(0.37, 0.61);
    float large_patch = ground_noise(ground_position * 0.046 + vec2(24.3, 7.5));
    float small_patch = ground_noise(ground_position * 0.19);
    float blend = smoothstep(0.28, 0.72, small_patch);
    vec3 photograph = mix(texture(grass_albedo, uv).rgb, texture(grass_albedo, offset_uv).rgb, blend);
    float detail = dot(photograph, vec3(0.2126, 0.7152, 0.0722));

    float green_patch = smoothstep(0.12, 0.86, mix(large_patch, small_patch, 0.40));
    vec3 palette = mix(shade_green, meadow_green, green_patch);
    palette = mix(palette, moss_green, smoothstep(0.59, 0.93, large_patch) * 0.78);
    vec2 woodland_uv = (ground_position - woodland_map_rect.xy) / woodland_map_rect.zw;
    float in_village = step(0.0,woodland_uv.x)*step(woodland_uv.x,1.0)*step(0.0,woodland_uv.y)*step(woodland_uv.y,1.0);
    vec2 country_uv = (ground_position+vec2(700.0,750.0))/vec2(1400.0,1500.0);
    float outside = max(abs(ground_position.x)-180.0,abs(ground_position.y)-210.0);
    float country_weight = smoothstep(0.0,18.0,outside);
    float canopy = max(texture(woodland_mask,woodland_uv).r*in_village,texture(country_woodland_mask,country_uv).r*country_weight);
    // Leaf litter and bare soil follow planted crowns, not an arbitrary
    // repeating pattern. Feather to green at forest edges.
    float litter = smoothstep(0.12,0.76,canopy*(0.72+0.28*small_patch));
    float slope = 1.0-clamp(normalize(ground_world_normal).y,0.0,1.0);
    float slope_patch = ground_noise(ground_position*0.081+vec2(14.2,-9.3));
    float rock = smoothstep(0.035,0.16,slope)*smoothstep(0.38,0.82,slope_patch)*country_weight*(1.0-litter*0.65);
    // Keep the central road corridor clear of exposed rock even in the distance.
    rock *= smoothstep(22.0,45.0,abs(ground_position.x));
    float soil = smoothstep(0.54,0.86,large_patch)*smoothstep(0.015,0.085,slope)*country_weight*(1.0-rock)*0.48;
    // Shared with grass_surface.exposed_weight(): roots thin in the same
    // broad irregular patches where the existing soil/gravel shows through.
    vec2 warp = vec2(sin(ground_position.y*0.037+ground_position.x*0.019)*7.0,sin(ground_position.x*0.043-ground_position.y*0.014)*6.0);
    vec2 q = ground_position+warp;
    float broad = sin(q.x*0.087+sin(q.y*0.049)*1.7)*sin(q.y*0.071+q.x*0.023);
    float fine = sin(q.x*0.29-q.y*0.16)*sin(q.y*0.23+q.x*0.11);
    float exposed = smoothstep(0.44,0.85,broad*0.72+fine*0.28)*grass_ground_integration;
    soil = max(soil,exposed*0.80*(1.0-rock));
    rock = max(rock,exposed*smoothstep(0.025,0.12,slope)*0.48);
    float forest_mix = max(litter,soil);
    vec2 forest_uv = ground_position*0.72;
    vec2 rock_uv = ground_position*0.86;
    vec3 grass = palette * mix(0.72,1.18,smoothstep(0.035,0.56,detail));
    vec3 forest = texture(forest_albedo,forest_uv).rgb*vec3(0.56,0.54,0.49);
    vec3 stone = texture(stone_albedo,rock_uv).rgb*vec3(0.62,0.61,0.57);
    // Mud and wet leaf litter track the authored creek center, fading at ends.
    float creek_x = -130.0+5.0*sin(ground_position.y*0.032)+3.0*sin(ground_position.y*0.061);
    // Match the shared profile's asymmetric bank/terrace dimensions.
    float z = ground_position.y;
    float signed_offset = ground_position.x-creek_x;
    float side = signed_offset<0.0 ? -1.0 : 1.0;
    float d = abs(signed_offset);
    float natural_weight = smoothstep(8.0,28.0,abs(z+20.0));
    float bank = mix(6.0,6.0+0.85*sin(z*0.041+0.7)+0.65*side*cos(z*0.032),natural_weight);
    float flood = mix(9.0,max(bank+4.0,13.5+2.7*sin(z*0.021+side*1.1)+1.4*side*cos(z*0.035)),natural_weight);
    float reach = (1.0-smoothstep(320.0,350.0,abs(z)))*(1.0-smoothstep(-114.0,-110.0,ground_position.x))*smoothstep(-164.0,-160.0,ground_position.x);
    float creek_wet = (1.0-smoothstep(3.1,bank+1.3,d))*reach;
    float flood_moisture = (1.0-smoothstep(bank+0.5,flood,d))*reach*natural_weight*smoothstep(0.22,0.77,large_patch);
    float gravel_bar = smoothstep(0.0,0.65,side*sin(z*0.032))*smoothstep(1.8,3.1,d)*(1.0-smoothstep(bank-0.8,bank+0.4,d))*reach*natural_weight;
    forest_mix = max(forest_mix,max(creek_wet*0.85,flood_moisture*0.36));
    rock = max(rock,max(smoothstep(0.025,0.16,slope)*smoothstep(0.38,0.85,slope_patch)*creek_wet*0.56,gravel_bar*0.65));
    ALBEDO = mix(mix(grass,forest,forest_mix),stone,rock)*mix(1.0,0.64,max(creek_wet,flood_moisture*0.35));
    // Worked soil lies on the original terrain, not on raised visual planes.
    vec2 crop_local = ground_position-(crop_parcel.xy+crop_parcel.zw*0.5);
    crop_local.x -= 0.65*sin(crop_local.y*0.21);
    vec2 crop_edge = crop_parcel.zw*0.5-vec2(1.7,3.0)-abs(crop_local);
    float crop_mask = smoothstep(-0.6,0.6,min(crop_edge.x,crop_edge.y));
    float row_coord = dot(crop_local,crop_row_axis);
    float row = 0.5+0.5*cos((row_coord+0.15*sin(crop_local.y*0.24))*6.283185/0.95);
    // Narrow uncultivated infiltration margin; no simulated running water.
    float drain_edge = 1.0-smoothstep(0.3,1.8,abs(ground_position.x-(-64.0)));
    float drain_reach = smoothstep(-154.0,-150.0,ground_position.y)*(1.0-smoothstep(-133.0,-129.0,ground_position.y));
    float drain_mask = drain_edge*drain_reach;
    crop_mask *= 1.0-drain_mask;
    vec3 worked = texture(forest_albedo,ground_position*0.91).rgb*vec3(0.69,0.55,0.41);
    worked *= mix(0.74,1.14,smoothstep(0.1,0.9,row));
    worked *= mix(0.87,1.08,small_patch);
    ALBEDO = mix(ALBEDO,worked,crop_mask);
    ALBEDO = mix(ALBEDO,forest*vec3(0.76,0.78,0.71),drain_mask*0.65);
    vec2 pasture_local = ground_position-(pasture_parcel.xy+pasture_parcel.zw*0.5);
    vec2 pasture_edge = pasture_parcel.zw*0.5-abs(pasture_local);
    float pasture_mask = smoothstep(0.0,2.5,min(pasture_edge.x,pasture_edge.y));
    ALBEDO = mix(ALBEDO,grass*vec3(1.13,1.02,0.83),pasture_mask*0.65);
    vec3 grass_n = mix(texture(grass_normal,uv).rgb,texture(grass_normal,offset_uv).rgb,blend);
    vec3 ground_normal = mix(mix(grass_n,texture(forest_normal,forest_uv).rgb,forest_mix),texture(stone_normal,rock_uv).rgb,rock);
    NORMAL_MAP = mix(ground_normal,texture(forest_normal,ground_position*0.91).rgb,crop_mask);
    NORMAL_MAP_DEPTH = mix(0.48,0.62,max(forest_mix,rock));
    ROUGHNESS = mix(mix(clamp(texture(grass_roughness,uv).r,0.74,1.0),texture(forest_roughness,forest_uv).r,forest_mix),texture(stone_roughness,rock_uv).r,rock);
    AO = mix(1.0,texture(grass_ao,uv).r,0.37*(1.0-forest_mix));
}
