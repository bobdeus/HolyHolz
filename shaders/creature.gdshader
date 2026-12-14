shader_type spatial;
render_mode unshaded,cull_disabled,depth_prepass_alpha;

uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;
instance uniform vec2 beat = vec2(0.0);
instance uniform float pose_roll = 0.0;
instance uniform float mirror = 1.0;
instance uniform bool face_camera = true;

void vertex() {
	VERTEX.xy += UV2*beat.x + (COLOR.rg-vec2(0.5))*beat.y;
	float c = cos(pose_roll);
	float s = sin(pose_roll);
	VERTEX.xy = mat2(vec2(c,s),vec2(-s,c))*VERTEX.xy;
	VERTEX.x *= mirror;
	if (face_camera) {
		MODELVIEW_MATRIX = VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0]*length(MODEL_MATRIX[0].xyz),
			INV_VIEW_MATRIX[1]*length(MODEL_MATRIX[1].xyz), INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	}
}
void fragment() {
	vec4 paint = texture(sheet,UV);
	ALBEDO = paint.rgb;
	ALPHA = paint.a;
}
