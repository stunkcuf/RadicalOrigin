shader_type spatial;
render_mode cull_disabled;
uniform bool cascade=false;
varying vec3 pos;
void vertex() {pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	vec2 p=cascade?vec2(pos.x*.9+pos.z,pos.y):pos.xz;
	float t=TIME;
	float v=sin(p.x*6.8+sin(p.y*2.0+t)*.5+t*.55);
	float w=sin(p.y*4.7+t*2.4+sin(p.x*3.0+t));
	float glint=pow(abs(w*.48+v*.52),6.);
	if(cascade){
		float streak=sin(p.x*16.+sin(p.y*1.5+t*4.)*.42);
		glint=.31+glint*.43+.19*streak+.08*sin(p.y*9.+t*18.);
	}
	ALBEDO=mix(vec3(.012,.065,.12),vec3(.16,.69,.78),glint);
	EMISSION=vec3(.055,.34,.42)*glint;
	ROUGHNESS=.29;
	METALLIC=.22;
}
