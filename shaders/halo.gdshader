shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;
// 램프 글로우/스파크 글로우용 부드러운 원형 빛무리 (가산).

uniform vec4 halo_color : source_color = vec4(1.0, 0.95, 0.8, 1.0);
uniform float energy = 1.0;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(
		vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
		vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
		vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0),
		vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d = length(p);
	float a = 1.0 - smoothstep(0.0, 1.0, d);
	a = a * a;
	ALBEDO = halo_color.rgb * energy * a;
	ALPHA = a;
}
