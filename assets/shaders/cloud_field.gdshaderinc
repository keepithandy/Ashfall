uniform float cloud_speed : hint_range(0.0,0.04) = 0.0096;
// Authored weather phase; default preserves the original cloud pattern.
uniform vec2 cloud_phase = vec2(0.0);
float hash2(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float noise2(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    vec2 u = f*f*(3.0-2.0*f);
    return mix(mix(hash2(i),hash2(i+vec2(1.0,0.0)),u.x),
        mix(hash2(i+vec2(0.0,1.0)),hash2(i+vec2(1.0,1.0)),u.x),u.y);
}
float cloud_noise(vec2 p) {
    return 0.55*noise2(p)+0.25*noise2(p*2.03+vec2(9.0,3.0))
        +0.13*noise2(p*4.1)+0.07*noise2(p*8.2);
}
vec2 cloud_wind(float cloud_time) {
    return vec2(0.92,0.39)*cloud_time+cloud_phase;
}
float broad_clouds(vec2 uv, vec2 wind) {
    return cloud_noise((uv-wind)*2.8+vec2(7.1,19.3));
}
