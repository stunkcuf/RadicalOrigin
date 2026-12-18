shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler2D scene_depth : hint_depth_texture, filter_nearest, repeat_disable;

// Only draw the hidden parts of the local hero. Compare view-space metres
// so the tolerance stays the same when zooming or changing the near plane.
void fragment() {
	float depth = textureLod(scene_depth, SCREEN_UV, 0.0).r;
	vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, depth);
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
		ndc.z = depth * 2.0 - 1.0;
	#endif
	vec4 scene = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
	float gap = -VERTEX.z + scene.z / scene.w;
	// Ignore layers within one character, including the broad campaign Mage hat.
	if (gap < 2.1) { discard; }
	float edge = pow(1.0 - abs(dot(normalize(NORMAL), VIEW)), 2.0);
	ALBEDO = mix(vec3(0.035, 0.48, 0.66), vec3(0.52, 1.0, 1.0), edge);
	ALPHA = (0.43 + edge * 0.54) * smoothstep(2.1, 2.45, gap);
}
