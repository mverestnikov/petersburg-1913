shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;

uniform sampler2D shore : filter_linear, repeat_disable;
uniform vec2 extent;
#include "res://finish.gdshaderinc"

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx)*vec3(.1031,.103,.0973));
	q += dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}

float noise(vec2 p) {
	vec2 i=floor(p), f=smoothstep(vec2(0.),vec2(1.),fract(p));
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}

// Three families, with a second, restrained classical variant.
vec3 facade(vec3 wall, int style, vec2 uv) {
	vec2 f=fract(uv);
	float x=abs(f.x-.5), y=f.y;
	bool ground=uv.y<1.;
	bool ornate=style==4;
	bool modern=style==5;
	float seed=hash(floor(uv)+wall.rg*16.);
	vec3 trim=mix(vec3(.881,.803,.743),wall,.39);
	vec3 ink=vec3(.146,.139,.197);
	vec3 c=wall;
	if(ground) {
		c=mix(wall,vec3(.64,.54,.51),.44);
		if (fract(y*9.)<.042) c*=.81;
		if (y<.13) c=vec3(.42,.36,.38);
	}
	if (modern && x>.417) {
		c=x>.47 ? wall*.71 : trim;
		if (abs(y-.88)+abs(x-.445)*2.<.08) c=vec3(.28,.414,.448);
	}
	if (ornate && x>.43) c=trim*.91;
	if (y>.941) c=y<.965 ? wall*.65 : trim;
	float w=ground ? .185 : (modern ? .297 : (style==6 ? .18 : .214));
	bool door=ground && mod(floor(uv.x),5.)==1.;
	float sill=door ? .015 : (ground ? .108 : .202);
	float top=modern ? .818 : .758;
	bool arch= (modern && uv.y<2.) || (ornate && uv.y<2.);
	if(style==6 && !ground) top=.80;
	if(modern && !ground) {
		sill=.115;
		if(uv.y>=2.) top=.867;
	}
	if (arch) top=.61+sqrt(max(0.,w*w-x*x))*(modern ? .81 : .69);
	float edge=max(x-w,max(y-top,sill-y));
	if(edge<.055) c=wall*.62;
	if(edge<.044) c=trim;
	if(ornate && edge<.035 && edge>.022) c=trim*.84;
	if(edge<.012) c=ink;
	if(edge<-.012) {
		vec3 pane=mix(vec3(.17,.206,.30),vec3(.405,.50,.61),.22*seed+.77*y);
		if (seed>.935) pane=mix(pane,vec3(.94,.73,.47),.83);
		if (x>w-.04 || y>top-.04) pane*=.65;
		float crossbar=modern ? .63 : .568;
		if (modern && y>.70 && x>.078 && x<.10) pane=ink;
		if (modern && abs(y-.705)<.015) pane=vec3(.65,.48,.26);
		if (x<.011 || abs(y-crossbar)<.011 || ((ground||modern) && abs(x-w*.59)<.009))
			pane=(ground||modern) ? ink : trim*.71;
		if(arch && y>.611 && abs(x-(y-.61))<.01) pane=ink;
		if(ground && y<.22) pane=ink;
		if(door) {
			if(x>.23 || y<.31 || abs(y-.55)<.02) pane=vec3(.31,.206,.192);
			if(x<.016) pane=ink;
			if(abs(x-.045)<.011 && abs(y-.346)<.047) pane=vec3(.94,.72,.37);
		}
		c=pane;
	}
	if(!ground) {
		float hood=style==3 && uv.y<2. ? .926-x*.38 : .831;
		if(!arch && x<w+.101 && abs(y-hood)<.033) c=y<hood-.009 ? wall*.6 : trim;
		if(ornate && abs(y-.84)<.07 && x<.05) c=trim;
		if(x<w+.087 && abs(y-.16)<.024) c=trim;
		if(modern && abs(y-.08)<.028 && x<w) c=vec3(.32,.44,.47);
		if(modern && uv.y<2. && y<.234 && x<w) {
			float scroll=length(vec2(abs(fract(x*9.)-.5), (y-.155)*8.));
			if(abs(scroll-.38)<.09 || abs(y-.22)<.013 || abs(y-.09)<.013) c=ink;
		}
	}
	return c*(.84+.16*smoothstep(.0,1.3,uv.y));
}

vec3 canal(vec2 uv) {
	float t=TIME*.67;
	vec2 p=uv*vec2(1.13,14.);
	float wave=noise(p+vec2(t,-t))+.53*noise(p*2.03+vec2(-t,1.6*t));
	vec4 bank=texture(shore,uv/extent+.5);
	float d=bank.a;
	vec3 water=mix(vec3(.147,.235,.337),vec3(.295,.495,.607),smoothstep(.0,.59,d+wave*.054));
	float reflected=1.-smoothstep(.21,.62,d+.185*(wave-.74));
	water=mix(water,bank.rgb*.73,reflected*.51);
	water+=.093*(wave-.72)+vec3(.39,.34,.28)*smoothstep(1.23,1.48,wave);
	return water*mix(.52,1.,smoothstep(.0,.16,d));
}

void fragment() {
	vec3 c=COLOR.rgb;
	int kind=int(round(COLOR.a*255.));
	if(kind>=3 && kind<=6) {
		c=facade(render_coat(c),kind,UV);
	} else if(kind==223) {
		c*=.13+1.24*texture(masonry,elevation()/vec2(1.68,1.28)).b;
	} else if(kind==0) {
		c=render_coat(c);
	} else if(kind==1 || kind==7 || kind==9) {
		vec2 uv=UV*(kind==7 ? vec2(5.2,8.9) : (kind==9 ? vec2(.66,2.1) : vec2(.87,1.47)));
		if(kind==9) {
			vec2 granite=abs(axis.y)>.6 ? world.xz : elevation();
			float g=texture(masonry,granite/vec2(5.8,3.8)).g;
			c*=.32+.88*g-.23*(1.-smoothstep(-1.6,-.62,world.y));
		}
		uv.x+=mod(floor(uv.y),2.)*.5;
		vec2 edge=abs(fract(uv)-.5);
		float joint=smoothstep(kind==7 ? .416 : .472,.5,max(edge.x,edge.y));
		float detail=1.-smoothstep(.08,.47,length(fwidth(uv)));
		c*=.935+detail*(.113*(hash(floor(uv))-.5)-(kind==9 ? .0 : .20)*joint);
	} else if(kind==8) {
		c=standing_seam(c);
	} else if(kind==255 && c.g>c.b*1.35 && c.r<c.g*1.18) {
		float leaf=noise(world.xz*2.4+world.y*2.);
		c*=mix(.67,1.15,smoothstep(.42,.5,leaf));
		if(abs(dot(NORMAL,VIEW))<.23) c*=.58;
	}
	// A cool fill keeps shaded walls readable. Water has its own palette.
	EMISSION=c*vec3(.447,.485,.613)+vec3(.037,.029,.052);
	ALBEDO=c;
	if(kind==2) {
		EMISSION=canal(UV);
		ALBEDO=vec3(0.);
	}
}

void light() {
	float n=dot(NORMAL,LIGHT);
	float band=.224*smoothstep(.02,.16,n)+.139*smoothstep(.3,.66,n);
	DIFFUSE_LIGHT+=ATTENUATION*band*vec3(1.,.876,.646);
}
