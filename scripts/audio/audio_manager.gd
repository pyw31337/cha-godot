extends Node
## AudioBusManager (autoload) — BGM 2트랙 크로스페이드 · SFX 풀 · 보이스/콤보 보이스 · 개별 볼륨(마스터/BGM/SFX/보이스).
## 설정은 SettingsStore.user://settings.cfg 에 저장되고 changed 시그널로 즉시 반영된다.

const BGM_RACE := "res://assets/audio/bgm/bgm-race.mp3"
const BGM_FEVER := "res://assets/audio/bgm/bgm-fever.mp3"
const SFX_DIR := "res://assets/audio/sfx/"
const VOICE_DIR := "res://assets/audio/voice/"
const COMBO_DIR := "res://assets/audio/combo/"

const COMBO_FILES := ["combo-1-chachacha.mp3", "combo-2-giddong.mp3", "combo-3-giga.mp3", "combo-4-super.mp3",
	"combo-5-mega.mp3", "combo-6-ultra.mp3", "combo-7-hyper.mp3"]
const VOICE_FILES := {
	"start": "voice-1-seojun.mp3", "good": "voice-2-well.mp3", "chachacha": "voice-3-chachacha.mp3",
	"giga": "voice-4-giga.mp3", "giddong": "voice-5-giddong.mp3", "daedan": "voice-6-daedan.mp3",
	"legend": "voice-7-legend.mp3", "cp": "voice-cp-best.mp3", "turbo": "voice-turbo-go.mp3",
}

var _bgm_race: AudioStreamPlayer
var _bgm_fever: AudioStreamPlayer
var _fever_on: bool = false
var _bgm_started: bool = false
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_next: int = 0
var _voice_player: AudioStreamPlayer
var _combo_player: AudioStreamPlayer
var _sfx_cache: Dictionary = {}
var _voice_cache: Dictionary = {}
var _combo_cache: Array[AudioStream] = []
var _last_combo_grade: int = 0
var _last_combo_at: float = -10.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_bgm_race = _make_player("BGM")
	_bgm_fever = _make_player("BGM")
	_voice_player = _make_player("Voice")
	_combo_player = _make_player("Combo")
	for i in 10:
		_sfx_pool.append(_make_player("SFX"))
	_load_stream_async()
	SettingsStore.changed.connect(apply_volumes)
	apply_volumes()


