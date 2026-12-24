shader_type spatial;
render_mode cull_disabled,depth_draw_never;
uniform vec2 center;
uniform float radius;
uniform int region;
uniform vec4 paving : source_color;
uniform vec4 marking : source_color;
uniform sampler2D terrain : source_color, filter_linear_mipmap, repeat_enable;
varying vec2 world;
void vertex() { world = (MODEL_MATRIX*vec4(VERTEX,1.0)).xz; }
void fragment(){
	if(distance(world,center)<radius*1.02) { discard; }
	vec2 p = UV*2.0-1.0;
	vec3 brush = texture(terrain, UV*0.82+0.09).rgb;
	float grain = dot(brush,vec3(0.30,0.59,0.11));
	float edge = length(p*vec2(0.98,1.10));
	vec3 pigment = paving.rgb*(0.75+0.40*grain);
	if (region==1) {
		edge = max(abs(p.x),abs(p.y));
		float plank = fract(UV.y*13.0);
		float seam = smoothstep(0.0,0.12,plank)*(1.0-smoothstep(0.92,1.0,plank));
		pigment *= 0.73+0.25*seam;
	} else if (region==2) {
		edge = length(p);
		float ring = 1.0-smoothstep(0.012,0.030,abs(edge-0.78));
		pigment = mix(pigment,marking.rgb,ring*0.50);
	}
	float uneven = 0.05*sin(UV.y*24.0+sin(UV.x*19.0))+0.10*(grain-0.5);
	ALPHA = (1.0-smoothstep(0.60,1.0,edge+uneven))*0.68;
	ALBEDO = mix(pigment,brush,0.25);
	ROUGHNESS = 1.0;
}
