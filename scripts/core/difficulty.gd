class_name Difficulty
extends RefCounted
## 차차차 v4 난이도 프리셋과 콤보 단계 팔레트.
## 원본: pyw31337/cha src/game/difficulty.ts (값을 그대로 이식 — 웹·Godot 기록이 같은 잣대가 되도록).

const ORDER := ["easy", "normal", "hard", "hell"]
const DEFAULT_ID := "normal"

const LABELS := {
	"easy": "쉬움",
	"normal": "보통",
	"hard": "어려움",
	"hell": "지옥",
}

const EMOJIS := {
	"easy": "🌴",
	"normal": "🏁",
	"hard": "🔥",
	"hell": "💀",
}

const SHORTS := {
	"easy": "여유로운 해안도로 · 콤보 3.6초",
	"normal": "기본 난이도 · 콤보 2.3초",
	"hard": "촘촘한 트래픽 · 콤보 1.7초",
	"hell": "매드맥스 질주 · 콤보 1.25초",
}

## combo_time: 콤보 유지 시간(초)
## graze_width: 아슬아슬 판정 바깥 창(배수, 낮을수록 엄격)
## fuel_burn: 연료 소모 배수
## lane_snap: 차선 이동 추종 계수
## spawn_base: 차량 간격 배수(낮을수록 촘촘)
## double_chance / triple_chance: 2·3대 그룹 확률
## density_ramp: 2대 그룹이 나오기 시작하는 거리(km 단위 아님 — m 기준 진행도)
## traffic_rel: 트래픽 상대 접근 속도
## powerup_gap: 변신 아이템 간격 배수
## crash_fuel: 충돌 연료 피해 배수
## score_mult: 기록 배수(쉬운 난이도로 높은 점수 방지)
const PRESETS := {
	"easy": {
		"id": "easy",
		"label": "쉬움",
		"combo_time": 3.6,
		"graze_width": 1.02,
		"fuel_burn": 0.88,
		"lane_snap": 15.0,
		"spawn_base": 1.14,
		"double_chance": 0.34,
		"triple_chance": 0.0,
		"density_ramp": 1.5,
		"traffic_rel": 1.0,
		"powerup_gap": 0.82,
		"crash_fuel": 0.78,
		"score_mult": 0.8,
	},
	"normal": {
		"id": "normal",
		"label": "보통",
		"combo_time": 2.3,
		"graze_width": 0.84,
		"fuel_burn": 1.12,
		"lane_snap": 19.0,
		"spawn_base": 0.9,
		"double_chance": 0.8,
		"triple_chance": 0.1,
		"density_ramp": 0.82,
		"traffic_rel": 0.93,
		"powerup_gap": 1.02,
		"crash_fuel": 1.0,
		"score_mult": 1.0,
	},
	"hard": {
		"id": "hard",
		"label": "어려움",
		"combo_time": 1.7,
		"graze_width": 0.74,
		"fuel_burn": 1.3,
		"lane_snap": 21.0,
		"spawn_base": 0.78,
		"double_chance": 0.86,
		"triple_chance": 0.3,
		"density_ramp": 0.55,
		"traffic_rel": 0.86,
		"powerup_gap": 1.16,
		"crash_fuel": 1.15,
		"score_mult": 1.3,
	},
	"hell": {
		"id": "hell",
		"label": "지옥",
		"combo_time": 1.25,
		"graze_width": 0.66,
		"fuel_burn": 1.55,
		"lane_snap": 23.0,
		"spawn_base": 0.66,
		"double_chance": 0.8,
		"triple_chance": 0.55,
		"density_ramp": 0.35,
		"traffic_rel": 0.78,
		"powerup_gap": 1.3,
		"crash_fuel": 1.3,
		"score_mult": 1.7,
	},
}

## Stage 0(맑은 해안) → 7(하이퍼차 · 제로의 영역).
const STAGE_PALETTE := [
	{"stage": 0, "main": "7fdcff", "alt": "ffffff", "core": "ffffff", "label": "COAST"},
	{"stage": 1, "main": "8dff3a", "alt": "d8ff4a", "core": "ffffff", "label": "차차차"},
	{"stage": 2, "main": "b6ff2a", "alt": "5dff8a", "core": "ffffff", "label": "기똥차"},
	{"stage": 3, "main": "25e6ff", "alt": "3f8dff", "core": "dffbff", "label": "기가차"},
	{"stage": 4, "main": "c04bff", "alt": "ff3fd0", "core": "fff0ff", "label": "슈퍼차"},
	{"stage": 5, "main": "ffb21a", "alt": "ff6a1a", "core": "fff6c8", "label": "메가차"},
	{"stage": 6, "main": "ff2a1a", "alt": "ff7a1a", "core": "ffffff", "label": "울트라차"},
	{"stage": 7, "main": "ff1a0a", "alt": "ffb21a", "core": "ffffff", "label": "하이퍼차"},
]

## v4: 7단계 콤보 등급 외침 — index = min(7, combo)
const COMBO_NAMES := ["", "차차차!", "기똥차!", "기가차!", "슈퍼차!", "메가차!", "울트라차!", "하이퍼차!"]

const STAGE_RAIL_LABELS := ["", "차차차", "기똥차", "기가차", "슈퍼차", "메가차", "울트라차", "하이퍼차"]


static func is_valid(id: String) -> bool:
	return PRESETS.has(id)


static func get_preset(id: String) -> Dictionary:
	if PRESETS.has(id):
		return PRESETS[id]
	return PRESETS[DEFAULT_ID]


static func label_of(id: String) -> String:
	return LABELS.get(id, LABELS[DEFAULT_ID])


static func short_of(id: String) -> String:
	return SHORTS.get(id, SHORTS[DEFAULT_ID])


static func stage_for_combo(combo: int) -> int:
	return clampi(combo, 0, 7)


static func combo_grade(combo: int) -> int:
	return clampi(combo, 0, 7)


static func combo_name(combo: int) -> String:
	return COMBO_NAMES[clampi(combo, 0, 7)]


static func stage_palette(stage: int) -> Dictionary:
	var s := clampi(stage, 0, 7)
	var src: Dictionary = STAGE_PALETTE[s]
	return {
		"stage": s,
		"main": Color(src["main"]),
		"alt": Color(src["alt"]),
		"core": Color(src["core"]),
		"label": src["label"],
	}


static func stage_rail_text(stage: int, combo: int) -> String:
	var s := clampi(stage, 0, 7)
	return "FEVER ×%d   COMBO ×%d   %s!" % [combo, combo, String(STAGE_RAIL_LABELS[s]).to_upper()]
