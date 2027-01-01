shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, diffuse_burley, specular_schlick_ggx;

// A wet rubber sole transfers silt unevenly. All lengths below are in mm.
// The inner arch and the worn outer lugs mirror with the side of the boot.
uniform float wash;
varying vec2 sole;
varying vec3 stamp;
void vertex() {
    sole=VERTEX.xz*1000.;
    sole.x*=INSTANCE_CUSTOM.x;
    stamp=INSTANCE_CUSTOM.yzw;
}

float grit(vec2 cell) {
    vec3 k=fract(cell.xyx*vec3(.1031,.103,.0973));
    k+=dot(k,k.yzx+33.33);
    return fract((k.x+k.y)*k.z);
}
float silt(vec2 p) {
    vec2 i=floor(p),f=fract(p);
    f=f*f*(3.-2.*f);
    return mix(mix(grit(i),grit(i+vec2(1.,0.)),f.x),
               mix(grit(i+vec2(0.,1.)),grit(i+1.),f.x),f.y);
}
float rounded_block(vec2 p,vec2 half_size,float radius) {
    vec2 q=abs(p)-half_size+radius;
    return length(max(q,vec2(0.)))+min(max(q.x,q.y),0.)-radius;
}
void fragment() {
    vec2 p=sole;
    vec2 sample_p=p+stamp.z*vec2(42.9,8.6);
    float coarse=silt(sample_p*.087);
    float grain=silt(sample_p*.43);
    float grit_mix=.68*coarse+.32*grain;
    float age=max(0.,wash-stamp.y);
    float ink=stamp.x*(1.-smoothstep(.23,1.,age));
    float aa=clamp(fwidth(p.y)*.47+fwidth(p.x)*.32,.8,12.);
    p+=vec2(coarse-.5,grain-.5)*3.6;
    float arch=smoothstep(-46.,46.,p.y);
    p.x-=arch*9.-smoothstep(48.,110.,p.y)*10.;
    float width=62.-arch*17.-smoothstep(78.,144.,-p.y)*6.;
    float fore=rounded_block(p-vec2(0.,-55.),vec2(width,102.),min(width-2.,46.));
    float heel=rounded_block(p-vec2(0.,103.),vec2(49.5,50.),24.);
    float border=min(fore,heel)+(grit_mix-.5)*7.;
    float sole_mask=1.-smoothstep(-aa,aa,border);

    // Interrupted chevrons down the ball, staggered shoulder blocks, and
    // a separate square-cut heel. A little mud bridges the recesses.
    float x=abs(p.x);
    float band=p.y+.50*x+(p.x>0.?2.5:-2.5);
    float groove=abs(mod(band+9.,26.)-13.)-3.4;
    float split=min(abs(x-29.)-2.6,x-2.7);
    float blocks=min(groove,split);
    if (x>31.) blocks=abs(mod(p.y-.24*x+6.,24.)-12.)-3.6;
    if (p.y< -113.) blocks=min(max(blocks,-fore-10.),abs(p.x)-2.);
    if (p.y>50.) {
        float cuts=abs(mod(p.y+.13*x,26.)-13.)-3.2;
        blocks=min(cuts,abs(x-17.)-3.);
    }
    float tread=smoothstep(-aa,aa,blocks+(grain-.5)*3.);
    float fill=mix(.16+.23*coarse,1.,tread);
    float rough_edge=(1.-smoothstep(.0,15.,abs(border)))*smoothstep(.53,.76,grit_mix);
    float fleck=smoothstep(.76,.91,grain*.82+coarse*.18)*(1.-smoothstep(4.,37.,border));
    float mud=max(sole_mask*fill,max(rough_edge*.64,fleck*.76));
    float broken=smoothstep(.20,.46,grit_mix+.14*ink-.12*age);
    float clay=clamp(.42*grain+.72*coarse-.18*fill,.0,1.);
    ALBEDO=mix(vec3(.241,.149,.081),vec3(.545,.392,.247),clay);
    ROUGHNESS=.31+.36*coarse+.19*age;
    SPECULAR=.37;
    ALPHA=clamp(mud*ink*broken*(.78+.38*grain),0.,.96);
}
