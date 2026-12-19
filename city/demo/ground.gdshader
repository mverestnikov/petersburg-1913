shader_type spatial;
render_mode cull_back, ambient_light_disabled, specular_disabled;
uniform sampler2D paving : filter_linear_mipmap,repeat_enable;
uniform sampler2D bed : filter_linear_mipmap,repeat_enable;
varying vec2 p;
void vertex(){
	p=mat2(vec2(.971,-.239),vec2(.239,.971))*VERTEX.xz;
}
void fragment(){
	int kind=int(round(COLOR.a*255.));
	vec4 blocks=texture(paving,p*(kind==13 ? .40 : .25));
	float tone=kind==1 ? blocks.b : (kind==12 ? blocks.g : (kind==13 ? blocks.a : blocks.r));
	float wear=texture(bed,p*.153).a;
	if(kind==15) tone=.59+.11*wear+.28*texture(paving,p*1.65).r+.09*texture(paving,p*.61).b;
	else tone*=.89+.21*wear;
	if(kind==11) tone=.765+.13*texture(bed,p*.051).a+.095*texture(bed,p*.31).a;
	vec3 c=COLOR.rgb*(tone*1.14);
	EMISSION=c*vec3(.447,.485,.613)+vec3(.037,.029,.052);
	ALBEDO=c;
}
void light(){
	float n=dot(NORMAL,LIGHT);
	DIFFUSE_LIGHT+=ATTENUATION*(.224*smoothstep(.02,.16,n)+.139*smoothstep(.3,.66,n))*vec3(1.,.876,.646);
}
