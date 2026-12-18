shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;

// A distant cornice and rows of warm windows reflected in period glazing.
// Project a virtual elevation instead of sampling another viewport on WebGL.
varying vec3 world;
void vertex(){
    world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
    vec3 n=normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz);
    vec3 ray=reflect(-(INV_VIEW_MATRIX*vec4(VIEW,0.)).xyz,n);
    float facing=abs(dot(ray,n));
    vec3 hit=world+ray*min(56.,19./max(facing,.15));
    float u=dot(hit.xz,vec2(n.z,-n.x));
    vec2 grid=vec2(u/3.,hit.y/3.3);
    vec2 edge=abs(fract(grid)-.5);
    float lit=step(.73,fract(sin(dot(floor(grid),vec2(4.31,7.77)))*331.));
    float glass=step(edge.x,.23)*step(edge.y,.34);
    float roof=16.+3.*sin(floor(u/21.)*21.);
    vec3 tint=mix(vec3(.32,.26,.255),mix(vec3(.136,.17,.22),vec3(.98,.64,.31),lit),glass);
    tint=mix(tint,vec3(.59,.51,.56),smoothstep(roof-.1,roof+.1,hit.y));
    ALBEDO=mix(vec3(.21,.17,.19),tint,smoothstep(-1.,2.,hit.y));
    ALPHA=.21+.39*pow(1.-clamp(facing,0.,1.),2.)+.1*lit*glass;
}
