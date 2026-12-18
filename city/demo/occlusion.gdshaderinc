// One screen-door pattern shared by roof, walls, windows and props.
// Matching holes across depth layers keep the hero visible through a whole block.
global uniform vec4 walker_focus;
bool veil(vec3 view_pos, mat4 inv_view, vec2 pixel) {
	if (walker_focus.w < .5) return false;
	vec3 ray = walker_focus.xyz - inv_view[3].xyz;
	vec3 p = mat3(inv_view) * view_pos;
	float t = dot(p,ray) / dot(ray,ray);
	if(t <= .0 || t >= .984) return false;
	float r = length(p - ray*t) / max(.05,t);
	if(r > 15.) return false;
	float pattern=fract(52.982 * fract(dot(floor(pixel),vec2(.06711056,.00583715))));
	float fade = (1.-smoothstep(2.,10.5,r)) * smoothstep(.016,.041,1.-t);
	// A close foreground wall may cover most of the view.
	fade=max(fade,.72*(1.-smoothstep(6.,15.,r))*(1.-smoothstep(.72,.93,t)));
	return pattern < fade*.84;
}
