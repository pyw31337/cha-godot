class_name Difficulty
extends RefCounted
## 난이도 4단계 프리셋 + 콤보 단계(차차차 → … → 갓차) + 콤보 스킬 게이트/밸런스 튜닝 상수.
## 밸런스 시뮬레이션(tools/balance_sim.gd)도 이 파일의 상수를 그대로 읽는다.

const ORDER: Array[String] = ["easy", "normal", "hard", "hell"]

const PRESETS := {
	"easy": {
		"label": "쉬움", "emoji": "🌴", "short": "여유로운 해안도로 · 콤보 3.6초", "color": "#3fcf6a",
		"combo_time": 3.6, "graze_width": 1.02, "fuel_burn": 0.88, "lane_snap": 15.0,
		"spawn_base": 1.16, "double_chance": 0.32, "triple_chance": 0.0, "density_ramp": 1.5,
		"traffic_rel": 1.0, "powerup_gap": 0.82, "crash_fuel": 0.78, "score_mult": 0.8,
	},
	"normal": {
		"label": "보통", "emoji": "🏁", "short": "기본 난이도 · 콤보 2.3초", "color": "#ffb21a",
		"combo_time": 2.5, "graze_width": 0.90, "fuel_burn": 1.12, "lane_snap": 19.0,
		"spawn_base": 1.04, "double_chance": 0.66, "triple_chance": 0.10, "density_ramp": 0.82,
		"traffic_rel": 0.93, "powerup_gap": 1.02, "crash_fuel": 1.0, "score_mult": 1.0,
	},
	"hard": {
		"label": "어려움", "emoji": "🔥", "short": "촘촘한 트래픽 · 콤보 1.7초", "color": "#ff6a2a",
		"combo_time": 1.7, "graze_width": 0.74, "fuel_burn": 1.30, "lane_snap": 21.0,
		"spawn_base": 0.80, "double_chance": 0.86, "triple_chance": 0.30, "density_ramp": 0.55,
		"traffic_rel": 0.86, "powerup_gap": 1.16, "crash_fuel": 1.15, "score_mult": 1.3,
	},
	"hell": {
		"label": "지옥", "emoji": "💀", "short": "매드맥스 질주 · 콤보 1.25초", "color": "#c43bff",
		"combo_time": 1.25, "graze_width": 0.66, "fuel_burn": 1.55, "lane_snap": 23.0,
		"spawn_base": 0.68, "double_chance": 0.80, "triple_chance": 0.52, "density_ramp": 0.35,
		"traffic_rel": 0.78, "powerup_gap": 1.30, "crash_fuel": 1.30, "score_mult": 1.7,
	},
}

## ---- 콤보 밸런스 튜닝 (150판 시뮬레이션의 단일 진실 원천) ----
const TUNING := {
	# 콤보 유지 시간 배수 [1~2, 3~4, 5~6, 7+]
	"timer_mults": [1.0, 0.68, 0.45, 0.29],
	"timer_floor": 0.45,
	# 근접 추월 판정: grazeFactor * grazeWidth * comboScale * LANE_W
	"graze_factor": 0.95,
	"graze_combo_scale": [0.95, 0.88, 0.80, 0.72],
	# 무적 변신/터보/공중 묘기 중에는 콤보가 오르지 않는다 (영구 무적 콤보 차단)
	"invincible_no_combo": true,
	"fever_arm": 7,            # 콤보 7(하이퍼차) 도달 시 피버 개방
	"fever_gain_base": 6.0,    # 일반 추월로 차는 피버 게이지
	"fever_gain_tight": 10.0,  # 아슬아슬 추월 가산
	# 하드 밸런스: 탱크/스포츠/연료/점수 캡
	"tank_gap_mult": 4.0,
	"sport_gap_mult": 3.2,
	"tank_cooldown_sec": 45.0,
	"tank_cooldown_m": 1000.0,
	"sport_cooldown_sec": 20.0,
	"sport_cooldown_m": 450.0,
	"tank_time": 5.0,
	"sport_time": 3.5,
	"checkpoint_gap": 420.0,
	"checkpoint_fuel": 10.0,
	"fuel_can_amount": 15.0,
	"fuel_can_chance": 0.03,
	"burn_base": 1.0,
	"burn_speed": 0.022,
	"crash_fuel_scale": 0.6,
	"score_combo_cap": 8.0,
	"score_fever_cap": 10.0,
	"fever_score_mult": 2.0,
	"fever_max_dur": 6.0,
	"fever_one_per_streak": true,
	"fever_speed_mult": 1.14,
	"turbo_time": 3.2,
	"turbo_speed_mult": 1.22,
	"turbo_max": 3,
	"wall_chance_max": 0.50,
	"slalom_chance_max": 0.55,
	"speed_pressure_max": 0.08,
	"combo_7_cap_guard": 0.0,
}

const COMBO_NAMES := ["", "차차차!", "기똥차!", "기가차!", "슈퍼차!", "메가차!", "울트라차!", "하이퍼차!"]
const STAGE_COLORS := [
	"#7fdcff", "#8dff3a", "#b6ff2a", "#25e6ff", "#c04bff", "#ffb21a", "#ff2a1a", "#ff1a0a",
	"#b026ff", "#ffd24a", "#ff2a4a",
]


static func preset(id: String) -> Dictionary:
	if PRESETS.has(id):
		return PRESETS[id]
	return PRESETS["normal"]


static func combo_name(combo: int) -> String:
	if combo <= 0:
		return ""
	if combo <= 7:
		return COMBO_NAMES[combo]
	if combo <= 9:
		return "오메가차!"
	if combo <= 14:
		return "인피니티차!"
	return "갓차!"


static func stage_for_combo(combo: int) -> int:
	## 0 = 평온, 1..7 = 차차차..하이퍼차, 8 = 오메가(8~9), 10 = 인피니티(10~14), 15 = 갓차(15+)
	if combo <= 0:
		return 0
	if combo <= 7:
		return combo
	if combo <= 9:
		return 8
	if combo <= 14:
		return 10
	return 15


static func normalize_stage(stage: int) -> int:
	if stage <= 0:
		return 0
	if stage <= 7:
		return stage
	if stage <= 9:
		return 8
	if stage <= 14:
		return 10
	return 15


static func stage_color(stage: int) -> Color:
	var s := normalize_stage(stage)
	match s:
		0: return Color("#7fdcff")
		8: return Color("#b026ff")
		10: return Color("#ffd24a")
		15: return Color("#ff2a4a")
		_: return Color(STAGE_COLORS[s])


static func combo_bracket(combo: int) -> int:
	if combo <= 2:
		return 0
	if combo <= 4:
		return 1
	if combo <= 6:
		return 2
	return 3


static func combo_timer_for(combo: int, base: float) -> float:
	var c: int = maxi(1, combo)
	var mult: float = float(TUNING["timer_mults"][combo_bracket(c)])
	return maxf(float(TUNING["timer_floor"]), base * mult)


static func is_milestone(combo: int) -> bool:
	return combo == 8 or combo == 10 or combo == 12 or combo == 15 or (combo > 15 and combo % 5 == 0)


static func speed_kmh(speed_ms: float) -> float:
	return speed_ms * 3.6
