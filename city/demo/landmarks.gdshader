shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
varying vec3 world;
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	vec3 c=COLOR.rgb;
	if(c.b>c.r*1.19 && c.g>c.r*1.16 && c.r<.15) c=mix(c,vec3(.27,.42,.43),.64);
	// Blue panes reflect a simplified opposite roof line and a pale sky.
	if(c.b>c.r*1.27 && c.b>c.g*1.09){
		vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
		float roof=.19+.065*sin(floor(15.*atan(ray.x,ray.z))*7.);
		float sky=smoothstep(roof-.016,roof+.016,ray.y);
		c=mix(c*.68,c*1.28+vec3(.087,.081,.075),sky);
		c+=.15*pow(1.-abs(dot(NORMAL,VIEW)),3.);
	}
	float grain=sin(world.y*3.+sin(world.x*3.1+world.z))*sin(world.z*4.32+world.x);
	c*=1.+grain*.025;
	EMISSION=c*vec3(.447,.485,.613)+vec3(.037,.029,.052);
	ALBEDO=c;
}
void light(){
	float n=dot(NORMAL,LIGHT);
	float band=.224*smoothstep(.02,.16,n)+.139*smoothstep(.3,.66,n);
	DIFFUSE_LIGHT+=ATTENUATION*band*vec3(1.,.876,.646);
}
