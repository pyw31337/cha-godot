extends Node
## SettingsStore (autoload) — 설정·최고기록 영구 저장.
## user://settings.cfg (ConfigFile): 볼륨 4종, 난이도, 닉네임
## user://records.json: 최고 점수/거리/최고콤보/코인/플레이 수

signal changed

const CFG_PATH := "user://settings.cfg"
const RECORD_PATH := "user://records.json"
const DEFAULTS := {
	"master": 0.9,
	"bgm": 0.55,
	"sfx": 0.85,
	"voice": 0.95,
	"difficulty": "normal",
	"nickname": "박서준",
	"shake": 1.0,
	"quality": 1, # 1 = 고화질(MSAA·그림자), 0 = 절전
}

var _cfg := ConfigFile.new()
var _values: Dictionary = {}
var _records: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load()


func _load() -> void:
	var err := _cfg.load(CFG_PATH)
	_values = DEFAULTS.duplicate(true)
	if err == OK:
		for key in DEFAULTS.keys():
			var v: Variant = _cfg.get_value("settings", key, DEFAULTS[key])
			if typeof(v) == typeof(DEFAULTS[key]) or (typeof(DEFAULTS[key]) == TYPE_FLOAT and typeof(v) == TYPE_INT):
				_values[key] = v
			elif typeof(DEFAULTS[key]) == TYPE_STRING:
				_values[key] = String(v)
			elif typeof(DEFAULTS[key]) == TYPE_FLOAT:
				_values[key] = float(v)
			elif typeof(DEFAULTS[key]) == TYPE_INT:
				_values[key] = int(v)
	_records = _load_records()


func _load_records() -> Dictionary:
	var base := {"best": 0, "best_distance": 0, "best_combo": 0, "coins": 0, "plays": 0, "best_rank": 0}
	if FileAccess.file_exists(RECORD_PATH):
		var f := FileAccess.open(RECORD_PATH, FileAccess.READ)
		if f != null:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary:
				for key in base.keys():
					if parsed.has(key):
						base[key] = int(parsed[key])
	return base


func get_value(key: String, fallback: Variant = null) -> Variant:
	if _values.has(key):
		return _values[key]
	return fallback


func set_value(key: String, value: Variant) -> void:
	_values[key] = value
	_cfg.set_value("settings", key, value)
	_cfg.save(CFG_PATH)
	changed.emit()


func difficulty_id() -> String:
	return String(_values.get("difficulty", "normal"))


func cycle_difficulty(dir: int) -> String:
	var order: Array = Difficulty.ORDER
	var idx: int = order.find(difficulty_id())
	if idx < 0:
		idx = 1
	idx = (idx + dir + order.size()) % order.size()
	set_value("difficulty", order[idx])
	return order[idx]


func records() -> Dictionary:
	return _records.duplicate(true)


func record_run(score: int, distance: int, max_combo: int, coins: int) -> Dictionary:
	## 이번 판 기록을 반영하고 "최고 점수 갱신 여부" 등을 돌려준다.
	var out := {"new_best": false, "prev_best": int(_records.get("best", 0)), "plays": int(_records.get("plays", 0)) + 1}
	_records["plays"] = out["plays"]
	_records["coins"] = int(_records.get("coins", 0)) + coins
	if score > int(_records.get("best", 0)):
		_records["best"] = score
		out["new_best"] = true
	if distance > int(_records.get("best_distance", 0)):
		_records["best_distance"] = distance
	if max_combo > int(_records.get("best_combo", 0)):
		_records["best_combo"] = max_combo
	_save_records()
	return out


func _save_records() -> void:
	var f := FileAccess.open(RECORD_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(_records, "  "))


func reset_records() -> void:
	_records = {"best": 0, "best_distance": 0, "best_combo": 0, "coins": 0, "plays": 0, "best_rank": 0}
	_save_records()
