shader_type spatial;
render_mode specular_schlick_ggx;
uniform vec4 base_color : source_color = vec4(.4,.5,.4,1.);
uniform vec4 accent : source_color = vec4(.18,.24,.16,1.);
uniform float detail_scale=1.0;
uniform bool paving=false;
varying vec3 world_pos;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){vec2 i=floor(p);vec2 f=fract(p);f=f*f*(3.-2.*f);return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+vec2(1.,1.)),f.x),f.y);}
void vertex(){world_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){
	vec2 p=world_pos.xz*detail_scale;
	float grain=noise(p*8.)*.12+noise(p*2.5)*.19+noise(p*.6)*.42+noise(p*.18)*.27;
	float grit=hash(floor(p*65.));
	ALBEDO=mix(accent.rgb,base_color.rgb,smoothstep(.18,.76,grain))*(.975+grit*.05);
	if (paving) {
		vec2 tile=vec2(p.x+.5*mod(floor(p.y),2.),p.y);
		vec2 edge=min(fract(tile),1.-fract(tile));
		float seam=smoothstep(.02,.075,min(edge.x,edge.y));
		float variation=hash(floor(tile));
		ALBEDO=mix(accent.rgb*.80,ALBEDO*(.88+variation*.21),seam);
	}
	ROUGHNESS=.92;
}
