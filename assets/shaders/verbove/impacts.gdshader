shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_never, shadows_disabled;
// A single contact event drives a small cluster of child sprites. Their
// initial velocities and lifetimes vary, with gravity in metres per second.
uniform float seconds;
uniform float wet_light;
uniform float backlight;
uniform vec2 wind;
uniform float lamp_range;
uniform vec3 lamp_origin;
uniform vec3 lamp_direction;
uniform float lamp_cos;
varying float alpha;
varying float energy;
varying float wave;
varying float age;
void vertex(){
    float life = seconds-INSTANCE_CUSTOM.x;
    float seed = INSTANCE_CUSTOM.y;
    bool boot = INSTANCE_CUSTOM.z<.0;
    float power = abs(INSTANCE_CUSTOM.z);
    float water = INSTANCE_CUSTOM.w;
    float index = UV2.x;
    vec3 origin = MODEL_MATRIX[3].xyz;
    vec3 p = origin;
    vec3 corner = vec3(0.);
    float brightness = .86;
    float r = fract(seed*31.16 + index*.618);
    float angle = seed*6.283185+index*2.39996;
    vec2 v = vec2(sin(angle),cos(angle));
    wave = 0.;
    age = life;
    if (index < .5) {
        // Expanding annular pressure wave, aligned with the contact plane.
        float diameter = (.014+life*.52)*power;
        corner = mat3(MODEL_MATRIX)*vec3(VERTEX.x,.0,VERTEX.y)*diameter;
        alpha = water*(1.-smoothstep(.018,.42,life))*.28;
        wave = 1.;
    } else {
        float up = (.42+.73*r)*sqrt(power);
        float rise = life*(up-4.905*life);
        p.y += rise;
        p.xz += (v*(.13+.49*r)*power+wind*.042*life)*life;
        if (boot) p -= MODEL_MATRIX[2].xyz * life * (.23+.31*r)*power;
        float radius = max(.004, distance(CAMERA_POSITION_WORLD,p)*.0019)*(.66+r)*power;
        corner = mat3(INV_VIEW_MATRIX)*vec3(VERTEX.xy*vec2(1.,1.45+abs(up-9.81*life))*radius,0.);
        alpha = (1.-smoothstep(.0,up/4.905,life))*.66;
        brightness = .72+.38*r;
    }
    if (life<0. || life>.48 || alpha<.001) {
        POSITION=vec4(-2.,-2.,0.,1.);
    } else {
        POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(p+corner,1.);
    }
    float torch=0.;
    if (lamp_range>0.) {
        vec3 rel=p-lamp_origin;
        torch=smoothstep(lamp_cos,1.,dot(normalize(rel),lamp_direction))*(1.-smoothstep(.5,lamp_range,length(rel)));
    }
    energy=brightness*(wet_light*.86+backlight*.2+torch*.92);
}
void fragment(){
    float d=length(UV*2.-1.);
    float shape=1.-smoothstep(.0,1.,d);
    if (wave>.5) {
        float band = .072 + min(.22,fwidth(d));
        shape = (1.-smoothstep(.0,band,abs(d-.81)))+.37*(1.-smoothstep(.0,band,abs(d-.53)));
        shape *= smoothstep(0.,.045,age);
    }
    ALBEDO=vec3(.86,.92,1.)*energy;
    ALPHA=shape*alpha;
}
