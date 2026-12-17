shader_type spatial;
render_mode unshaded, cull_disabled;

// Keep cutouts out of the opaque shader so the rest can use early depth tests.
void fragment() {
	vec2 p=abs(fract(UV)-.5);
	float rod=abs(fract(UV.x*10.)-.5);
	float ring=abs(length(vec2((fract(UV.x*5.)-.5)*.43,UV.y-.74))-.119);
	if(p.x<.472 && p.y<.46 && rod<.421 && ring>.019 && abs(p.y-.102)>.019) discard;

	ALBEDO=vec3(.125,.123,.186);
}
