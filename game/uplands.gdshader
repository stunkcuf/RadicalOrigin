shader_type spatial;
render_mode specular_disabled;
varying vec3 ground;
float grain(vec2 p) {
	vec2 v = fract(p * vec2(0.1071, 0.1032));
	v += dot(v, v.yx + 19.9);
	return fract(v.x * v.y);
}
float patch(vec2 p) {
	vec2 grid = floor(p);
	vec2 f = smoothstep(vec2(0.), vec2(1.), fract(p));
	return mix(mix(grain(grid), grain(grid+vec2(1.,0.)), f.x), mix(grain(grid+vec2(0.,1.)),grain(grid+vec2(1.)),f.x),f.y);
}
void vertex() {
	ground = VERTEX;
}
void fragment() {
	vec2 p = ground.xz;
	float strata = patch(p*.31)*.31 + patch(p*1.37)*.23 + patch(p*6.)*.11;
	float scree = smoothstep(.22,.58,1.-abs((INV_VIEW_MATRIX * vec4(NORMAL,0.)).y));
	vec3 soil = mix(COLOR.rgb,vec3(.20,.18,.18),scree);
	ALBEDO = soil*(.42+strata);
	ROUGHNESS = .96;
}
