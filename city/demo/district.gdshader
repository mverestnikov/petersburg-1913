shader_type spatial;
render_mode cull_disabled;

float hash(vec2 p) {
	return fract(sin(dot(p,vec2(12.9898,78.233)))*4375.1);
}

void fragment() {
	vec3 c = COLOR.rgb;
	int kind = int(round(COLOR.a*255.));
	if (kind == 3) {
		vec2 f = fract(UV);
		vec2 p = abs(f-.5);
		float noise = hash(floor(UV));
		vec3 trim = vec3(.99,.93,.8);
		if (UV.y<1.) {
			c *= .89;
			if(fract(UV.y*10.)<.075) c *= .72;
		}
		if (f.y>.91) c = f.y<.94 ? c*.58 : trim;
		if (p.x<.29 && p.y<.355) c *= .59;
		if (p.x<.27 && p.y<.34) c = trim;
		if (p.x<.21 && p.y<.29) {
			c = mix(vec3(.12,.19,.23),vec3(.52,.63,.7),noise*.42+f.y*.42);
			if(noise>.92) c = vec3(.98,.75,.45);
			if(p.x<.016 || abs(f.y-.61)<.015) c = vec3(.83,.77,.65);
		}
		if (p.x<.32 && abs(f.y-.84)<.026) c = trim;
		if (p.x<.31 && abs(f.y-.16)<.023) c = trim;
		if (UV.y<1. && mod(floor(UV.x),5.)==1. && p.x<.32 && f.y<.81) {
			c = vec3(.32,.20,.14);
			if (p.x<.27 && p.x>.025 && f.y>.29 && f.y<.75) c = vec3(.16,.25,.29);
			if (p.x<.065 && abs(f.y-.34)<.025) c = vec3(.89,.71,.37);
		}
	} else if (kind == 1) {
		vec2 uv = UV * (c.r<.55 ? vec2(2.7,4.9) : vec2(.86,1.33));
		uv.x += mod(floor(uv.y),2.)*.5;
		vec2 edge = abs(fract(uv)-.5);
		c *= .91+.16*hash(floor(uv))-.18*smoothstep(.43,.5,max(edge.x,edge.y));
	} else if (kind == 2) {
		c += .055*sin(UV.y*8.+sin(UV.x*2.+TIME)+TIME);
	}
	ALBEDO = c * .91;
	ROUGHNESS = kind==2 ? .18 : .86;
}
