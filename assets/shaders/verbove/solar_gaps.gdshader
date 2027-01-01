shader_type canvas_item;
render_mode unshaded, blend_disabled;

// A filtered neighbourhood distinguishes broken sunlight from open blue sky.
// This pass runs only when rebuilding the light map, never on a camera turn.
uniform sampler2D shadow_map : filter_nearest, repeat_disable;
uniform float radius;
uniform float span;

void fragment() {
    float cover=.0;
    vec2 blockers=vec2(.0);
    float distance_sum=.0;
    vec2 offset=vec2(1.,.0);
    for(int i=0;i<48;i++) {
        // Golden-angle disk with denser samples close to the centre.
        float r=(float(i)+.5)/48.;
        vec3 sample_map=textureLod(shadow_map,UV+offset*r*radius,.0).rgb;
        float weight=sample_map.b*(1.-r*r);
        cover+=weight;
        blockers+=weight*offset;
        distance_sum+=weight*dot(sample_map.rg,vec2(1.,1./255.));
        offset=mat2(vec2(-.737369,.675490),vec2(-.675490,-.737369))*offset;
    }
    // Measure the exposed part of the column between the opening and its
    // receiver. A small footprint softens thin twigs before integration.
    float ceiling=distance_sum/max(.00001,cover);
    vec2 texel=1./vec2(textureSize(shadow_map,0));
    float open_fraction=.0;
    float path=.0;
    for(int y=-1;y<=1;y++) {
        for(int x=-1;x<=1;x++) {
            vec2 sample_uv=UV+vec2(float(x),float(y))*texel;
            float bottom=dot(textureLod(shadow_map,sample_uv,.0).rg,vec2(1.,1./255.));
            float gap=clamp((ceiling-bottom)*span,.0,48.);
            float w=smoothstep(.15,1.6,gap)*(x==0 ? 2. : 1.)*(y==0 ? 2. : 1.);
            path+=w*gap;
            open_fraction+=w;
        }
    }
    float encoded=ceiling*255.;
    // Light between branches is more distinct than light at an open roof edge.
    float enclosed=1.-length(blockers)/max(cover,.001);
    float strength=smoothstep(.012,.57,cover/32.)*(.28+.72*enclosed)*open_fraction/16.;
    COLOR=vec4(floor(encoded)/255.,fract(encoded),path/max(.0001,open_fraction*48.),strength);
}
