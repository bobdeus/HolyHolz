shader_type spatial;
render_mode cull_disabled;
uniform vec2 center;
uniform float radius = 1.0;
uniform float extent = 15.0;
uniform int region = 0;
uniform float route = 0.0;
uniform float pulse = 0.0;
uniform sampler2D terrain : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 soil : source_color;
uniform vec4 ink : source_color;
uniform vec4 gold : source_color;
varying vec2 land;

void vertex() {
	land = (MODEL_MATRIX * vec4(VERTEX,1.0)).xz;
}

vec3 painted_ground(vec2 world, float scale) {
	vec2 tile = world/scale + vec2(0.37,0.59);
	tile += 0.13 * sin(tile.yx*1.8 + vec2(0.2,1.0));
	vec2 mirrored = 1.0 - abs(mod(tile,2.0)-1.0);
	return textureGrad(terrain,mirrored,dFdx(tile),dFdy(tile)).rgb;
}

void fragment() {
	vec2 offset = land-center;
	float d = length(offset);
	if (d < radius) { discard; }
	float terrain_scale = (region==1) ? 3.6 : 2.1;
	vec3 detail = painted_ground(land,terrain_scale);
	vec2 diagonal = mat2(vec2(0.85,0.53),vec2(-0.53,0.85))*land;
	vec3 broad = painted_ground(diagonal + vec2(3.8,-6.2),terrain_scale*8.0);
	float distance_mix = smoothstep(0.35,4.5,radius);
	vec3 surface = mix(detail,broad,0.20+0.54*distance_mix);
	surface = mix(surface,soil.rgb,0.20);
	float edge = max(abs(land.x),abs(land.y));
	float lane = abs(land.x+sin(land.y*0.18+route)*2.5);
	float path = (1.0-smoothstep(0.45,1.1,lane))*smoothstep(2.7,5.0,length(land));
	vec3 path_color = mix(soil.rgb,gold.rgb,0.24);
	surface = mix(surface,path_color,path*(region==2 ? 0.16 : 0.28));
	surface *= 1.0 - 0.20*smoothstep(extent-0.12,extent+0.12,edge);
	float boundary = (1.0-smoothstep(0.025,0.10,abs(edge-extent)))*0.45;
	surface = mix(surface,ink.rgb,boundary);
	float width = clamp(radius*0.16,0.005,0.32);
	float lip = 1.0-smoothstep(0.0,width,d-radius);
	float sun = clamp(0.5-0.48*dot(offset/max(d,0.001),normalize(vec2(0.7,1.0))),0.0,1.0);
	vec3 rim = mix(ink.rgb,gold.rgb,0.32+0.58*sun+0.1*pulse);
	ALBEDO = mix(surface,rim,lip);
	ROUGHNESS = 1.0;
}
