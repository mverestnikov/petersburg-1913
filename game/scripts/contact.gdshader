shader_type spatial;
render_mode unshaded, shadows_disabled;
void fragment() {
	ALBEDO=vec3(.105,.078,.12);
	ALPHA=.49*(1.-smoothstep(.06,.49,distance(UV,vec2(.5))));
}
