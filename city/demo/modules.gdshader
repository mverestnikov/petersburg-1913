shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
uniform sampler2D atlas : filter_linear_mipmap, repeat_disable;

void fragment() {
	vec3 c = COLOR.rgb;
	if(COLOR.a<.8) c=texture(atlas,UV).rgb;
	ALBEDO=c;
	EMISSION=c*vec3(.491,.536,.659)+vec3(.037,.029,.052);
}

void light() {
	float n=dot(NORMAL,LIGHT);
	float band=.224*smoothstep(.02,.16,n)+.139*smoothstep(.3,.66,n);
	DIFFUSE_LIGHT+=ATTENUATION*band*vec3(1.,.876,.646);
}
