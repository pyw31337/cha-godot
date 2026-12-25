shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;
// 네온 피버 레일 / 발광 스트립 (가산 합성). energy 로 단계별 밝기 제어 — 과노출 없이 선명하게.

uniform vec4 neon_color : source_color = vec4(0.15, 0.95, 1.0, 1.0);
uniform float energy = 1.2;
uniform float pulse_speed = 6.0;
uniform float flow_speed = 30.0;
uniform float stripe_freq = 0.35;

varying vec2 v_uv;
varying vec3 v_world;

void vertex() {
	v_uv = UV;
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float pulse = 0.72 + 0.28 * sin(TIME * pulse_speed - v_uv.y * 0.35);
	float chev = smoothstep(0.35, 0.5, fract(v_uv.y * stripe_freq - TIME * flow_speed * 0.004));
	// 가장자리 부드러운 코어
	float core = 1.0 - abs(v_uv.x - 0.5) * 2.0;
	core = pow(clamp(core, 0.0, 1.0), 1.6);
	vec3 col = mix(neon_color.rgb, vec3(1.0), 0.35 * core) * (0.55 + 0.45 * chev) * pulse;
	ALBEDO = col * energy;
	ALPHA = clamp(core * energy * 0.9, 0.0, 1.0);
}
