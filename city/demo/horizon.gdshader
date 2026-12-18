shader_type spatial;
render_mode unshaded,cull_back,fog_disabled;
uniform vec2 edge;
varying vec2 position;
void vertex(){
	position=VERTEX.xz;
}
void fragment(){
	float mist=length(max(abs(position)-edge,vec2(0.)));
	vec3 c=COLOR.rgb;
	vec2 p=abs(fract(UV)-.5);
	float panes=step(p.x,.21)*step(p.y,.27);
	c*=1.-panes*.5*(1.-smoothstep(.24,1.,length(fwidth(UV))));
	float air=1.-exp(-.00145*length(VERTEX));
	c=mix(c,vec3(.83,.77,.78),air);
	ALBEDO=mix(c,vec3(.946,.817,.763),smoothstep(215.,503.,mist));
}
