// World metres. The channel pack is linear data, including the alpha channel.
uniform sampler2D masonry : filter_linear_mipmap, repeat_enable;
varying vec3 world;
varying vec3 axis;
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	axis = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

vec2 elevation() {
	return vec2(dot(world.xz,vec2(axis.z,-axis.x)),world.y);
}
vec3 render_coat(vec3 c) {
	vec2 p=elevation();
	float coat=texture(masonry,p/5.6).r;
	float damp=1.-smoothstep(.0,1.9,world.y+coat*1.6-.99);
	// Pigment loss follows the wash of rain down the lime, strongest
	// in the splash zone. Keep the high-frequency plaster on the dry wall.
	float streak = texture(masonry,p/vec2(2.65,13.4)).r;
	float wash = smoothstep(.015,.16,.71-streak) * (.44+.56*damp);
	c = mix(c,vec3(.46,.382,.337),.16*damp+.22*wash);
	return c*(.35+.84*coat-.17*damp);
}
vec3 standing_seam(vec3 c) {
	// Align long seams to the slope rather than a single map direction.
	vec2 dir=length(axis.xz)>.03 ? normalize(axis.xz) : vec2(.0,1.);
	vec2 uv=vec2(dot(world.xz,vec2(dir.y,-dir.x)),dot(world.xz,dir)*axis.y-world.y*length(axis.xz));
	float zinc=texture(masonry,uv/vec2(3.84,5.7)).a;
	return c*(.19+1.12*zinc)+vec3(.039,.052,.075)*max(axis.y,0.);
}
