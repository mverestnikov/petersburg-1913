shader_type spatial;
render_mode cull_disabled;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
}

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx)*vec3(.1031,.103,.0973));
	q += dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}

vec3 facade(vec3 wall, int style, vec2 uv) {
	vec2 f = fract(uv);
	float x = abs(f.x-.5);
	float y = f.y;
	float seed = hash(floor(uv)+wall.rg*27.);
	bool shop = uv.y<1.;
	bool arch = shop || (style==4 && uv.y<2.);
	vec3 trim = mix(vec3(1.,.92,.78),wall,.17);
	vec3 c = wall * (.89+.11*smoothstep(.0,.13,y));
	if (shop) {
		c = mix(wall,trim,.34);
		if (fract(y*10.)<.08) c*=.64;
		if (y<.12) c=vec3(.39,.34,.30);
	}
	if (style==5 && x>.42) c=mix(c,trim,.55);
	if (y>.93) c = y<.95 ? wall*.58 : trim;
	float w = shop ? .35 : (style==6 ? .24 : .205);
	float bottom = shop ? .07 : .20;
	float top = arch ? .60+sqrt(max(0.,w*w-x*x))*.72 : .76;
	if (x<w+.062 && y>bottom-.05 && y<top+.072) c=trim;
	if (x<w && y>bottom && y<top) {
		c=mix(vec3(.065,.105,.15),vec3(.40,.55,.63),seed*.4+y*.54);
		if (seed>.78 || (shop && seed>.37)) c=mix(vec3(.64,.30,.11),vec3(1.,.83,.48),y);
		if (x>w-.027 || y>top-.04) c*=.47;
		if (x<.014 || abs(y-.58)<.014 || (shop && abs(x-.19)<.012))
			c=shop ? vec3(.16,.105,.08) : trim*.82;
		if (shop && y<.23) c=vec3(.27,.16,.12);
	}
	if (!shop) {
		float hood = style==3 ? .90-x*.29 : .83;
		if (x<w+.10 && abs(y-hood)<.045) c=y<hood-.01 ? wall*.58 : trim;
		if (x<w+.09 && abs(y-.17)<.028) c=trim;
	}
	return c * (.74+.26*smoothstep(.0,3.8,uv.y));
}

void fragment() {
	vec3 c = COLOR.rgb;
	int kind = int(round(COLOR.a*255.));
	float gloss=.87;
	if (kind>=3 && kind<=6) {
		c=facade(c,kind,UV);
	} else if (kind==1 || kind==7) {
		vec2 uv=UV*(kind==7 ? vec2(3.4,5.6) : vec2(.9,1.48));
		uv.x+=mod(floor(uv.y),2.)*.5;
		vec2 edge=abs(fract(uv)-.5);
		float joint=smoothstep(.40,.49,max(edge.x,edge.y));
		float detail=1.-smoothstep(.15,.8,length(fwidth(uv)));
		c*=.95+detail*(.19*(hash(floor(uv))-.5)-.28*joint);
		gloss=kind==7 ? .48+.26*joint : .84;
	} else if (kind==8) {
		float seam=abs(fract((UV.x+.22*UV.y)*1.58)-.5);
		c*=.98-.26*smoothstep(.445,.498,seam)*(1.-smoothstep(.08,.45,length(fwidth(UV))));
		gloss=.55;
	} else if (kind==2) {
		float wave=sin(UV.y*13.+sin(UV.x*3.+TIME)*2.+TIME)+sin(UV.y*7.-UV.x*2.-TIME);
		float fresnel=pow(1.-abs(dot(NORMAL,VIEW)),3.);
		c=mix(c,vec3(.88,.77,.59),fresnel*.8)+wave*.037;
		gloss=.24;
	}
	ALBEDO=c;
	ROUGHNESS=gloss;
}
