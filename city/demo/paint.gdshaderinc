// One palette for stucco, cutouts, ground and skinned people. The Compatibility
// renderer shades in display space. Keep the shadow tint separate from sunlight.
global uniform float city_look;

vec3 pigment(vec3 colour) {
	float y = dot(colour,vec3(.25,.65,.10));
	float chroma = city_look < .5 ? 1.01 : (city_look < 1.5 ? .80 : 1.05);
	vec3 c = mix(vec3(y),colour,chroma);
	// A soft shoulder preserves detail in pale limestone and shirts.
	vec3 high = max(c - .77, vec3(0.));
	return max(vec3(.0),c - high*high*1.14);
}

vec3 skylight(vec3 paint,float elevation_y) {
	vec3 fill = vec3(.394,.444,.552);
	if (city_look > 1.5) fill = vec3(.372,.368,.490);
	else if (city_look > .5) fill = vec3(.327,.404,.521);
	vec3 bounce = mix(vec3(.106,.066,.049),vec3(.018,.030,.066),smoothstep(-.8,.72,elevation_y));
	return paint * (fill + bounce) + vec3(.034,.030,.054);
}

// Two penumbras. Use the actual light colour and energy from the scene.
// Godot supplies directional LIGHT_COLOR multiplied by PI.
void light() {
	float n = dot(NORMAL,LIGHT);
	float w = city_look > .5 && city_look < 1.5 ? .047 : .154;
	float ramp = .61*smoothstep(.096-w,.096+w,n) + .39*smoothstep(.56-w,.56+w,n);
	float shade = ATTENUATION;
#ifdef PORTRAIT
	// Reduce the hard break cast by a narrow hat brim on the cheeks.
	shade = mix(shade,1.,.28);
	ramp = mix(ramp, max(n,.0), .44);
#endif
	DIFFUSE_LIGHT += shade*ramp*LIGHT_COLOR*(.47/PI);
}
