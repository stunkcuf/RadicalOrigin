shader_type spatial;

// Fade obstructing clusters by instance center, including when looking
// through the canopy from a hill. Keep all other foliage in the batch.
void vertex() {
	vec3 center = (MODELVIEW_MATRIX * vec4(0.0,0.0,0.0,1.0)).xyz;
	float near_camera = smoothstep(2.9,4.1,length(center.xy));
	float behind_player = smoothstep(8.0,10.5,-center.z);
	VERTEX *= max(near_camera,behind_player);
}
void fragment() {
	ALBEDO = COLOR.rgb * 0.74;
	ROUGHNESS = 0.94;
}
