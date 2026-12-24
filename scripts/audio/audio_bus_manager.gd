extends Node
## 자동 로드 싱글턴 "AudioBusManager".
## Master / BGM / SFX / Voice / Combo 개별 버스 볼륨과
## 7단계 콤보 격양 보이스(pitch_scale 1.0 → 1.25), 응원 보이스 쿨다운을 맡는다.
## 원본: pyw31337/cha src/game/audio.ts (COMBO_GRADE_SPEC · VOICE_SPEC 이식).

const BUS_BGM := "BGM"
const BUS_SFX := "SFX"
const BUS_VOICE := "Voice"
const BUS_COMBO := "Combo"
const BUS_NAMES := [BUS_BGM, BUS_SFX, BUS_VOICE, BUS_COMBO]

## "박서준!" 응원은 큰 순간에만 — 같은 응원 보이스를 9초 안에 다시 틀지 않는다.
const VOICE_MIN_GAP_SEC := 9.0
## 콤보 등급 외침은 새 등급이 나오면 이전 것을 끊고 바로 이어 간다.
const COMBO_VOICE_MIN_GAP_SEC := 0.9

## kind → {file, text, priority}
const VOICE_SPEC := {
	"combo1": {"file": "res://assets/audio/voice/voice-1-seojun.mp3", "text": "박서준!", "priority": 1},
	"combo2": {"file": "res://assets/audio/voice/voice-2-well.mp3", "text": "박서준 잘한다!", "priority": 2},
	"combo3": {"file": "res://assets/audio/voice/voice-3-chachacha.mp3", "text": "박서준 차차차!", "priority": 3},
	"combo4": {"file": "res://assets/audio/voice/voice-4-giga.mp3", "text": "박서준 기가차!", "priority": 4},
	"combo5": {"file": "res://assets/audio/voice/voice-5-giddong.mp3", "text": "박서준 기똥차!", "priority": 5},
	"combo6": {"file": "res://assets/audio/voice/voice-6-daedan.mp3", "text": "박서준 대단차!", "priority": 6},
	"combo7": {"file": "res://assets/audio/voice/voice-7-legend.mp3", "text": "박서준 전설차!", "priority": 7},
	"cp": {"file": "res://assets/audio/voice/voice-cp-best.mp3", "text": "박서준 최고!", "priority": 8},
	"turbo": {"file": "res://assets/audio/voice/voice-turbo-go.mp3", "text": "가자 박서준!", "priority": 7},
}

## v4 콤보 등급 7단계 외침 — 등급이 오를수록 빠르고 야무지게(presence·echo 상승은 Phase 1 오디오 버스 이펙트에서 적용)
const COMBO_GRADE_SPEC := [
	{"grade": 1, "file": "res://assets/audio/combo/combo-1-chachacha.mp3", "text": "차차차!", "rate": 1.0, "gain": 1.0, "echo": 0.1, "presence_db": 1.5},
	{"grade": 2, "file": "res://assets/audio/combo/combo-2-giddong.mp3", "text": "기똥차!", "rate": 1.04, "gain": 1.04, "echo": 0.14, "presence_db": 2.6},
	{"grade": 3, "file": "res://assets/audio/combo/combo-3-giga.mp3", "text": "기가차!", "rate": 1.08, "gain": 1.08, "echo": 0.19, "presence_db": 3.8},
	{"grade": 4, "file": "res://assets/audio/combo/combo-4-super.mp3", "text": "슈퍼차!", "rate": 1.12, "gain": 1.12, "echo": 0.24, "presence_db": 5.0},
	{"grade": 5, "file": "res://assets/audio/combo/combo-5-mega.mp3", "text": "메가차!", "rate": 1.16, "gain": 1.16, "echo": 0.29, "presence_db": 6.2},
	{"grade": 6, "file": "res://assets/audio/combo/combo-6-ultra.mp3", "text": "울트라차!", "rate": 1.2, "gain": 1.2, "echo": 0.34, "presence_db": 7.4},
	{"grade": 7, "file": "res://assets/audio/combo/combo-7-hyper.mp3", "text": "하이퍼차!", "rate": 1.25, "gain": 1.26, "echo": 0.4, "presence_db": 8.8},
]