func _make_player(bus: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = "Master"
	p.name = "P_" + bus
	add_child(p)
	return p


func _load_stream_async() -> void:
	var race_stream: AudioStream = _load_audio(BGM_RACE)
	var fever_stream: AudioStream = _load_audio(BGM_FEVER)
	if race_stream != null:
		_set_loop(race_stream)
		_bgm_race.stream = race_stream
	if fever_stream != null:
		_set_loop(fever_stream)
		_bgm_fever.stream = fever_stream
	for i in COMBO_FILES.size():
		var s: AudioStream = _load_audio(COMBO_DIR + COMBO_FILES[i])
		if s != null:
			_combo_cache.append(s)
	for key in VOICE_FILES.keys():
		var s2: AudioStream = _load_audio(VOICE_DIR + String(VOICE_FILES[key]))
		if s2 != null:
			_voice_cache[key] = s2
	for nm in ["turbo", "coin", "fuel", "jump", "land", "crash", "skid", "slice", "cannon", "explode",
			"checkpoint", "combo", "break", "fever", "click", "count", "start", "transform", "stunt"]:
		var s3: AudioStream = _load_audio(SFX_DIR + "sfx_%s.wav" % nm)
		if s3 != null:
			_sfx_cache[nm] = s3


func _load_audio(path: String) -> AudioStream:
	if ResourceLoader.exists(path):
		var res: Resource = load(path)
		if res is AudioStream:
			return res as AudioStream
	return null


func _set_loop(s: AudioStream) -> void:
	if s is AudioStreamMP3:
		(s as AudioStreamMP3).loop = true
	elif s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = true


func _db(vol: float, master: float) -> float:
	var v: float = clampf(vol * master, 0.0001, 1.0)
	return linear_to_db(v) if v > 0.001 else -80.0


func apply_volumes() -> void:
	var master: float = float(SettingsStore.get_value("master", 0.9))
	_bgm_race.volume_db = _db(float(SettingsStore.get_value("bgm", 0.55)), master)
	_bgm_fever.volume_db = _db(float(SettingsStore.get_value("bgm", 0.55)), master)
	_voice_player.volume_db = _db(float(SettingsStore.get_value("voice", 0.95)), master)
	_combo_player.volume_db = _db(float(SettingsStore.get_value("voice", 0.95)), master)
	for p in _sfx_pool:
		p.volume_db = _db(float(SettingsStore.get_value("sfx", 0.85)), master)


# ---------------------------------------------------------------- BGM

func play_bgm_race(restart: bool = true) -> void:
	if _bgm_race.stream == null:
		return
	if _fever_on:
		set_fever(false)
	_bgm_started = true
	if restart or not _bgm_race.playing:
		_bgm_race.play()


func set_fever(on: bool) -> void:
	if _fever_on == on:
		return
	_fever_on = on
	if on and _bgm_fever.stream != null:
		_bgm_fever.volume_db = -50.0
		_bgm_fever.play()
		var tw := create_tween().set_parallel(true)
		tw.tween_property(_bgm_fever, "volume_db", _db(float(SettingsStore.get_value("bgm", 0.55)), float(SettingsStore.get_value("master", 0.9))), 0.6)
		tw.tween_property(_bgm_race, "volume_db", -50.0, 0.6)
		tw.chain().tween_callback(func() -> void: _bgm_race.stop())
	elif not on:
		if _bgm_race.stream != null and _bgm_started:
			_bgm_race.play()
			var tw2 := create_tween().set_parallel(true)
			tw2.tween_property(_bgm_race, "volume_db", _db(float(SettingsStore.get_value("bgm", 0.55)), float(SettingsStore.get_value("master", 0.9))), 0.8)
			tw2.tween_property(_bgm_fever, "volume_db", -50.0, 0.8)
			tw2.chain().tween_callback(func() -> void: _bgm_fever.stop())


func set_paused(paused: bool) -> void:
	_bgm_race.stream_paused = paused
	_bgm_fever.stream_paused = paused


func stop_bgm() -> void:
	_bgm_started = false
	_fever_on = false
	_bgm_race.stop()
	_bgm_fever.stop()


func duck_bgm(amount: float) -> void:
	## 일시정지 등에서 BGM 볼륨을 잠시 낮춘다
	var base: float = _db(float(SettingsStore.get_value("bgm", 0.55)), float(SettingsStore.get_value("master", 0.9)))
	_bgm_race.volume_db = base + (-12.0 if amount >= 0.5 else 0.0)
	_bgm_fever.volume_db = base + (-12.0 if amount >= 0.5 else 0.0)


# ---------------------------------------------------------------- SFX / Voice

func play_sfx(nm: String, pitch: float = 1.0, pitch_jitter: float = 0.0) -> void:
	if not _sfx_cache.has(nm):
		return
	var p: AudioStreamPlayer = _sfx_pool[_sfx_next]
	_sfx_next = (_sfx_next + 1) % _sfx_pool.size()
	p.stream = _sfx_cache[nm]
	p.pitch_scale = maxf(0.3, pitch + randf_range(-pitch_jitter, pitch_jitter))
	p.play()


func play_voice(key: String, pitch: float = 1.0) -> void:
	if not _voice_cache.has(key):
		return
	_voice_player.stream = _voice_cache[key]
	_voice_player.pitch_scale = pitch
	_voice_player.play()


func play_combo_voice(grade: int) -> void:
	## grade 1..7 → 차차차..하이퍼차 보이스. 너무 잦은 재생은 0.6초 간격으로 제한.
	var now: float = float(Time.get_ticks_msec()) / 1000.0
	if now - _last_combo_at < 0.55:
		return
	_last_combo_at = now
	if _combo_cache.is_empty():
		return
	var idx: int = clampi(grade - 1, 0, _combo_cache.size() - 1)
	_combo_player.stream = _combo_cache[idx]
	_combo_player.pitch_scale = 1.0 + 0.03 * float(maxi(0, grade - 5))
	_combo_player.play()


func play_fever_beyond() -> void:
	## 오메가/인피니티/갓차 전용 — 하이퍼차(7) 보이스를 살짝 높은 톤으로
	if _combo_cache.is_empty():
		return
	_combo_player.stream = _combo_cache[_combo_cache.size() - 1]
	_combo_player.pitch_scale = 1.16
	_combo_player.play()
