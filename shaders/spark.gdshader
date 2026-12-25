shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;
// 불꽃/스파크 파티클용 별빛 스프라이트 (가산). UV 중앙 = 밝은 코어, 십자 광선.

uniform vec4 color : source_color = vec4(1.0, 0.8, 0.3, 1.0);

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
	float core = 1.0 - smoothstep(0.0, 0.55, d);
	float cross = (1.0 - smoothstep(0.0, 0.16, abs(p.x))) * (1.0 - smoothstep(0.0, 1.0, abs(p.y))) + (1.0 - smoothstep(0.0, 0.16, abs(p.y))) * (1.0 - smoothstep(0.0, 1.0, abs(p.x)));
	float a = clamp(core + cross * 0.6, 0.0, 1.0);
	ALBEDO = color.rgb * (1.2 + core);
	ALPHA = a;
}
