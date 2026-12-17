shader_type spatial;
render_mode cull_disabled;
varying vec3 world_pos;
void vertex(){world_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;VERTEX.y+=sin(world_pos.x*.72+TIME*.9)*.055+cos(world_pos.z*.48+TIME*1.3)*.035;}
void fragment(){
	vec2 p=world_pos.xz;float wave=sin(p.x*.9+p.y*.35+TIME*1.1)+sin(p.y*1.5-p.x*.35+TIME*.8);
	float shimmer=pow(clamp(wave*.25+.5,0.,1.),6.);
	ALBEDO=mix(vec3(.035,.14,.21),vec3(.13,.34,.42),shimmer);
	METALLIC=.25;ROUGHNESS=.25;
}
