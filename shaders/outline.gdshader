shader_type spatial;
render_mode unshaded, cull_front, depth_draw_opaque;
// 인버티드 헐 외곽선 — next_pass 로 붙인다. 깔끔한 네이비 잉크 라인.

uniform vec4 outline_color : source_color = vec4(0.055, 0.075, 0.16, 1.0);
uniform float thickness = 0.02;

void vertex() {
	VERTEX += normalize(NORMAL) * thickness;
}

void fragment() {
	ALBEDO = outline_color.rgb;
}
