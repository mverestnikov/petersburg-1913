shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
#include "res://district/paint.gdshaderinc"

uniform sampler2D detail : repeat_enable, filter_linear_mipmap;
uniform int finish = 0;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
}

void fragment() {
	vec3 base = COLOR.rgb;
	vec3 normal = mat3(INV_VIEW_MATRIX)*NORMAL;
	if (finish == 1) {
		// Transverse planks. Separate grain across the seams and seat the
		// fasteners over the four longitudinal stringers.
		float plank = world.x * 4.;
		float id = floor(plank);
		float grain = fract(id*.618);
		float edge = .5-abs(fract(plank)-.5);
		float aa = max(fwidth(plank),.001);
		vec2 uv = world.zx*vec2(.45,.83);
		vec3 oak = textureGrad(detail,uv+vec2(grain,fract(id*.37)),dFdx(uv),dFdy(uv)).rgb;
		float crack = (1.-smoothstep(.0,.042+aa*.62,edge))/(1.+aa*7.);
		float nail = length(vec2(abs(fract(plank)-.5)*.25,mod(world.z-26.,1.2)-.6));
		float stud = 1.-smoothstep(.010,.019+aa*.11,nail);
		base *= 1.+(oak.b-.64)*1.5;
		base *= 1.+(.16*(grain-.5)-.78*crack-.46*stud)*(1.-smoothstep(.16,.68,aa));
		base *= 1.-.17*smoothstep(1.59,2.2,abs(world.z-26.));
		NORMAL = normalize(NORMAL+.34*(mat3(VIEW_MATRIX)*vec3(oak.g-.5,0.,oak.r-.5)));
	} else if (finish == 2) {
		vec2 uv = abs(normal.y)>.6 ? world.xz : vec2(world.z+world.x,world.y);
		vec2 cell = uv/vec2(1.45,.68);
		vec2 delta = fwidth(cell);
		cell.x += .5*mod(floor(cell.y),2.);
		vec2 edge = .5-abs(fract(cell)-.5);
		vec2 joint = smoothstep(vec2(.0),vec2(.011,.02)+delta*.45,edge);
		base *= (.75+.25*min(joint.x,joint.y))*(1.+(texture(detail,uv*.45).b-.64)*.86);
		base *= .68+.32*smoothstep(.15,.83,world.y);
	}
	ALBEDO = pigment(base);
	EMISSION = skylight(ALBEDO,normal.y);
}
