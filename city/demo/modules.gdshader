shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
uniform sampler2D atlas : filter_linear_mipmap, repeat_disable;

#include "res://finish.gdshaderinc"

#include "res://occlusion.gdshaderinc"
void fragment() {
	if (PROJECTION_MATRIX[3].w < .5 && veil(VERTEX,INV_VIEW_MATRIX,FRAGCOORD.xy)) discard;
	vec3 c = COLOR.rgb;
	if(COLOR.a<.8) {
		c=texture(atlas,UV).rgb;
		vec2 local=fract(UV*vec2(4.,6.));
		float tile=floor(UV.y*6.)*4.+floor(UV.x*4.);
		if (tile<6. || tile>=20. || (tile>=9. && tile<12.)) {
			// A directional sky band travels over cool glass, leaving warm muntins opaque.
			vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
			float blue=smoothstep(.02,.105,c.b-c.r);
			float band=abs(ray.y+.23*ray.x+.14*local.x+.27*local.y-.32);
			float glint=1.-smoothstep(.009,.046,band);
			float edge=min(local.x,1.-local.x);
			float recess=smoothstep(0.,.11,edge)*smoothstep(.01,.17,local.y);
			c*=.79+.21*recess;
			c+=blue*vec3(.138,.18,.218)*(.8*glint+.51*pow(max(0.,1.-abs(dot(NORMAL,VIEW))),2.));
		}
	} else if(COLOR.a<.85) {
		c=standing_seam(c);
	} else if(COLOR.a<.9) {
		float brick=texture(masonry,elevation()/vec2(1.68,1.28)).b;
		c*=.13+1.24*brick;
	} else if(COLOR.a<.95) {
		float ashlar=texture(masonry,elevation()/vec2(4.5,3.76)).g;
		c*=.23+1.06*ashlar-.14*(1.-smoothstep(.0,.85,world.y));
	} else {
		c=render_coat(c);
		c*=.87+.13*smoothstep(-.75,.04,axis.y);
	}
	ALBEDO=c;
	EMISSION=c*vec3(.429,.478,.598)+vec3(.037,.029,.052);
}

void light() {
	float n=dot(NORMAL,LIGHT);
	float band=.224*smoothstep(.02,.16,n)+.139*smoothstep(.3,.66,n);
	DIFFUSE_LIGHT+=ATTENUATION*band*vec3(1.,.876,.646);
}
