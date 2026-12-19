#ifdef FADED_PROP
uniform sampler2D backdrop : hint_screen_texture, filter_nearest, repeat_disable;
uniform float opacity;
#else
varying flat float replaced;
#endif
uniform sampler2D foliage : filter_linear_mipmap,repeat_disable;
uniform sampler2D posters : filter_linear_mipmap,repeat_disable;
uniform sampler2D masonry : filter_linear_mipmap,repeat_enable;
varying vec3 world;
void vertex(){
#ifndef FADED_PROP
	replaced = INSTANCE_CUSTOM.x;
#endif
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
#ifndef FADED_PROP
	// The original instance still casts its shadow during the fade.
	if (replaced > .5 && PROJECTION_MATRIX[3].w < .5) discard;
#endif
	vec3 c=COLOR.rgb;
	if(COLOR.a<.55){
		vec4 spray=texture(foliage,UV);
		if(spray.a<.34) discard;
		c*=spray.rgb;
		if(UV.y>.5) c*=1.24;
	} else if(COLOR.a<.67){
		c+=vec3(.21)*step(.57,fract(UV.x*10.));
	} else if(COLOR.a<.81){
		c=texture(posters,UV).rgb;
	} else if(COLOR.a<.92){
		c*=.13+1.24*texture(masonry,vec2(world.x+world.z,world.y)/vec2(1.68,1.28)).b;
	}
	ALBEDO=c;
	EMISSION=c*vec3(.447,.485,.613)+vec3(.037,.029,.052);
#ifdef FADED_PROP
	// Every overlapping spray samples the same opaque scene. Opacity must
	// not build up where many leaves overlap in a single tree.
	ALBEDO *= opacity;
	EMISSION = mix(textureLod(backdrop,SCREEN_UV,0.).rgb, EMISSION, opacity);
	ALPHA = 1.;
#endif
}
void light(){
	float n=dot(NORMAL,LIGHT);
	DIFFUSE_LIGHT+=ATTENUATION*(.224*smoothstep(.02,.16,n)+.139*smoothstep(.3,.66,n))*vec3(1.,.876,.646);
}
