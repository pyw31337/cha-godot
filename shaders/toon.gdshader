shader_type spatial;
render_mode diffuse_toon, specular_disabled, cull_back;
// 박서준 차차차 v1 — 3~4단 카툰 셀셰이딩 (밝고 쨍한 하늘빛 앰비언트 + 선명한 하이라이트)
// GL Compatibility / Mobile(Vulkan) 양쪽에서 동일하게 동작하도록 light() 를 직접 작성한다.

uniform vec4 base_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform bool use_vertex_color = false;
uniform bool use_instance_color = false;
uniform sampler2D albedo_tex : source_color, hint_default_white, filter_linear_mipmap, repeat_enable;
uniform bool use_tex = false;
uniform float spec_strength = 0.0;
uniform float spec_shininess = 42.0;
uniform vec4 spec_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float rim_strength = 0.0;
uniform vec4 rim_color : source_color = vec4(0.78, 0.93, 1.0, 1.0);
uniform vec4 emission_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float emission_energy = 0.0;
uniform float band_mid = 0.40;
uniform float band_high = 0.76;
uniform float shadow_lift = 0.0;

varying vec3 v_inst;
varying vec3 v_world;

void vertex() {
	v_inst = INSTANCE_CUSTOM.rgb;
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 col = base_color.rgb;
	if (use_tex) {
		col *= texture(albedo_tex, UV).rgb;
	}
	if (use_vertex_color) {
		col *= COLOR.rgb;
	}
	if (use_instance_color) {
		col *= v_inst;
	}
	ALBEDO = col;
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
	float rim = 1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float rimf = smoothstep(0.66, 0.74, rim);
	EMISSION = emission_color.rgb * emission_energy + rim_color.rgb * rim_strength * rimf * col;
}

void light() {
	float ndl = dot(normalize(NORMAL), normalize(LIGHT));
	float b1 = smoothstep(-0.04, 0.02, ndl);
	float b2 = smoothstep(band_mid - 0.03, band_mid + 0.03, ndl);
	float b3 = smoothstep(band_high - 0.03, band_high + 0.03, ndl);
	float band = b1 * 0.30 + b2 * 0.20 + b3 * 0.16 + shadow_lift;
	vec3 lit = LIGHT_COLOR * ATTENUATION;
	DIFFUSE_LIGHT += ALBEDO * lit * band;
	// 하이라이트: 또렷한 2단 스페큘러 밴드
	vec3 h = normalize(normalize(LIGHT) + normalize(VIEW));
	float sp = pow(max(dot(normalize(NORMAL), h), 0.0), spec_shininess);
	float sb = smoothstep(0.50, 0.56, sp) + 0.55 * smoothstep(0.86, 0.90, sp);
	SPECULAR_LIGHT += spec_color.rgb * spec_strength * sb * lit;
}
