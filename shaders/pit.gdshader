shader_type spatial;
render_mode unshaded,cull_disabled;
uniform float pulse = 0.0;
void fragment() {
	vec2 p=(UV-0.5)*3.5;
	float r=length(p);
	float a=atan(p.y,p.x);
	float coil=sin(a*2.0+r*16.0-TIME*1.7);
	float glow=smoothstep(0.68,0.98,coil)*smoothstep(0.18,0.9,r);
	vec3 deep=vec3(0.008,0.010,0.027);
	vec3 wall=vec3(0.038,0.095,0.112);
	vec3 swirl=vec3(0.042,0.134,0.142);
	ALBEDO=mix(deep,wall,smoothstep(0.32,1.05,r))+swirl*glow*(0.35+0.5*pulse);
}
