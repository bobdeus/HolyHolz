shader_type spatial;
// The inside of an open shaft, seen from above: the wall darkens with depth into black.
render_mode unshaded,cull_front,shadows_disabled;
uniform float pulse = 0.0;
varying float depth;
void vertex() {
	depth = 0.5-VERTEX.y;
}
void fragment() {
	vec3 lip = vec3(0.060,0.120,0.120);
	vec3 deep = vec3(0.004,0.006,0.012);
	float fade = smoothstep(0.0,0.75,depth);
	ALBEDO = mix(lip*(1.0+0.6*pulse),deep,fade);
}
