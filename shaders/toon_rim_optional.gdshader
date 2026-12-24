shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;
// toon_rim_optional — PBR 기반 위에 4단 셀 음영 + 림라이트를 얹는 선택형 셰이더.
// 차량·차체에 선택적으로 붙여 '선명한 림라이트 + 카툰 색감'을 낸다. 기본 파이프라인은 StandardMaterial3D(PBR).

uniform vec4 albedo : source_color = vec4(0.92, 0.94, 0.98, 1.0);
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 rim_color : source_color = vec4(0.62, 0.9, 1.0, 1.0);
uniform float rim_power = 2.6;
uniform float rim_strength = 0.9;
uniform float toon_steps = 4.0;
uniform float roughness = 0.42;
uniform float emission_boost = 0.35;

void fragment() {
	vec4 base = albedo * texture(albedo_tex, UV);
	ALBEDO = base.rgb;
	ROUGHNESS = roughness;
	METALLIC = 0.0;
	float fresnel = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), rim_power);
	RIM = rim_strength * fresnel;
	RIM_TINT = 0.65;
	EMISSION = rim_color.rgb * fresnel * rim_strength * emission_boost;
}

void light() {
	float ndl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	float stepped = floor(ndl * toon_steps + 0.5) / toon_steps;
	DIFFUSE_LIGHT += stepped * ATTENUATION * LIGHT_COLOR / PI;
	SPECULAR_LIGHT += vec3(0.04) * ATTENUATION * LIGHT_COLOR / PI;
}
