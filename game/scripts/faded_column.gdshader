shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_always;
uniform float opacity;
void fragment() {
	float shade = .72 + .24 * max(0., dot(NORMAL, normalize(vec3(-.5,.7,.5))));
	ALBEDO = mix(COLOR.rgb, vec3(.95,.845,.676), .23) * shade;
	ALPHA = opacity;
}
