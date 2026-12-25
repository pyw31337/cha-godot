shader_type spatial;
render_mode unshaded, cull_back;
// 카툰 아스팔트 — 밝고 선명한 회청색 노면 + 은은한 노이즈/패치. fever_mix 로 네온 야간 노면 전환.

uniform vec4 road_color : source_color = vec4(0.30, 0.36, 0.47, 1.0);
uniform vec4 road_far_color : source_color = vec4(0.36, 0.46, 0.60, 1.0);
uniform vec4 neon_color : source_color = vec4(0.10, 0.85, 1.0, 1.0);
uniform float fever_mix = 0.0;
uniform float fog_start = 120.0;
uniform float fog_end = 330.0;
uniform vec4 fog_color : source_color = vec4(0.72, 0.90, 1.0, 1.0);
uniform float shadow_tint = 0.0;

varying vec3 v_world;
varying vec2 v_uv;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_uv = UV;
}

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453);
}
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	// v_uv.x: 도로 폭 방향 0..1, v_uv.y: 거리(m)
	float n = vnoise(v_uv * vec2(18.0, 2.2)) * 0.5 + vnoise(v_uv * vec2(46.0, 7.0)) * 0.5;
	vec3 col = mix(road_color.rgb, road_far_color.rgb, smoothstep(0.15, 0.65, n));
	// 차선 흐름 결 (미세한 세로 결)
	col *= 0.94 + 0.08 * vnoise(vec2(v_uv.x * 60.0, v_uv.y * 0.15));
	// 지평선 흐름: 멀수록 밝은 하늘빛
	col = mix(col, road_far_color.rgb * 1.05, smoothstep(0.55, 1.0, n) * 0.18);
	// fever: 진한 남보라 노면 + 옅은 네온 결
	vec3 fever_col = vec3(0.075, 0.065, 0.20) + neon_color.rgb * 0.10 * (0.5 + 0.5 * sin(v_uv.y * 0.12));
	col = mix(col, fever_col, fever_mix * 0.88);
	// 거리 안개 (팝인 없이 스르륵)
	float dist = length(v_world - CAMERA_POSITION_WORLD);
	float fogf = smoothstep(fog_start, fog_end, dist);
	col = mix(col, fog_color.rgb, fogf * 0.92);
	ALBEDO = col;
}
