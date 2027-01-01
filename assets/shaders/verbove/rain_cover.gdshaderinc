// 16 m pages, 8 samples per metre. See tools/verbove/bake_rain_cover.gd.
uniform sampler2D rain_cover : filter_nearest, repeat_disable;
float cover_height(vec2 world) {
    ivec2 sample_id = ivec2(floor(world * 8.));
    ivec2 page = ivec2(floor(world / 16.)) + ivec2(64);
    int index = int(texelFetch(rain_cover,clamp(page,ivec2(0),ivec2(127)),0).r);
    if (index == 0) return -16.;
    ivec2 at = ivec2(index % 16,index / 16)*128 + (sample_id & ivec2(127));
    return texelFetch(rain_cover,at,0).r - 16.;
}
