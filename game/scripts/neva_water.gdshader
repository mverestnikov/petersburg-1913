shader_type spatial;
render_mode unshaded, depth_draw_never, fog_disabled;
global uniform float city_look;
uniform sampler2D reflection : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D depth_map : hint_depth_texture, filter_nearest, repeat_disable;
varying vec2 river;

void vertex() {
	river = (MODEL_MATRIX*vec4(VERTEX,1.)).xz;
}

void fragment() {
	vec2 p = river + .09*sin(river.yx*1.8);
	float t = TIME*1.4;
	float long_wave = sin(p.y*2.7-t+p.x*.45)+sin(p.x*3.1+t*.48);
	float cap = sin(p.y*12.7-t*1.9+long_wave*1.7)+sin(p.x*7.9+p.y*4.2-t+long_wave);
	float wave = long_wave*.44 + cap*.56;
	float up = max(.0,(mat3(INV_VIEW_MATRIX)*VIEW).y);
	vec2 wobble = vec2(.0038*cap,.012*wave)*smoothstep(.0,.07,up);
	// Reverse Z. Don't pull nearby rails or people into the reflection.
	vec2 uv = SCREEN_UV+wobble;
	if (textureLod(depth_map,uv,0.).r>FRAGCOORD.z) uv = SCREEN_UV;
	vec3 reflected = textureLod(reflection,uv,0.).rgb;
	float sunset = step(1.5,city_look);
	vec3 deep = mix(vec3(.167,.346,.409),vec3(.275,.295,.397),sunset);
	vec3 water = deep + vec3(.083,.121,.133)*(1.-up) + .027*wave;
	float distance_fade = 1.-smoothstep(70.,240.,length(VERTEX));
	float gleam = smoothstep(1.53,1.95,cap)*smoothstep(.4,1.3,long_wave);
	water = mix(water,reflected,.13+.37*pow(1.-up,3.));
	water += vec3(.36,.33,.28)*gleam*distance_fade;
	water += vec3(.108,.142,.145)*smoothstep(1.75,1.93,sin(p.x*.62+long_wave*.53)+sin(p.y*6.8+wave*.52-t))*distance_fade;
	ALBEDO = mix(water,vec3(.81,.758,.744),smoothstep(160.,890.,length(VERTEX)));
	ALPHA = 1.;
}
