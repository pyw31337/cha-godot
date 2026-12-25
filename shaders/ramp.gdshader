shader_type spatial;
render_mode diffuse_toon, specular_disabled, cull_back;
// 3D 점프대 상판 — 노랑/검정 셰브론이 앞으로 흐르는 아케이드 램프. fever_mix 로 네온 전환.

uniform vec4 base_color : source_color = vec4(0.99, 0.78, 0.12, 1.0);
uniform vec4 stripe_color : source_color = vec4(0.09, 0.10, 0.16, 1.0);
uniform vec4 glow_color : source_color = vec4(1.0, 0.55, 0.1, 1.0);
uniform float fever_mix = 0.0;
uniform float flow = 2.2;

varying vec2 v_uv;

void vertex() {
	v_uv = UV;
}

void fragment() {
	// v_uv.x: 폭 0..1, v_uv.y: 경사 길이 0..1 (0 = 아래, 1 = 꼭대기)
	float y = v_uv.y * 3.0 - TIME * flow;
	float tri = abs(fract(y) - 0.5) * 2.0; // 0..1 V자
	float edge = abs(v_uv.x - 0.5) * 2.0;
	float chev = step(tri, 1.0 - edge * 0.85) ;
	// 위쪽이 열린 셰브론: tri 가 작을수록 앞쪽 뾰족
	float stripe = step(0.55, tri + edge * 0.35);
	vec3 col = mix(base_color.rgb, stripe_color.rgb, stripe * 0.92);
	// 좌우 노란 레일
	col = mix(col, glow_color.rgb, step(0.90, edge));
	vec3 fev = mix(vec3(0.10, 0.9, 1.0), vec3(1.0, 0.3, 0.9), v_uv.y);
	col = mix(col, fev * (0.55 + 0.45 * step(0.5, tri)), fever_mix * 0.85);
	ALBEDO = col;
	ROUGHNESS = 1.0;
	EMISSION = glow_color.rgb * 0.22 * (1.0 - stripe) + fev * fever_mix * 0.5 * (1.0 - stripe);
}

void light() {
	float ndl = dot(normalize(NORMAL), normalize(LIGHT));
	float band = smoothstep(-0.05, 0.05, ndl) * 0.35 + smoothstep(0.4, 0.5, ndl) * 0.35;
	DIFFUSE_LIGHT += ALBEDO * LIGHT_COLOR * ATTENUATION * (band + 0.20);
}
