shader_type spatial;
render_mode cull_back, ambient_light_disabled, specular_disabled;
uniform sampler2D paving : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bed : filter_linear_mipmap, repeat_enable;
uniform sampler2D contact : filter_linear_mipmap, repeat_disable;
uniform vec2 contact_scale;
varying vec2 world;
varying float up;

void vertex() {
	world = VERTEX.xz;
	up = NORMAL.y;
}

// A narrow worn joint. Fade the line before it becomes subpixel.
float joint(float x, float pitch, float width) {
	float px = max(.0001, fwidth(x));
	float d = abs(fract(x / pitch + .5) - .5) * pitch;
	return (1. - smoothstep(width, width + px, d)) * width / (width + .36 * px);
}

void fragment() {
	int kind = int(round(COLOR.a * 255.));
	float wear = texture(bed, world * .057).a - .55;
	float tone;
	vec3 tint = vec3(1.);
	if (kind == 11) {
		tone = .765 + .13 * texture(bed, world * .051).a + .095 * texture(bed, world * .31).a;
	} else if (kind == 13) {
		// Cap and front of the same granite block share a running joint.
		float stone = texture(paving, UV * vec2(.73, 1.5)).a;
		tone = .85 + .25 * (stone - .75) - .34 * joint(UV.x, 1.18, .008);
		if (up > .5) {
			tone += .14 * (1.-smoothstep(.0,.023,UV.y)) - .19 * smoothstep(.203,.215,UV.y);
		} else {
			tone *= .64 + .36 * smoothstep(.0,.116,UV.y);
		}
	} else if (kind == 14) {
		// Two courses along the gutter, with contact shade at the foot of the kerb.
		float stone = texture(paving, UV * vec2(.7,1.1)).r;
		tone = (.58 + .28 * stone - .17 * joint(UV.x + step(.1425, UV.y)*.14,.28,.006)
				- .17 * joint(UV.y, .1425, .006)) * (.51 + .49 * smoothstep(.0,.12,UV.y));
	} else if (kind == 15) {
		vec4 grit = texture(paving, UV * 1.62);
		tone = .84 + .49*(grit.a-.75) + .21*(grit.r-.75);
	} else if (kind == 1) {
		tone = texture(paving, UV / vec2(6.,4.)).b;
	} else if (kind == 12) {
		tone = texture(paving, UV * .25).g;
	} else if (kind == 16) {
		tone = texture(paving, UV / 4.3).a;
	} else {
		tone = texture(paving, UV / vec2(5.58,4.38)).r;
		float granite = texture(bed, UV * .148).a - .55;
		tint += vec3(.087,.016,-.070) * granite;
	}
	vec3 c = tint * COLOR.rgb * (tone * 1.14) * (1. + wear * vec3(.12,.10,.08));
	float shade = texture(contact, world * contact_scale + .5).r;
	c *= 1. - shade * vec3(.425, .404, .357);
	EMISSION = c * vec3(.447,.485,.613) + vec3(.037,.029,.052);
	ALBEDO = c;
}
void light(){
	float n=dot(NORMAL,LIGHT);
	DIFFUSE_LIGHT+=ATTENUATION*(.224*smoothstep(.02,.16,n)+.139*smoothstep(.3,.66,n))*vec3(1.,.876,.646);
}
