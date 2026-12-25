shader_type spatial;
render_mode diffuse_toon, specular_disabled, cull_back;
// 카툰 건물 파사드 — 창문 그리드를 프로시저럴로 그린다. 인스턴스 색 = 외벽색, INSTANCE_CUSTOM.a = 시드.
// night_mix 0 → 낮(파란 유리), 1 → 제로의 영역/피버(따뜻하게 빛나는 창문 + 네온 스트립)

uniform vec4 wall_color : source_color = vec4(1.0, 0.85, 0.62, 1.0);
uniform vec4 glass_color : source_color = vec4(0.16, 0.36, 0.66, 1.0);
uniform vec4 glass_hi : source_color = vec4(0.55, 0.82, 1.0, 1.0);
uniform vec4 lit_color : source_color = vec4(1.0, 0.85, 0.45, 1.0);
uniform vec4 roof_color : source_color = vec4(0.95, 0.40, 0.34, 1.0);
uniform float night_mix = 0.0;
uniform float lit_amount = 0.42;

varying vec3 v_inst;
varying float v_seed;
varying vec3 v_local;
varying vec3 v_world;

void vertex() {
	v_inst = INSTANCE_CUSTOM.rgb;
	v_seed = INSTANCE_CUSTOM.a;
	v_local = VERTEX;
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec3 wall = wall_color.rgb * v_inst;
	vec3 col = wall;
	// 건물 로컬 박스: x,z ∈ [-0.5,0.5], y ∈ [0,1] (박스 중심 기준 -0.5..0.5 → y_top 기준 재매핑)
	vec3 n = normalize(NORMAL);
	// 로컬 노멀 근사: 박스 면 판별은 월드 수직 여부로
	float is_wall_face = 1.0 - step(0.5, abs(n.y));
	float is_roof = step(0.5, abs(n.y));
	if (is_wall_face > 0.5) {
		float u = mix(v_local.x, v_local.z, step(0.5, abs(v_local.x) * 0.0 + 0.0)); // placeholder
		// 면 방향: |x| 가 0.5 근처면 x-면(창문 좌표 = z), 아니면 z-면(창문 좌표 = x)
		float side_x = step(0.49, abs(v_local.x));
		u = mix(v_local.x, v_local.z, side_x);
		float v = v_local.y;
		// 층/열 격자
		float floors = 5.0;
		float cols = 3.0;
		vec2 g = vec2(u * cols, (v + 0.5) * floors);
		vec2 cell = floor(g);
		vec2 f = fract(g);
		float win = step(0.16, f.x) * step(f.x, 0.84) * step(0.24, f.y) * step(f.y, 0.80);
		float seed = v_seed;
		float rnd = hash21(cell + seed * 17.0 + side_x * 3.0);
		// 지붕/외벽 위 창문 제외
		win *= step(-0.34, v_local.y);
		vec3 gcol = mix(glass_color.rgb, glass_hi.rgb, 0.35 + 0.4 * step(f.y, 0.42));
		vec3 lit = lit_color.rgb * (0.75 + 0.5 * rnd);
		float lit_on = step(0.52, rnd);
		gcol = mix(gcol, lit, clamp(night_mix * (0.35 + 0.65 * lit_on) + lit_amount * 0.35 * lit_on * night_mix, 0.0, 1.0));
		col = mix(col, gcol, win);
		// 창틀 하이라이트 라인
		float frame = (step(0.10, f.x) * step(f.x, 0.16) + step(0.84, f.x) * step(f.x, 0.90)) * step(0.24, f.y) * step(f.y, 0.80) * step(-0.34, v_local.y);
		col = mix(col, wall * 1.12, clamp(frame, 0.0, 1.0) * 0.7);
		// 1층 상점 셔터/어웨이닝 밴드
		float aw = step(-0.50, v_local.y) * step(v_local.y, -0.34);
		float stripe = step(0.5, fract(u * 8.0));
		vec3 awn = mix(vec3(0.98, 0.30, 0.28), vec3(0.99, 0.98, 0.94), stripe);
		col = mix(col, awn, aw * 0.92);
		// 야간 네온 스트립 (건물 상단)
		float strip = step(0.40, v_local.y) * step(v_local.y, 0.44);
		col = mix(col, vec3(0.25, 0.95, 1.0) * (0.6 + night_mix), strip * night_mix * 0.9);
	}
	if (is_roof > 0.5) {
		col = roof_color.rgb * mix(1.0, 0.42, night_mix);
	}
	if (is_wall_face > 0.5) {
		col *= mix(1.0, 0.50, night_mix);
	}
	ALBEDO = col;
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
	EMISSION = col * night_mix * 0.85 * is_wall_face;
}

void light() {
	float ndl = dot(normalize(NORMAL), normalize(LIGHT));
	float b1 = smoothstep(-0.04, 0.02, ndl);
	float b2 = smoothstep(0.38, 0.44, ndl);
	float b3 = smoothstep(0.76, 0.82, ndl);
	float band = b1 * 0.30 + b2 * 0.20 + b3 * 0.16 + 0.22;
	DIFFUSE_LIGHT += ALBEDO * LIGHT_COLOR * ATTENUATION * band;
}
