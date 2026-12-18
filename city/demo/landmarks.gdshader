shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
varying vec3 world;
uniform bool cathedral=false;
varying vec3 local;
void vertex(){
	local=VERTEX;
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
#include "res://occlusion.gdshaderinc"
void fragment(){
	if (PROJECTION_MATRIX[3].w < .5 && veil(VERTEX,INV_VIEW_MATRIX,FRAGCOORD.xy)) discard;
	vec3 c=COLOR.rgb;
	if(cathedral){
		// Verdigris on the roof sheets, lighter raised ribs, warm limestone below.
		if(world.y>48.2 && world.y<65.6 && c.g>c.r){
			c=vec3(.145,.327,.321)+c*.63;
		}else if(c.r>c.b && world.y<48.2){
			c=mix(c,vec3(.95,.845,.676),.23);
		}
		if(world.y<1.04 && NORMAL.y>-.99 && abs(local.x)<21. && local.z>24.) {
			vec2 joint=abs(fract(local.xz*vec2(.53,1.25)+vec2(.5*mod(floor(local.z*1.25),2.),0.))-.5);
			c*=1.-.25*smoothstep(.467,.5,max(joint.x,joint.y));
		}
		c*=.77+.23*smoothstep(.15,2.4,world.y);
		if(world.y<14. && world.y>11.8) c*=1.-.2*smoothstep(11.8,14.,world.y);
	}
	// Blue panes reflect a simplified opposite roof line and a pale sky.
	if(!cathedral && c.b>c.r*1.27 && c.b>c.g*1.09){
		vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
		float roof=.19+.065*sin(floor(15.*atan(ray.x,ray.z))*7.);
		float sky=smoothstep(roof-.016,roof+.016,ray.y);
		c=mix(c*.72,c*1.08+vec3(.074,.071,.062),sky);
		if(world.y<8.5){
			float strip=smoothstep(.14,.16,fract(local.x*.36+local.z*.31-world.y*.13));
			c+=vec3(.12,.087,.038)*(1.-strip)*.54;
		}
		c+=.15*pow(1.-abs(dot(NORMAL,VIEW)),3.);
	}
	float grain=sin(world.y*3.+sin(world.x*3.1+world.z))*sin(world.z*4.32+world.x);
	c*=1.+grain*.025;
	EMISSION=c*vec3(.447,.485,.613)+vec3(.037,.029,.052);
	if(cathedral) EMISSION+=c*vec3(.133,.112,.075);
	if(!cathedral && c.r>.92 && c.b<.57) EMISSION+=vec3(.34,.20,.06);
	ALBEDO=c;
}
void light(){
	float n=dot(NORMAL,LIGHT);
	float band=.224*smoothstep(.02,.16,n)+.139*smoothstep(.3,.66,n);
	DIFFUSE_LIGHT+=ATTENUATION*band*vec3(1.,.876,.646);
}
