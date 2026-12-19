shader_type spatial;
render_mode cull_disabled, specular_disabled;
void vertex(){
	vec3 root = MODEL_MATRIX[3].xyz;
	float gust = sin(root.x*.51 + root.z*.19 + TIME*1.7)*.042;
	VERTEX.x += gust * smoothstep(0.,.45,VERTEX.y);
	VERTEX.z += sin(root.z*.29-TIME*1.17)*.025*smoothstep(0.,.45,VERTEX.y);
	// Fade the geometry near the far end rather than popping at a tile edge.
	float d=length((MODELVIEW_MATRIX*vec4(0.,0.,0.,1.)).xyz);
	VERTEX.y *= 1.-smoothstep(38.,54.,d);
}
void fragment(){
	ALBEDO=COLOR.rgb;
	ROUGHNESS=.98;
}
