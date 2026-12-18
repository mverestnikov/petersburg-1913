// One screen-door pattern shared by roof, walls, windows and props.
// Matching holes across depth layers keep the hero visible through a whole block.
global uniform vec4 walker_focus;
bool veil(vec3 view_pos, mat4 inv_view, vec2 pixel) {
	if (walker_focus.w < .5) return false;
	vec3 ray = walker_focus.xyz - inv_view[3].xyz;
	vec3 p = mat3(inv_view) * view_pos;
	float t = dot(p,ray) / dot(ray,ray);
	if(t <= .0 || t >= .984) return false;
	// Project each foreground fragment onto the plane through the walker.
	// Distance to a vertical capsule keeps the opening tight around head and feet.
	vec3 delta=transpose(mat3(inv_view))*(p/t-ray);
	vec2 d=vec2(delta.x,max(0.,abs(delta.y)-.57));
	float r2=dot(d,d);
	if(r2>3.61) return false;
	float fade=(1.-smoothstep(.24,3.61,r2))*smoothstep(.016,.052,1.-t);
	float pattern=fract(52.982 * fract(dot(floor(pixel),vec2(.06711056,.00583715))));
	return pattern < fade*.982;
}
