shader_type sky;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx)*.1031);
	q += dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}

float noise(vec2 p) {
	vec2 f = fract(p);
	f = f*f*(3.-2.*f);
	vec2 i = floor(p);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),
		mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}

void sky() {
	float h = max(EYEDIR.y,0.);
	vec2 uv = EYEDIR.xz/(h+.16);
	float clouds = noise(uv*3.)*.55 + noise(uv*7.)*.3 + noise(uv*18.)*.15;
	vec3 air = mix(vec3(.86,.59,.53),vec3(.21,.29,.49),smoothstep(0.,.48,h));
	COLOR = mix(air,vec3(.35,.34,.45),smoothstep(.36,.79,clouds)*.76);
}
