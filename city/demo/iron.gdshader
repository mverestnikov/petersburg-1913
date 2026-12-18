shader_type spatial;
render_mode unshaded, cull_disabled;

// Keep cutouts out of the opaque shader so the rest can use early depth tests.
#include "res://occlusion.gdshaderinc"
void fragment() {
	if (PROJECTION_MATRIX[3].w < .5 && veil(VERTEX,INV_VIEW_MATRIX,FRAGCOORD.xy)) discard;
	vec2 p=abs(fract(UV)-.5);
	float rod=abs(fract(UV.x*10.)-.5);
	float ring=abs(length(vec2((fract(UV.x*5.)-.5)*.43,UV.y-.74))-.119);
	float spindle=abs(rod-.32*max(0.,1.-abs(UV.y-.56)*5.));
	if(spindle>.038 && p.x<.472 && p.y<.46 && rod<.421 && ring>.019 && abs(p.y-.102)>.019) discard;

	ALBEDO=mix(vec3(.139,.15,.166),vec3(.36,.31,.23),smoothstep(.45,.5,p.y));
}
