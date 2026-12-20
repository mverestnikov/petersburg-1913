shader_type sky;
global uniform float city_look;

float rand(vec2 p) {
	return fract(sin(dot(p,vec2(34.1,13.7)))*4371.65);
}

// Place cloud banks on constant elevation bands so the silhouettes stay
// horizontal even above a very wide camera. Each band wraps around the sky.
vec3 layer(vec3 base, vec2 uv, float count, float seed) {
	float x = uv.x * count + seed;
	float id = mod(floor(x),count);
	float n = rand(vec2(id,seed));
	vec2 p = vec2(fract(x)-.5,uv.y+.19*(n-.5));
	// One tapered silhouette per cloud, with scallops on the upper edge.
	float width=.232+.18*rand(vec2(seed,id+3.));
	float q=p.x/width;
	float bulge=sqrt(max(0.,1.-q*q));
	float drift=.009*sin(q*5.+n*9.)+.004*cos(q*12.+n);
	float profile=.047+.015*sin(q*8.+n*18.)+.005*sin(q*19.+n*4.)+.003*cos(q*42.);
	float v=p.y-drift-p.x*(rand(vec2(id,3.))*.28-.13);
	float d=max(abs(p.x)-width,max(v-bulge*profile,-v-bulge*.028));
	vec3 cloud = mix(vec3(.976,.859,.785),vec3(.817,.73,.756),smoothstep(.006,.044,-v));
	cloud=mix(cloud,vec3(.48,.42,.51),smoothstep(-.006,.002,d));
	return mix(base,cloud,(1.-smoothstep(.0,.006,d))*step(.28,n));
}

void sky() {
	float h = EYEDIR.y;
	vec3 c = mix(vec3(.946,.817,.763),vec3(.30,.46,.66),smoothstep(0.,.94,pow(max(h,.0),.61)));
	if (h<0.) c=vec3(.946,.817,.763);
	float az=atan(EYEDIR.z,EYEDIR.x)/6.2831853;
	if(h>.012 && h<.20) c=layer(c,vec2(az,(h-.105)*4.5),17.,8.4);
	if(h>.12 && h<.49) c=layer(c,vec2(az,(h-.314)*2.1),10.,2.8);
	if(h>.4 && h<.89) c=layer(c,vec2(az,(h-.63)*1.6),7.,4.7);
	if(city_look>1.5) {
		c = mix(c*vec3(1.,.865,.88),vec3(1.,.625,.436),.53*(1.-smoothstep(.0,.32,h)));
	} else if(city_look>.5) {
		c = mix(c,vec3(.424,.648,.802),.40*(1.-smoothstep(.73,.85,c.r)));
	}
	COLOR=c;
}