## v0.2.0: 고품질 BGM 2곡(주행·피버) — 루프 재생 + 피버 전환 크로스페이드.
const BGM_RACE_PATH := "res://assets/audio/bgm/bgm-race.mp3"
const BGM_FEVER_PATH := "res://assets/audio/bgm/bgm-fever.mp3"
const BGM_FADE_SEC := 1.0

var _settings: Dictionary = {}
var _stream_cache: Dictionary = {}
var _bgm_players: Array[AudioStreamPlayer] = []
var _bgm_active: int = -1
var _bgm_track: String = ""
var _bgm_fever_active: bool = false
var _bgm_tween: Tween
var _sfx_players: Array[AudioStreamPlayer] = []
var _voice_player: AudioStreamPlayer
var _combo_player: AudioStreamPlayer
var _last_voice_at: Dictionary = {}
var _last_combo_grade_at: float = -100.0
var _combo_voice_log: Array[Dictionary] = []
var _voice_log: Array[Dictionary] = []
var _sfx_cursor: int = 0


func _enter_tree() -> void:
	_ensure_buses()


func _ready() -> void:
	_ensure_players()
	_settings = SettingsStore.snapshot()
	apply_settings(_settings)
	if not SettingsStore.changed.is_connected(_on_settings_changed):
		SettingsStore.changed.connect(_on_settings_changed)


func bus_index(bus_name: String) -> int:
	return AudioServer.get_bus_index(bus_name)


func apply_settings(settings: Dictionary) -> void:
	_settings = settings.duplicate(true)
	var muted := bool(_settings.get("muted", false))
	_set_bus(BUS_BGM, float(_settings.get("bgm_vol", 0.6)), bool(_settings.get("bgm", true)), muted)
	_set_bus(BUS_SFX, float(_settings.get("sfx_vol", 0.9)), bool(_settings.get("sfx", true)), muted)
	_set_bus(BUS_VOICE, float(_settings.get("voice_vol", 0.75)), bool(_settings.get("voice", true)), muted)
	_set_bus(BUS_COMBO, float(_settings.get("combo_vol", 0.9)), bool(_settings.get("combo_voice", true)), muted)
	AudioServer.set_bus_mute(0, muted)


func combo_grade_spec(grade: int) -> Dictionary:
	var idx := clampi(grade, 1, 7) - 1
	return COMBO_GRADE_SPEC[idx]


## 7단계 콤보 외침. 등급이 바뀌면 이전 외침을 끊고 새로 틀며, 0.9초 안 재생은 막는다.
func play_combo_grade(grade: int, combo: int = 0) -> bool:
	if not _combo_voice_enabled():
		return false
	if grade < 1:
		return false
	var now := _now()
	if now - _last_combo_grade_at < COMBO_VOICE_MIN_GAP_SEC:
		return false
	var spec := combo_grade_spec(grade)
	var stream := _load_stream(String(spec["file"]))
	if stream == null:
		return false
	_last_combo_grade_at = now
	_combo_player.stop()
	_combo_player.stream = stream
	_combo_player.bus = BUS_COMBO
	_combo_player.pitch_scale = float(spec["rate"])
	_combo_player.volume_db = linear_to_db(float(spec["gain"]))
	_combo_player.play()
	_combo_voice_log.append({
		"grade": int(spec["grade"]),
		"text": String(spec["text"]),
		"rate": float(spec["rate"]),
		"combo": combo,
		"at": now,
		"file": String(spec["file"]),
	})
	if _combo_voice_log.size() > 64:
		_combo_voice_log.pop_front()
	return true


