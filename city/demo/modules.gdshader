shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
uniform sampler2D atlas : filter_linear_mipmap_anisotropic, repeat_disable;

#include "res://finish.gdshaderinc"

#include "res://paint.gdshaderinc"

void fragment() {
	vec3 c = COLOR.rgb;
	if(COLOR.a<.8) {
		vec2 local=fract(UV*vec2(4.,6.));
		float tile=floor(UV.y*6.)*4.+floor(UV.x*4.);
		// Signboards are wide, but stored in square cells. Preserve the thin
		// lettering at oblique angles without aliasing the distant glazing.
		c=texture(atlas,UV,(tile>=12. && tile<20.) ? -1.05 : -.42).rgb;
		if (tile<6. || tile>=20. || (tile>=8. && tile<12.)) {
			// A directional sky band travels over cool glass, leaving warm muntins opaque.
			vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
			float blue=smoothstep(.02,.105,c.b-c.r);
			float band=abs(ray.y+.23*ray.x+.14*local.x+.27*local.y-.32);
			float glint=1.-smoothstep(.009,.046,band);
			float edge=min(local.x,1.-local.x);
			float recess=smoothstep(0.,.11,edge)*smoothstep(.01,.17,local.y);
			// Subtle opposing edge light on the deep reveal. Keep the signs flat.
			c*=.68+.32*recess;
			c+=vec3(.055,.042,.026)*smoothstep(.939,.978,local.x)*local.y;
			c*=1.-.10*blue*smoothstep(.57,.98,local.y);
			c+=blue*vec3(.138,.18,.218)*(.8*glint+.51*pow(max(0.,1.-abs(dot(NORMAL,VIEW))),2.));
		}
	} else if(COLOR.a<.85) {
		c=standing_seam(c);
	} else if(COLOR.a<.9) {
		float brick=texture(masonry,elevation()/vec2(1.68,1.28)).b;
		c*=.13+1.24*brick;
	} else if(COLOR.a<.95) {
		float ashlar=texture(masonry,elevation()/vec2(4.5,3.76)).g;
		float foot = 1.-smoothstep(.03,1.06,world.y);
		float grime = 1.-smoothstep(.56,.74,texture(masonry,elevation()/vec2(2.7,7.)).r);
		c*=.15+1.14*ashlar-.12*foot-.11*grime*(.24+foot);
	} else {
		c=render_coat(c);
		c*=.87+.13*smoothstep(-.75,.04,axis.y);
	}
	ALBEDO=pigment(c);
	EMISSION=skylight(ALBEDO,axis.y);
	// Warm shop lamps, brass leaf and the bright sky behind the glass.
	if (COLOR.a<.8) {
		float gold = smoothstep(.45,.88,c.r)*smoothstep(.07,.22,c.r-c.b);
		EMISSION += gold*vec3(.17,.115,.045)*(city_look>1.5 ? 1.92 : .77);
	}
}
