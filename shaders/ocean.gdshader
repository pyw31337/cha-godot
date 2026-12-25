shader_type spatial;
render_mode unshaded, cull_disabled;
// 카툰 바다 — 밝은 청록 그라데이션 + 흐르는 흰 물결 밴드 + 해안선 거품 + 반짝임.
// UV.x = 해안에서 먼 쪽까지의 거리(0 = 모래 경계, 1 = 먼 바다), 위치는 로컬 미터.

uniform vec4 shallow_color : source_color = vec4(0.24, 0.86, 0.95, 1.0);
uniform vec4 mid_color : source_color = vec4(0.09, 0.62, 0.94, 1.0);
uniform vec4 deep_color : source_color = vec4(0.04, 0.36, 0.82, 1.0);
uniform vec4 foam_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 neon_tint : source_color = vec4(0.55, 0.25, 1.0, 1.0);
uniform float fever_mix = 0.0;
uniform float wave_speed = 1.4;
uniform float fog_start = 160.0;
uniform float fog_end = 420.0;
uniform vec4 fog_color : source_color = vec4(0.72, 0.90, 1.0, 1.0);

varying vec3 v_world;
varying vec2 v_uv;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_uv = UV;
}

void fragment() {
	float t = TIME * wave_speed;
	// 해안에서 멀어질수록 짙어지는 3밴드
	float d = clamp(v_uv.x, 0.0, 1.0);
	vec3 col = mix(shallow_color.rgb, mid_color.rgb, smoothstep(0.02, 0.35, d));
	col = mix(col, deep_color.rgb, smoothstep(0.30, 0.85, d));
	// 흐르는 물결 밴드 (z 흐름 + 사인)
	float w1 = sin(v_world.z * 0.30 + t * 2.0 + sin(v_world.x * 0.12 + t * 0.6) * 1.6);
	float band1 = smoothstep(0.80, 0.90, w1);
	float w2 = sin(v_world.z * 0.52 - t * 1.4 + 1.7 + sin(v_world.x * 0.18) * 1.2);
	float band2 = smoothstep(0.90, 0.96, w2) * 0.6;
	col = mix(col, foam_color.rgb, band1 * 0.75 * smoothstep(0.0, 0.5, d) * (1.0 - 0.5 * d));
	col = mix(col, foam_color.rgb, band2 * smoothstep(0.05, 0.5, d));
	// 해안선 거품 (모래에 닿는 2겹 물결)
	float shore = sin(v_world.z * 0.55 + t * 2.4) * 0.035;
	float foam_edge = 1.0 - smoothstep(0.02 + shore, 0.075 + shore, d);
	foam_edge = max(foam_edge, (1.0 - smoothstep(0.10 + shore, 0.16 + shore, d)) * 0.5);
	col = mix(col, foam_color.rgb, foam_edge);
	// 반짝임 별
	float spark = step(0.995, fract(sin(dot(floor(v_world.xz * 0.5) + floor(t * 1.5), vec2(12.9898, 78.233))) * 43758.5453));
	spark *= step(0.4, d) * (0.5 + 0.5 * sin(t * 5.0 + v_world.z));
	col += vec3(1.0) * spark * 0.8;
	// 제로의 영역: 보랏빛 네온 바다
	vec3 fever_col = mix(vec3(0.10, 0.06, 0.34), vec3(0.35, 0.12, 0.72), smoothstep(0.0, 0.7, d));
	fever_col = mix(fever_col, neon_tint.rgb, band1 * 0.55);
	col = mix(col, fever_col, fever_mix * 0.85);
	float dist = length(v_world - CAMERA_POSITION_WORLD);
	float fogf = smoothstep(fog_start, fog_end, dist);
	col = mix(col, fog_color.rgb, fogf * 0.92);
	ALBEDO = col;
}
