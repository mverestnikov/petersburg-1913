shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
#include "res://district/paint.gdshaderinc"

uniform sampler2D detail : repeat_enable, filter_linear_mipmap;
uniform int finish = 0;
varying vec3 deck;

void vertex() {
	deck = VERTEX;
}

void fragment() {
	vec3 base = COLOR.rgb;
	vec3 normal = mat3(INV_VIEW_MATRIX)*NORMAL;
	if (finish == 1) {
		// Transverse planks. Separate grain across the seams and seat the
		// fasteners over the four longitudinal stringers.
		float plank = deck.x * 4.;
		float id = floor(plank);
		float grain = fract(id*.618);
		float edge = .5-abs(fract(plank)-.5);
		float aa = max(fwidth(plank),.001);
		vec2 uv = deck.zx*vec2(.45,.83);
		vec3 oak = textureGrad(detail,uv+vec2(grain,fract(id*.37)),dFdx(uv),dFdy(uv)).rgb;
		float crack = (1.-smoothstep(.0,.042+aa*.62,edge))/(1.+aa*7.);
		float nail = length(vec2(abs(fract(plank)-.5)*.25,mod(deck.z-26.,1.2)-.6));
		float stud = 1.-smoothstep(.010,.019+aa*.11,nail);
		base *= 1.+(oak.b-.64)*1.5;
		base *= 1.+(.16*(grain-.5)-.78*crack-.46*stud)*(1.-smoothstep(.16,.68,aa));
		base *= 1.-.17*smoothstep(1.59,2.2,abs(deck.z-26.));
		NORMAL = normalize(NORMAL+.34*(mat3(VIEW_MATRIX)*vec3(oak.g-.5,0.,oak.r-.5)));
	}
	ALBEDO = pigment(base);
	EMISSION = skylight(ALBEDO,normal.y);
}
