shader_type spatial;
render_mode cull_disabled;
uniform bool cascade=false;
varying vec3 local;

void vertex() {
	local=VERTEX;
}

// Combine waves crossing at different angles. Local coordinates keep the
// highlights attached to the same water when the scene changes origin.
void fragment(){
	float t=TIME;
	vec2 p=local.xz;
	vec3 c;
	float sparkle;
	if (cascade) {
		float line=local.x*11.0+local.z*6.0;
		float flow=local.y*1.3+t*6.0;
		float veil=sin(line+sin(flow*0.42)*0.28)+sin(line*2.29+flow*0.14)+sin(line*0.38+flow*0.35);
		sparkle=smoothstep(0.6,2.9,veil+sin(flow+sin(line)));
		c=mix(vec3(0.025,0.35,0.46),vec3(0.67,0.98,0.96),0.45+veil*0.115+sparkle*0.31);
	} else {
		float swell=sin(p.x*0.44+p.y*0.31+t*0.56)+sin(p.y*0.71-p.x*0.12-t*0.44);
		float chop=sin(p.x*1.72+p.y*1.24+swell*1.4+t*0.85)+sin(2.69*p.y-p.x*.66+swell-t*1.53);
		float ripples=sin(p.x*4.3+p.y*3.8+chop*2.+t)+sin(p.y*6.1-p.x*2.67-t*2.1+swell);
		float shoal=0.50+0.18*swell+0.07*chop;
		sparkle=smoothstep(1.85,2.6,ripples*0.67+chop*0.59+swell*0.31);
		c=mix(vec3(.008,.11,.19),vec3(.018,.52,.56),shoal);
		c+=vec3(.37,.51,.51)*sparkle;
	}
	ALBEDO=c;
	EMISSION=c*(cascade?.42:.25)+sparkle*.08;
	ROUGHNESS=.32;
	METALLIC=.1;
}
