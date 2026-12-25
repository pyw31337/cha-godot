shader_type sky;
// 맑디맑은 파란 하늘 → 수평선의 밝은 하늘빛, 태양 글로우, 별(밤).
// fever_mix 로 보랏빛/네온 하늘(제로의 영역)에 부드럽게 전환한다.

uniform vec3 zenith_color : source_color = vec3(0.10, 0.45, 0.95);
uniform vec3 mid_color : source_color = vec3(0.27, 0.68, 1.0);
uniform vec3 horizon_color : source_color = vec3(0.80, 0.94, 1.0);
uniform vec3 ground_color : source_color = vec3(0.55, 0.78, 0.96);
uniform vec3 sun_color : source_color = vec3(1.0, 0.95, 0.72);
uniform vec3 zenith_fever : source_color = vec3(0.055, 0.03, 0.22);
uniform vec3 mid_fever : source_color = vec3(0.20, 0.06, 0.46);
uniform vec3 horizon_fever : source_color = vec3(0.62, 0.16, 0.72);
uniform vec3 sun_fever : source_color = vec3(0.35, 0.95, 1.0);
uniform float fever_mix = 0.0;
uniform float sun_size = 0.045;

void sky() {
	float y = EYEDIR.y;
	vec3 zen = mix(zenith_color, zenith_fever, fever_mix);
	vec3 mid = mix(mid_color, mid_fever, fever_mix);
	vec3 hor = mix(horizon_color, horizon_fever, fever_mix);
	vec3 gnd = mix(ground_color, horizon_fever * 0.55, fever_mix);
	vec3 s_col = mix(sun_color, sun_fever, fever_mix);
	vec3 col;
	if (y >= 0.0) {
		float t = pow(clamp(y, 0.0, 1.0), 0.62);
		col = mix(hor, mid, smoothstep(0.0, 0.42, t));
		col = mix(col, zen, smoothstep(0.34, 1.0, t));
	} else {
		col = mix(hor, gnd, smoothstep(0.0, 0.22, -y));
	}
	// 태양 + 부드러운 후광
	float sd = max(dot(normalize(EYEDIR), normalize(LIGHT0_DIRECTION)), 0.0);
	float disc = smoothstep(1.0 - sun_size * 0.28, 1.0 - sun_size * 0.2, sd);
	float glow = pow(sd, 18.0) * 0.35 + pow(sd, 4.0) * 0.10;
	col += s_col * glow * (1.0 - 0.4 * fever_mix);
	col = mix(col, s_col * 1.25, disc * 0.85);
	// 별 (밤/피버)
	if (y > 0.05) {
		vec3 p = floor(EYEDIR * 90.0);
		float h = fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
		float star = step(0.9975, h) * smoothstep(0.05, 0.35, y);
		col += vec3(1.0, 0.95, 0.85) * star * fever_mix * 1.1;
	}
	COLOR = col;
}
