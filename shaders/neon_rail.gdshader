shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, fog_disabled;
// neon_rail — 제로의 영역(DJMAX풍 좌우 네온 피버 레일) 스크롤 스트라이프.
// Phase 2 에서 HUD 레일 텍스트(FEVER ×N ...)와 함께 사용한다.

uniform vec4 color_a : source_color = vec4(1.0, 0.16, 0.06, 1.0);
uniform vec4 color_b : source_color = vec4(1.0, 0.7, 0.1, 1.0);
uniform float scroll_speed = 2.0;
uniform float scroll_offset = 0.0;
uniform float intensity = 2.2;

void fragment() {
	float band = 0.5 + 0.5 * sin(UV.y * 24.0 + scroll_offset * scroll_speed + sin(UV.x * 8.0) * 1.5);
	float pulse = 0.75 + 0.25 * sin(TIME * 9.0 + UV.y * 40.0);
	vec3 tint = mix(color_a.rgb, color_b.rgb, band);
	ALBEDO = tint * intensity * pulse;
}
