shader_type spatial;
render_mode cull_disabled;
uniform vec2 center;
uniform float radius = 1.0;
uniform float extent = 15.0;
// Clearing size relative to the original 41-unit field; scales the painted paths and boundary.
uniform float world_scale = 1.0;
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
	// The view runs from centimetres to hundreds of metres, so the painting is tiled at the octave that suits
	// the hole's size, cross-fading into the next one up. Each octave is fixed to the world, so nothing swims.
	float base_scale = ((region==1) ? 3.6 : 2.1)*0.17;
	float level = max(log(max(radius,0.0001)/0.06)/log(4.0),0.0);
	float octave = base_scale*pow(4.0,floor(level));
	vec3 detail = mix(painted_ground(land,octave),painted_ground(land,octave*4.0),fract(level));
	vec2 diagonal = mat2(vec2(0.85,0.53),vec2(-0.53,0.85))*land;
	vec3 broad = painted_ground(diagonal + vec2(3.8,-6.2)*octave,octave*16.0);
	vec3 surface = mix(detail,broad,0.30);
	surface = mix(surface,soil.rgb,0.20);
	float edge = max(abs(land.x),abs(land.y));
	vec2 path_land = land/world_scale;
	float lane = abs(path_land.x+sin(path_land.y*0.18+route)*2.5);
	float path = (1.0-smoothstep(0.45,1.1,lane))*smoothstep(2.7,5.0,length(path_land));
	vec3 path_color = mix(soil.rgb,gold.rgb,0.24);
	surface = mix(surface,path_color,path*(region==2 ? 0.16 : 0.28));
	surface *= 1.0 - 0.20*smoothstep(extent-0.12,extent+0.12,edge);
	float boundary = (1.0-smoothstep(0.025,0.10,abs(edge-extent)/world_scale))*0.45;
	surface = mix(surface,ink.rgb,boundary);
	float width = radius*0.12;
	float lip = 1.0-smoothstep(0.0,width,d-radius);
	float sun = clamp(0.5-0.48*dot(offset/max(d,0.001),normalize(vec2(0.7,1.0))),0.0,1.0);
	vec3 rim = mix(ink.rgb,gold.rgb,0.32+0.58*sun+0.1*pulse);
	ALBEDO = mix(surface,rim,lip);
	ROUGHNESS = 1.0;
}
