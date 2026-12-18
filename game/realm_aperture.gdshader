shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled;
uniform vec4 tint : source_color;
void fragment(){
	vec2 p=UV*2.0-1.0;
	float r=length(p);
	if (r>1.0) { discard; }
	float a=atan(p.y,p.x);
	float ripples=sin(r*29.0+TIME*2.8+sin(a*4.0+TIME+r*8.0)*1.65);
	float arc=pow(max(0.0,cos(a*6.0-TIME*1.6+r*6.0)),8.0);
	float rim=smoothstep(.76,.97,r);
	float energy=.10+.11*ripples+arc*.43+rim*.48;
	ALBEDO=tint.rgb*(.55+energy)+vec3(.22)*rim;
	ALPHA=clamp(energy+.08,.04,.88)*smoothstep(0.,.15,r);
}
