shader_type spatial;
render_mode specular_disabled;
varying vec3 ground;
float grain(vec2 p) {
	vec2 v=fract(p*vec2(0.1071,0.1032));
	v+=dot(v,v.yx+19.9);
	return fract(v.x*v.y);
}
float patch(vec2 p) {
	vec2 grid=floor(p);
	vec2 f=smoothstep(vec2(0.),vec2(1.),fract(p));
	return mix(mix(grain(grid),grain(grid+vec2(1.,0.)),f.x),mix(grain(grid+vec2(0.,1.)),grain(grid+vec2(1.)),f.x),f.y);
}
void vertex(){
	ground=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	vec2 p=ground.xz;
	float broad=patch(p*.12);
	float soil=patch(p*.61);
	float fine=patch(p*5.2);
	float slope=smoothstep(.26,.66,1.-abs((INV_VIEW_MATRIX*vec4(NORMAL,0.)).y));
	vec3 stone=mix(COLOR.rgb,vec3(.29,.28,.245),slope*.58);
	// Retain the vertex-painted road/shore/snow palette. Noise only varies
	// local luminance, so navigation and biome colors remain recognizable.
	float variation=.72+broad*.22+soil*.20+fine*.10;
	vec3 base=stone*variation;
	float sandy=smoothstep(.015,.12,base.r-base.g);
	float flecks=smoothstep(.65,.91,fine)*(.09+.07*sandy);
	ALBEDO=base*(1.-flecks);
	ROUGHNESS=.96;
}
