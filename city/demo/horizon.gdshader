shader_type spatial;
render_mode unshaded, cull_back, fog_disabled;
global uniform float city_look;
uniform vec2 edge;
varying vec3 world;

void vertex() {
	world = VERTEX;
}

// The horizon is a single unlit batch. Resolve only details large enough
// to read at this scale. Non-wall surfaces have UV.y = 0.
float band(float d, float aa) {
	return 1. - smoothstep(-aa, aa, d);
}

vec3 elevation(vec3 wall, vec2 uv, float floors, float style, float aa) {
	vec2 cell = fract(uv);
	float x = abs(cell.x - .5);
	float y = cell.y;
	float seed = fract(dot(floor(uv), vec2(.357, .621)) + wall.g * 23.);
	float light = max(wall.r, wall.b);
	vec3 trim = mix(wall, vec3(1.,.945,.84) * (light+.17), .84);
	vec3 shade = wall * vec3(.63,.65,.76);
	vec3 ink = vec3(.161,.168,.218);
	bool base = uv.y < 1.;
	bool ornate = style == 1.;
	bool shop = base && style == 2.;
	bool door = base && mod(floor(uv.x),6.) == 1.;
	vec3 c = wall;
	if (base) {
		c = mix(c, vec3(.48,.393,.365), .42);
		float groove = abs(fract(y*8.)-.5) / 8.;
		c *= 1. - .19 * band(groove-.006,aa);
		c = mix(c, shade, band(uv.y-.15,aa));
	} else if (ornate) {
		c = mix(c, trim, band(.448-x,aa));
	}

	float w = shop ? .35 : (ornate ? .236 : .20);
	float sill = door ? .09 : (shop ? .14 : .195);
	float head = .78;
	if (base || (ornate && uv.y < 2.)) {
		head = .625 + sqrt(max(.0,w*w-x*x)) * (shop ? .54 : .87);
	}
	float d = max(x-w,max(y-head,sill-y));
	c = mix(c, shade, band(d-.063,aa));
	c = mix(c, trim, band(d-.047,aa));
	c = mix(c, ink, band(d-.008,aa));
	vec3 glass = mix(vec3(.157,.17,.247),vec3(.385,.46,.566), .25*seed + .62*y);
	if (seed>.92 && !base) glass = mix(glass,vec3(.79,.66,.46),.56);
	float muntin = min(x,abs(y-.586));
	if (shop) muntin = min(muntin,abs(x-.18));
	glass = mix(glass,base ? ink : trim*.75,band(muntin-.012,aa));
	if (door && y < .58) glass = vec3(.26,.196,.18);
	c = mix(c,glass,band(d+.019,aa));

	if (!base) {
		float hood = style==0. && uv.y<2. ? .925-x*.29 : .845;
		float detail = min(abs(y-.166), abs(y-hood));
		c = mix(c,shade,band(max(detail-.039,x-w-.083),aa));
		c = mix(c,trim,band(max(min(abs(y-.18),abs(y-hood-.014))-.025,x-w-.09),aa));
	}
	float cornice = floors-uv.y;
	float course = min(abs(uv.y-1.), cornice*.5);
	c = mix(c,shade,band(course-.071,aa));
	c = mix(c,trim,band(course-.035,aa));
	return c * (.79+.21*smoothstep(0.,1.5,uv.y));
}

void fragment() {
	float mist = length(max(abs(world.xz)-edge,vec2(0.)));
	vec3 c = COLOR.rgb;
	vec2 uv = vec2(UV.x, world.y/3.8);
	float aa = max(.001, .6*length(fwidth(uv)));
	if (UV.y > .5 && aa < .32) {
		vec2 p = abs(fract(uv)-.5);
		vec3 far_wall = c*(1.-.44*band(max(p.x-.215,p.y-.266),aa));
		if (aa < .11 && mist < 180.) {
			float fade = max(smoothstep(.044,.11,aa),smoothstep(100.,180.,mist));
			c = mix(elevation(c,uv,mod(UV.y,16.),floor(UV.y/16.),aa),far_wall,fade);
		} else {
			c = mix(far_wall,c,smoothstep(.16,.32,aa));
		}
	}
	// Use the same colour at the horizon as the base of the sky dome.
	float distance_m = length(VERTEX);
	vec3 sky = vec3(.946,.817,.763);
	if (city_look>1.5) {
		sky=mix(sky*vec3(1.,.865,.88),vec3(1.,.625,.436),.53);
		c*=vec3(1.05,.86,.81);
	} else if (city_look>.5) {
		c*=vec3(.896,.947,1.);
	}
	float air = 1.-exp(-.00245*distance_m);
	c = mix(c,mix(vec3(.71,.74,.85),sky,.41),air);
	ALBEDO = mix(c,sky,max(smoothstep(82.,354.,mist),smoothstep(270.,518.,distance_m)));
}
