shader_type spatial;
render_mode specular_schlick_ggx, cull_back, depth_draw_opaque;
// ocean — 해안도로 옆 바다. 파도 높낮이를 해석적 사인 합으로 계산해 노멀을 만들고,
// HDRI 하늘 반사를 프레넬로 얹는다(노을·야경에서 수면에 태양/네온이 번짐).

uniform vec4 deep_color : source_color = vec4(0.008, 0.04, 0.11, 1.0);
uniform vec4 shallow_color : source_color = vec4(0.02, 0.17, 0.32, 1.0);
uniform vec4 horizon_tint : source_color = vec4(0.72, 0.80, 0.95, 1.0);
uniform float wave_scale = 0.11;
uniform float wave_speed = 0.9;
uniform float wave_strength = 3.2;
uniform float fresnel_power = 3.2;
uniform float fresnel_glow = 0.55;

varying vec3 world_pos;

float wave_h(vec2 p, float t) {
	float h = sin(p.x * 1.0 + t * 0.9) * 0.5;
	h += sin(p.y * 0.83 - t * 0.7) * 0.42;
	h += sin((p.x + p.y) * 1.9 + t * 1.4) * 0.22;
	h += sin((p.x - p.y * 1.3) * 3.1 - t * 1.9) * 0.12;
	return h;
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz * wave_scale;
	float t = TIME * wave_speed;
	float e = 0.06;
	float h = wave_h(p, t);
	float hx = wave_h(p + vec2(e, 0.0), t);
	float hz = wave_h(p + vec2(0.0, e), t);
	vec3 n = normalize(vec3((h - hx) * wave_strength, 1.0, (h - hz) * wave_strength));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), fresnel_power);
	float crest = clamp(h * 0.35 + 0.5, 0.0, 1.0);
	ALBEDO = mix(deep_color.rgb, shallow_color.rgb, crest);
	ROUGHNESS = 0.07;
	METALLIC = 0.0;
	SPECULAR = 0.65;
	EMISSION = horizon_tint.rgb * fres * fresnel_glow + horizon_tint.rgb * 0.03 * crest;
}