## 박서준 응원 보이스. kind 는 VOICE_SPEC 키. 같은 종류는 9초 쿨다운.
func play_voice(kind: String) -> bool:
	if not _voice_enabled():
		return false
	if not VOICE_SPEC.has(kind):
		return false
	var now := _now()
	var last := float(_last_voice_at.get(kind, -1000.0))
	if now - last < VOICE_MIN_GAP_SEC:
		return false
	if _voice_player.playing and _voice_player.get_meta("priority", 0) > int(VOICE_SPEC[kind]["priority"]):
		return false
	var spec: Dictionary = VOICE_SPEC[kind]
	var stream := _load_stream(String(spec["file"]))
	if stream == null:
		return false
	_last_voice_at[kind] = now
	_voice_player.stop()
	_voice_player.stream = stream
	_voice_player.bus = BUS_VOICE
	_voice_player.pitch_scale = 1.0
	_voice_player.volume_db = 0.0
	_voice_player.set_meta("priority", int(spec["priority"]))
	_voice_player.play()
	_voice_log.append({"kind": kind, "text": String(spec["text"]), "at": now})
	if _voice_log.size() > 64:
		_voice_log.pop_front()
	return true


## 짧은 효과음 스트림을 SFX 버스에서 재생한다(무거운 효과음은 Phase 1 사운드 뱅크로).
func play_sfx_stream(stream: AudioStream, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	if stream == null or not _sfx_enabled():
		return
	if _sfx_players.is_empty():
		return
	var player := _sfx_players[_sfx_cursor % _sfx_players.size()]
	_sfx_cursor += 1
	player.stop()
	player.stream = stream
	player.bus = BUS_SFX
	player.volume_db = volume_db
	player.pitch_scale = pitch
	player.play()


## 주행("race") 또는 피버("fever") BGM 트랙을 루프 재생한다. 이미 그 트랙이면 유지.
func play_bgm_track(track: String = "race") -> void:
	var want := track if track in ["race", "fever"] else "race"
	_bgm_fever_active = want == "fever"
	if _bgm_players.is_empty():
		_ensure_players()
	if _bgm_track == want and _bgm_active >= 0 and _bgm_players[_bgm_active].playing:
		return
	var path := BGM_FEVER_PATH if want == "fever" else BGM_RACE_PATH
	var stream := _load_bgm_stream(path)
	if stream == null:
		return
	var next := 0
	if _bgm_active >= 0:
		next = (_bgm_active + 1) % _bgm_players.size()
	var old: AudioStreamPlayer = _bgm_players[_bgm_active] if _bgm_active >= 0 else null
	var np: AudioStreamPlayer = _bgm_players[next]
	np.stream = stream
	np.bus = BUS_BGM
	np.volume_db = -60.0
	np.play()
	if _bgm_tween != null and _bgm_tween.is_valid():
		_bgm_tween.kill()
	_bgm_tween = create_tween().set_parallel(true)
	_bgm_tween.tween_property(np, "volume_db", 0.0, BGM_FADE_SEC).set_trans(Tween.TRANS_SINE)
	if old != null and old != np:
		_bgm_tween.tween_property(old, "volume_db", -60.0, BGM_FADE_SEC).set_trans(Tween.TRANS_SINE)
		_bgm_tween.chain().tween_callback(old.stop)
	_bgm_active = next
	_bgm_track = want


## 피버 진입/이탈 — 주행 BGM ↔ 피버 BGM 크로스페이드.
func set_fever(active: bool) -> void:
	if active:
		if _bgm_track != "fever":
			play_bgm_track("fever")
	elif _bgm_track == "fever":
		play_bgm_track("race")


func stop_bgm(fade: bool = true) -> void:
	_bgm_track = ""
	_bgm_fever_active = false
	if _bgm_tween != null and _bgm_tween.is_valid():
		_bgm_tween.kill()
	if not fade:
		for p in _bgm_players:
			p.stop()
			p.volume_db = -60.0
		_bgm_active = -1
		return
	_bgm_tween = create_tween().set_parallel(true)
	for p in _bgm_players:
		_bgm_tween.tween_property(p, "volume_db", -60.0, BGM_FADE_SEC * 0.6).set_trans(Tween.TRANS_SINE)
	_bgm_tween.chain().tween_callback(_stop_all_bgm)
	_bgm_active = -1


func _stop_all_bgm() -> void:
	for p in _bgm_players:
		p.stop()


func bgm_track() -> String:
	return _bgm_track


func play_bgm(stream: AudioStream) -> void:
	if stream == null:
		return
	if _bgm_players.is_empty():
		_ensure_players()
	var p: AudioStreamPlayer = _bgm_players[0]
	p.stream = stream
	p.bus = BUS_BGM
	p.volume_db = 0.0
	if not p.playing:
		p.play()
	_bgm_active = 0
	_bgm_track = "custom"


func get_combo_voice_log() -> Array[Dictionary]:
	return _combo_voice_log.duplicate(true)


func get_voice_log() -> Array[Dictionary]:
	return _voice_log.duplicate(true)


func _on_settings_changed(settings: Dictionary) -> void:
	apply_settings(settings)


func _combo_voice_enabled() -> bool:
	return bool(_settings.get("combo_voice", true)) and not bool(_settings.get("muted", false))


func _voice_enabled() -> bool:
	return bool(_settings.get("voice", true)) and not bool(_settings.get("muted", false))


func _sfx_enabled() -> bool:
	return bool(_settings.get("sfx", true)) and not bool(_settings.get("muted", false))


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


func _ensure_buses() -> void:
	for bus_name in BUS_NAMES:
		if AudioServer.get_bus_index(bus_name) != -1:
			continue
		AudioServer.add_bus()
		var idx := AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx, bus_name)
		AudioServer.set_bus_send(idx, "Master")


