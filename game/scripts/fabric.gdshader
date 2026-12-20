shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
uniform sampler2D fabric : source_color, filter_linear_mipmap, repeat_disable;
#define PORTRAIT
#include "res://district/paint.gdshaderinc"

void fragment() {
	vec3 cloth = pigment(COLOR.rgb*texture(fabric,UV,-.45).rgb);
	float up = (mat3(INV_VIEW_MATRIX)*NORMAL).y;
	// Thin cool return on the turned edges of sleeves and the hat.
	float rim = smoothstep(.54,.91,1.-abs(dot(NORMAL,VIEW)))*smoothstep(-.7,.32,up);
	ALBEDO = cloth;
	EMISSION = skylight(cloth,up) + vec3(.034,.033,.039) + rim*vec3(.075,.082,.084);
}
