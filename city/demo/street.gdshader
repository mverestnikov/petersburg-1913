shader_type spatial;
render_mode cull_disabled,ambient_light_disabled,specular_disabled;
uniform sampler2D bed : filter_linear_mipmap,repeat_enable;
uniform sampler2D posters : filter_linear_mipmap,repeat_disable;
uniform sampler2D masonry : filter_linear_mipmap,repeat_enable;
varying vec3 world;
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
#include "res://occlusion.gdshaderinc"
void fragment(){
	if (PROJECTION_MATRIX[3].w < .5 && veil(VERTEX,INV_VIEW_MATRIX,FRAGCOORD.xy)) discard;
	vec3 c=COLOR.rgb;
	if(COLOR.a<.67){
		c+=vec3(.21)*step(.57,fract(UV.x*10.));
	} else if(COLOR.a<.75){
		c=texture(bed,UV).rgb;
	} else if(COLOR.a<.81){
		c=texture(posters,UV).rgb;
	} else if(COLOR.a<.92){
		c*=.13+1.24*texture(masonry,vec2(world.x+world.z,world.y)/vec2(1.68,1.28)).b;
	} else if(c.g>c.b*1.35 && c.r<c.g*1.18){
		float leaf=texture(bed,(world.xz+world.y*vec2(.78,-.56))*.22).a;
		c*=mix(.7,1.28,smoothstep(.39,.66,leaf));
		if(abs(dot(NORMAL,VIEW))<.24) c*=.58;
	}
	ALBEDO=c;
	EMISSION=c*vec3(.447,.485,.613)+vec3(.037,.029,.052);
}
void light(){
	float n=dot(NORMAL,LIGHT);
	DIFFUSE_LIGHT+=ATTENUATION*(.224*smoothstep(.02,.16,n)+.139*smoothstep(.3,.66,n))*vec3(1.,.876,.646);
}
