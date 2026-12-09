shader_type sky;
// A native sky renders the same visible moon and stars if the fullscreen
// overlay is unavailable (including editor preview). No TIME dependency;
// radiance remains black at night so it cannot illuminate the scene.
#include "res://assets/shaders/crossroads_night_palette.gdshaderinc"
void sky() {
    if (AT_CUBEMAP_PASS) {
        COLOR = night_mode ? vec3(0.0) : mix(vec3(0.68,0.74,0.77),vec3(0.39,0.53,0.65),max(EYEDIR.y,0.0));
    } else {
        COLOR = crossroads_sky_color(normalize(EYEDIR),0.0,0.0011);
    }
}
