shader_type spatial;
render_mode unshaded;
void fragment(){
	float glint = 0.6 + 0.25*sin(TIME*1.8 + UV.y*4.0);
	ALBEDO = mix(COLOR.rgb,vec3(.85,1.,.94),glint*.45);
	EMISSION = COLOR.rgb * glint;
}
