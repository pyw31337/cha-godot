shader_type spatial;
render_mode unshaded, cull_disabled;
// ramp_chevron — 점프대 상판. 흐르는 화살표(셰브론) 발광 줄무늬.

uniform vec4 color_a : source_color = vec4(1.0, 0.82, 0.12, 1.0);
uniform vec4 color_b : source_color = vec4(0.12, 0.8, 1.0, 1.0);
uniform float speed = 1.6;
uniform float intensity = 1.8;

void fragment() {
	float v = UV.y * 5.0 - TIME * speed;
	float chev = fract(v + abs(UV.x - 0.5) * 1.6);
	float band = smoothstep(0.42, 0.5, chev) * (1.0 - smoothstep(0.5, 0.62, chev));
	float edge = smoothstep(0.0, 0.08, UV.x) * (1.0 - smoothstep(0.92, 1.0, UV.x));
	vec3 col = mix(color_a.rgb, color_b.rgb, 0.5 + 0.5 * sin(TIME * 2.0 + UV.y * 3.0));
	ALBEDO = mix(vec3(0.09, 0.1, 0.13), col * intensity, band * edge + 0.08);
}
