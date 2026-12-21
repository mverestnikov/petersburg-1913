shader_type spatial;
render_mode unshaded, depth_draw_always, shadows_disabled;

// This pass runs only on the animated walker. Never punch holes in the city.
uniform sampler2D scene_depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D foreground : hint_screen_texture, repeat_disable, filter_nearest;
uniform vec3 feet;
// Low bridge rails should occlude shoes naturally.
uniform float min_height = .03;
uniform sampler2D weave : source_color, filter_linear_mipmap, repeat_disable;
void fragment() {
	float depth = textureLod(scene_depth, SCREEN_UV, 0.).r;
	// Compatibility uses OpenGL clip coordinates, including reversed Z.
	vec4 point = INV_PROJECTION_MATRIX * vec4(vec3(SCREEN_UV, depth)*2.-1., 1.);
	vec3 front = point.xyz / point.w;
	float gap = front.z - VERTEX.z;
	if (gap <= .025) discard;
	// The opaque walker also writes depth. Ignore his near side when drawing
	// the far arm or legs, and reject the pavement in contact with his shoes.
	vec3 local = (INV_VIEW_MATRIX * vec4(front,1.)).xyz - feet;
	if (local.y < min_height) discard;
	float outside = max(length(local.xz)-.51, local.y-1.82);
	if (outside <= 0.) discard;
	// Keep the actual colours and modelling of the suit. Use the same
	// foreground sample for all layers, so overlapping limbs never add up.
	vec3 blocker = textureLod(foreground, SCREEN_UV, 0.).rgb;
	float light = .81 + .19*max(0.,dot(NORMAL,normalize(vec3(-.4,.8,.5))));
	vec3 fabric = COLOR.rgb*texture(weave,UV).rgb*light + vec3(.034,.031,.039);
	float visible = .78*smoothstep(0.,.22,outside)*smoothstep(.025,.25,gap);
	ALBEDO = mix(blocker, fabric, visible);
	ALPHA = 1.;
	// Reserve a near slice of reversed Z in the transparent pass, keeping
	// the original depth ordering of hat, lapels and moving limbs.
	DEPTH = .80 + .19*FRAGCOORD.z;
}
