shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled, shadows_disabled;
uniform sampler2D depth_map : hint_depth_texture, filter_nearest, repeat_disable;
global uniform float city_look;
void vertex() {
	POSITION = vec4(VERTEX.xy,1.,1.);
}

void fragment() {
	// Reverse Z is affine on a projected plane. A symmetric difference
	// cancels the slope of a pavement or roof. Ink only its nearer edge.
	vec2 dx = vec2(1./VIEWPORT_SIZE.x,0.);
	vec2 dy = vec2(0.,1./VIEWPORT_SIZE.y);
	float d = textureLod(depth_map,SCREEN_UV,0.).r;
	vec2 pair = vec2(textureLod(depth_map,SCREEN_UV+dx,0.).r + textureLod(depth_map,SCREEN_UV-dx,0.).r,
			textureLod(depth_map,SCREEN_UV+dy,0.).r + textureLod(depth_map,SCREEN_UV-dy,0.).r);
	float cut = (2.*d-min(pair.x,pair.y))/max(.00001,d);
	vec4 view = INV_PROJECTION_MATRIX*vec4(0.,0.,d*2.-1.,1.);
	float far_fade = 1.-smoothstep(27.,103.,-view.z/view.w);
	float weight = city_look < .5 ? .46 : (city_look < 1.5 ? .68 : .32);
	ALBEDO = city_look > 1.5 ? vec3(.181,.089,.133) : vec3(.105,.093,.149);
	ALPHA = weight * far_fade * (.56*smoothstep(.006,.048,cut)+.44*smoothstep(.048,.41,cut));
}
