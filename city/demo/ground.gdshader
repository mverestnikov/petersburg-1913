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

#include "res://paint.gdshaderinc"

void fragment() {
	int kind = int(round(COLOR.a * 255.));
	float wear = texture(bed, world * .057).a - .55;
	float tone;
	vec3 tint = vec3(1.);
	if (kind == 11) {
		// Stretch the leaf mask along two different axes for little strokes of
		// bent grass. Let the mip chain merge them into patches from overhead.
		vec2 comb = vec2(.86*world.x + .51*world.y, .86*world.y - .51*world.x);
		float blades = texture(bed, comb * vec2(.65, 1.94)).a - .55;
		float tufts = texture(bed, world * vec2(.56, .28)).a - .55;
		float meadow = wear + .6*tufts;
		tone = .854 + .128*meadow + .245*blades;
		tint += meadow * vec3(.115, .052, -.108);
		// UV.x is the distance from the trimmed edge in metres. Break up
		// the margin with worn ochre earth and a narrow shadow at the cut.
		float lip = UV.x + .048*tufts + .081*blades;
		float dust = 1. - smoothstep(.015, .18, lip);
		tint = mix(tint, vec3(1.13, .85, .89), dust);
		tone *= .68 + .32*smoothstep(-.012, .066, lip);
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
		// Fine chips and larger patches of compacted screenings.
		vec4 grit = texture(paving, UV * 1.62);
		float dust = texture(bed, world * .214).a - .55;
		tone = .816 + .51*(grit.a-.75) + .23*(grit.r-.75) + .041*dust;
		tint += vec3(.036, .01, -.075) * dust;
	} else if (kind == 1) {
		float flag = texture(paving, UV / vec2(6.,4.)).b;
		tone = flag - .077*(1. - smoothstep(.48, .71, flag));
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
	ALBEDO = pigment(c);
	EMISSION = skylight(ALBEDO,up);
}
