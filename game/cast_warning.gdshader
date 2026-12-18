shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;
uniform bool lane=false;
uniform float progress : hint_range(0.,1.)=0.;
void fragment() {
	vec2 q=UV*2.-1.;
	float border;
	float sweep;
	float interior;
	if (lane) {
		border=max(abs(q.x),abs(q.y));
		interior=1.-smoothstep(.985,1.,border);
		// Plane UV y runs from front to back; sweep starts at the caster.
		sweep=1.-smoothstep(progress-.01,progress+.012,1.-UV.y);
	} else {
		border=length(q);
		if(border>1.){discard;}
		interior=1.-smoothstep(.985,1.,border);
		sweep=1.-smoothstep(progress-.01,progress+.025,border);
	}
	float rim=smoothstep(.90,.96,border);
	float hatch=step(.9,fract((UV.x+UV.y)*13.));
	ALBEDO=mix(vec3(.83,.13,.10),vec3(1.,.43,.18),max(sweep*.65,rim));
	ALPHA=interior*clamp(.17+sweep*.36+rim*.60+hatch*.055,0.,.9);
}