func _ensure_players() -> void:
	if _bgm_players.is_empty():
		for i in 2:
			var bp := AudioStreamPlayer.new()
			bp.name = "BgmPlayer%d" % i
			bp.volume_db = -60.0
			add_child(bp)
			_bgm_players.append(bp)
	if _voice_player == null:
		_voice_player = AudioStreamPlayer.new()
		_voice_player.name = "VoicePlayer"
		add_child(_voice_player)
	if _combo_player == null:
		_combo_player = AudioStreamPlayer.new()
		_combo_player.name = "ComboPlayer"
		add_child(_combo_player)
	if _sfx_players.is_empty():
		for i in 4:
			var p := AudioStreamPlayer.new()
			p.name = "SfxPlayer%d" % i
			add_child(p)
			_sfx_players.append(p)


func _set_bus(bus_name: String, linear_volume: float, enabled: bool, master_muted: bool) -> void:
	var idx := bus_index(bus_name)
	if idx == -1:
		return
	var v := clampf(linear_volume, 0.0, 1.0)
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(v, 0.0001)))
	AudioServer.set_bus_mute(idx, master_muted or not enabled)


func _load_bgm_stream(path: String) -> AudioStream:
	if _stream_cache.has(path + "#loop"):
		return _stream_cache[path + "#loop"]
	var res := _load_stream(path)
	if res == null:
		return null
	if res is AudioStreamMP3:
		(res as AudioStreamMP3).loop = true
	elif res is AudioStreamOggVorbis:
		(res as AudioStreamOggVorbis).loop = true
	_stream_cache[path + "#loop"] = res
	return res


func _load_stream(path: String) -> AudioStream:
	if _stream_cache.has(path):
		return _stream_cache[path]
	if not ResourceLoader.exists(path):
		push_warning("AudioBusManager: missing stream %s" % path)
		return null
	var res := load(path)
	if res is AudioStream:
		_stream_cache[path] = res
		return res
	return null
