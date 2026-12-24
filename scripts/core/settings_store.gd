extends Node
## 자동 로드 싱글턴 "SettingsStore".
## 설정(볼륨·난이도·표시·닉네임)을 user://chacha_settings.cfg 에 저장하고
## 변경 시 changed 시그널로 화면·오디오 버스에 알린다.
## 원본: pyw31337/cha src/game/settings.ts (키 이름과 기본값 유지).

signal changed(settings: Dictionary)

const SAVE_PATH := "user://chacha_settings.cfg"
const SECTION := "settings"

const DEFAULTS := {
	"bgm": true,
	"sfx": true,
	"voice": true,
	"combo_voice": true,
	"bgm_vol": 0.6,
	"sfx_vol": 0.9,
	"voice_vol": 0.75,
	"combo_vol": 0.9,
	"muted": false,
	"difficulty": "normal",
	"vsync": true,
	"max_fps": 60,
	"nickname": "박서준",
}

const DIFFICULTY_IDS := ["easy", "normal", "hard", "hell"]
const FPS_CHOICES := [30, 60, 120]

var current: Dictionary = {}


func _enter_tree() -> void:
	InputSetup.ensure_actions()
	_load()


func _ready() -> void:
	apply_display()


func snapshot() -> Dictionary:
	return current.duplicate(true)


func get_value(key: String, fallback = null):
	if current.has(key):
		return current[key]
	if DEFAULTS.has(key):
		return DEFAULTS[key]
	return fallback


func set_value(key: String, value) -> void:
	var sanitized = _sanitize(key, value)
	if current.get(key) == sanitized:
		return
	current[key] = sanitized
	_save()
	if key in ["vsync", "max_fps"]:
		apply_display()
	changed.emit(snapshot())


func reset_defaults() -> void:
	current = DEFAULTS.duplicate(true)
	_save()
	apply_display()
	changed.emit(snapshot())


func cycle_difficulty(step: int = 1) -> String:
	var idx := DIFFICULTY_IDS.find(String(current["difficulty"]))
	if idx < 0:
		idx = 1
	idx = wrapi(idx + step, 0, DIFFICULTY_IDS.size())
	set_value("difficulty", DIFFICULTY_IDS[idx])
	return DIFFICULTY_IDS[idx]


func apply_display() -> void:
	var vsync_on := bool(current.get("vsync", true))
	DisplayServer.window_set_vsync_mode(
		DisplayServer.VSYNC_ENABLED if vsync_on else DisplayServer.VSYNC_DISABLED
	)
	Engine.max_fps = int(current.get("max_fps", 60))


func _load() -> void:
	current = DEFAULTS.duplicate(true)
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	for key in DEFAULTS.keys():
		if cfg.has_section_key(SECTION, key):
			current[key] = _sanitize(key, cfg.get_value(SECTION, key))


func _save() -> void:
	var cfg := ConfigFile.new()
	for key in current.keys():
		cfg.set_value(SECTION, key, current[key])
	cfg.save(SAVE_PATH)


func _sanitize(key: String, value):
	match key:
		"bgm", "sfx", "voice", "combo_voice", "muted", "vsync":
			return bool(value)
		"bgm_vol", "sfx_vol", "voice_vol", "combo_vol":
			return clampf(float(value), 0.0, 1.0)
		"difficulty":
			var id := String(value)
			return id if id in DIFFICULTY_IDS else DEFAULTS["difficulty"]
		"max_fps":
			var fps := int(value)
			return fps if fps in FPS_CHOICES else DEFAULTS["max_fps"]
		"nickname":
			var nick := String(value).strip_edges().replace("\n", " ").replace("\t", " ")
			if nick.length() > 12:
				nick = nick.substr(0, 12)
			return nick if nick != "" else DEFAULTS["nickname"]
	return value
