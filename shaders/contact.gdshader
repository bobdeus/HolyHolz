shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec2 center;
uniform float radius;
varying vec2 at;
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}
void fragment() {
	float r = length(UV * 2.0 - 1.0);
	if (r > 1.0 || distance(at, center) < radius + 0.025) { discard; }
	ALBEDO = vec3(0.025, 0.037, 0.021);
	ALPHA = (1.0 - smoothstep(0.66, 1.0, r)) * 0.20;
}
