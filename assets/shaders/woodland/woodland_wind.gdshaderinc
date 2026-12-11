// Shared local-space displacement for live foliage and woody branches.
// World phase is independent of object yaw and MultiMesh placement.
vec3 woodland_bend(vec3 local, mat4 model, float clock, float strength) {
    vec2 direction = vec2(0.819152,0.573576);
    vec2 across = vec2(-direction.y,direction.x);
    float phase = dot(model[3].xz,direction);
    float gust = 0.62+0.38*sin(clock*0.55-phase*0.11);
    float h = clamp((local.y-0.35)/7.75,0.0,1.0);
    float bend = h*h*strength;
    vec2 offset = (direction*(0.045+0.085*sin(clock*0.84-phase*0.17))*gust
        +across*0.025*sin(clock*1.12+phase*0.13))*bend;
    return inverse(mat3(model))*vec3(offset.x,0.0,offset.y);
}
