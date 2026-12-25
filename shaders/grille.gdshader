shader_type spatial;
render_mode diffuse_toon, specular_disabled, cull_back;
// GV80 크레스트 그릴 — 검은 다이아몬드 메쉬 + 크롬 격자 (프로시저럴)

uniform vec4 bg_color : source_color = vec4(0.035, 0.04, 0.06, 1.0);
uniform vec4 mesh_color : source_color = vec4(0.52, 0.56, 0.65, 1.0);
uniform vec4 rim_color : source_color = vec4(0.80, 0.84, 0.90, 1.0);
uniform float density = 7.0;

varying vec2 v_uv;

void vertex() {
	v_uv = UV;
}

void fragment() {
	// 다이아몬드 격자: 45도 회전한 두 격자선의 합
	vec2 p = (v_uv - 0.5) * vec2(density, density * 1.15);
	float d1 = abs(fract(p.x + p.y + 0.5) - 0.5);
	float d2 = abs(fract(p.x - p.y + 0.5) - 0.5);
	float line = min(d1, d2);
	float mesh = 1.0 - smoothstep(0.055, 0.13, line);
	vec3 col = mix(bg_color.rgb, mesh_color.rgb, mesh);
	// 위쪽 하이라이트 (크롬 반사)
	col += rim_color.rgb * 0.20 * smoothstep(0.55, 1.0, v_uv.y) * (0.4 + 0.6 * mesh);
	ALBEDO = col;
	ROUGHNESS = 0.4;
	EMISSION = mesh_color.rgb * mesh * 0.16;
}

void light() {
	float ndl = dot(normalize(NORMAL), normalize(LIGHT));
	float band = smoothstep(-0.05, 0.05, ndl) * 0.35 + smoothstep(0.4, 0.5, ndl) * 0.35 + 0.18;
	DIFFUSE_LIGHT += ALBEDO * LIGHT_COLOR * ATTENUATION * band;
	vec3 h = normalize(normalize(LIGHT) + normalize(VIEW));
	float sp = pow(max(dot(normalize(NORMAL), h), 0.0), 30.0);
	SPECULAR_LIGHT += rim_color.rgb * smoothstep(0.55, 0.62, sp) * 0.5 * LIGHT_COLOR * ATTENUATION;
}
