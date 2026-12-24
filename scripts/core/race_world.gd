extends Node3D
## RaceWorld — 5차선 해안도로 주행 씬(v0.2.0 고폴리 PBR).
## 환경(ACES 톤매핑 + HDRI 스카이 반사 + Glow/Bloom)·도로·고폴리 소품(RaceStage)·플레이어 화이트 SUV·
## 고폴리 트래픽·콤보 분위기·커스텀 HUD·리더보드·BGM 크로스페이드.
## 원본 수치: pyw31337/cha src/game/sim.ts (차선 2.45m·속도 24→58·연료·아슬아슬 판정).

const LANE_WIDTH := 2.45
const ROAD_HALF := 7.375
const ROAD_WIDTH := 15.5
const ROAD_LENGTH := 260.0
const ROAD_START_Z := 14.0
const SUB_STEP_METRES := 0.8

const CAMERA_OFFSET := Vector3(0.0, 4.9, 9.6)
const CAMERA_LOOK_AHEAD := 7.0
const CAMERA_SMOOTH := 7.0
const BASE_FOV := 68.0

const COUNTDOWN_SECONDS := 3.4
const COUNTDOWN_GO_AT := 0.7
const CRASH_FUEL_DAMAGE := 18.0
const RAMP_JUMP_SCALE := 1.45
const RAMP_POINTS := 150
const FEVER_SCORE_MULT := 2.5
const CALL_FADE_SECONDS := 0.35

const TITLE_SCENE := "res://scenes/title.tscn"
const HUD_SCENE := "res://scenes/hud.tscn"
const HDRI_DIR := "res://assets/hdri/"

## 콤보 ×10·×15·×20… 응원 보이스 슬롯(웹 v4 COMBO_VOICE 와 동일)
const COMBO_VOICE_SLOTS := ["combo1", "combo1", "combo2", "combo3", "combo4", "combo5", "combo6", "combo7"]

var preset: Dictionary = Difficulty.get_preset("normal")
var state: String = "countdown"
var countdown: float = COUNTDOWN_SECONDS
var distance: float = 0.0
var points: float = 0.0
var combo: int = 0
var combo_best: int = 0
var combo_left: float = 0.0
var combo_timer_max: float = 2.3
var passes: int = 0
var fever: bool = false
var fever_gauge: float = 0.0
var fever_arm: int = 4
var announced_grade: int = 0
var run_mult: float = 1.0
var elapsed: float = 0.0
var callout_text: String = ""
var callout_left: float = 0.5
var callout_max: float = 1.0

var stage: RaceStage
var player: VehicleController
var spawner: TrafficSpawner
var atmosphere: ComboAtmosphere
var fx: SpeedFx
var camera: Camera3D
var sun: DirectionalLight3D
var world_env: WorldEnvironment
var environment: Environment
var hud
var leaderboard: LeaderboardClient

var _best_submitted: bool = false
var _prev_state: String = "play"
var _rails_ref: Array[Node3D] = []
var _rail_material: StandardMaterial3D
var _cam_pos: Vector3 = CAMERA_OFFSET


func _ready() -> void:
	var difficulty_id := String(SettingsStore.get_value("difficulty", "normal"))
	preset = Difficulty.get_preset(difficulty_id)
	_build_environment()
	_build_stage()
	_build_rails()
	_build_player()
	_build_camera()
	_build_spawner()
	_build_hud()
	_build_leaderboard()
	_build_atmosphere()
	_reset_run()


func _physics_process(delta: float) -> void:
	match state:
		"countdown":
			_step_countdown(delta)
		"play":
			_step_play(delta)
		_:
			pass
	_push_hud()


func _process(delta: float) -> void:
	_update_camera(delta)


# ---------------------------------------------------------------- build

func _build_environment() -> void:
	environment = Environment.new()
	var hdri := _load_texture(HDRI_DIR + "syferfontein_18d_clear_puresky_1k.hdr")
	if hdri != null:
		environment.background_mode = Environment.BG_SKY
		var sky := Sky.new()
		var pano := PanoramaSkyMaterial.new()
		pano.panorama = hdri
		sky.sky_material = pano
		sky.radiance_size = Sky.RADIANCE_SIZE_128
		sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
		environment.sky = sky
	else:
		environment.background_mode = Environment.BG_COLOR
		environment.background_color = Color(0.2, 0.36, 0.62)
	# 하늘 HDRI 를 주변광 + 반사(차체 클리어코트)에 그대로 쓴다
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_sky_contribution = 1.0
	environment.ambient_light_energy = 0.45
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	# ACES Filmic + 적정 노출
	environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	environment.tonemap_exposure = 1.0
	environment.tonemap_white = 1.0
	environment.background_energy_multiplier = 0.95
	# 절제된 거리 안개(과노출 화이트아웃 제거)
	environment.fog_enabled = true
	environment.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	environment.fog_light_color = ComboAtmosphere.DAY_FOG
	environment.fog_density = ComboAtmosphere.DAY_FOG_DENSITY
	environment.fog_sky_affect = 0.12
	environment.fog_aerial_perspective = 0.3
	# Glow/Bloom — 헤드램프·리어램프·네온·건물 창문
	environment.glow_enabled = true
	environment.glow_normalized = false
	environment.glow_intensity = 0.55
	environment.glow_strength = 1.0
	environment.glow_bloom = 0.08
	environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	environment.glow_hdr_threshold = 0.95
	environment.glow_hdr_scale = 2.0
	environment.adjustment_enabled = true
	environment.adjustment_contrast = 1.12
	environment.adjustment_saturation = 1.16
	environment.adjustment_brightness = 1.0

	world_env = WorldEnvironment.new()
	world_env.environment = environment
	add_child(world_env)

	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40.0, -34.0, 0.0)
	sun.light_color = ComboAtmosphere.DAY_SUN
	sun.light_energy = 1.55
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 110.0
	sun.shadow_blur = 1.4
	add_child(sun)


func _build_stage() -> void:
	stage = RaceStage.new()
	stage.name = "RaceStage"
	add_child(stage)
	stage.build(false)


func _build_rails() -> void:
	_rail_material = StandardMaterial3D.new()
	_rail_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_rail_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_rail_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_rail_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_rail_material.albedo_color = Color(1.0, 0.2, 0.1, 0.0)
	var rails: Array[Node3D] = []
	for side in [-1.0, 1.0]:
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.18, 2.1, ROAD_LENGTH)
		var rail := MeshInstance3D.new()
		rail.mesh = mesh
		rail.material_override = _rail_material
		rail.position = Vector3(side * (ROAD_HALF + 1.85), 1.2, ROAD_START_Z - ROAD_LENGTH * 0.5)
		rail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rail.visible = false
		add_child(rail)
		rails.append(rail)
	_rails_ref = rails


func _build_player() -> void:
	player = VehicleController.new()
	player.name = "PlayerGV80"
	add_child(player)
	player.setup_visual(VehicleFactory.build_car("gv80", true, true))
	player.configure(preset)
	player.crashed.connect(_on_player_crashed)
	player.fuel_depleted.connect(_on_fuel_depleted)


func _build_camera() -> void:
	camera = Camera3D.new()
	camera.name = "ChaseCamera"
	camera.fov = BASE_FOV
	camera.near = 0.3
	camera.far = 520.0
	camera.position = CAMERA_OFFSET
	add_child(camera)
	camera.current = true
	camera.look_at(Vector3(0.0, 1.1, -CAMERA_LOOK_AHEAD), Vector3.UP)
	fx = SpeedFx.new()
	fx.name = "SpeedFx"
	add_child(fx)
	fx.setup(camera, BASE_FOV)


func _build_spawner() -> void:
	spawner = TrafficSpawner.new()
	spawner.name = "TrafficSpawner"
	add_child(spawner)
	spawner.configure(preset)
	spawner.actor_near_miss.connect(_on_near_miss)
	spawner.actor_crashed.connect(_on_actor_crashed)
	spawner.ramp_triggered.connect(_on_ramp_triggered)


func _build_hud() -> void:
	var packed = load(HUD_SCENE)
	if packed is PackedScene:
		hud = packed.instantiate()
		add_child(hud)
	if hud == null:
		return
	hud.steer_left.connect(_on_hud_steer.bind(-1))
	hud.steer_right.connect(_on_hud_steer.bind(1))
	hud.jump_pressed.connect(_on_hud_jump)
	hud.turbo_pressed.connect(_on_hud_turbo)
	hud.pause_pressed.connect(_toggle_pause)
	hud.resume_pressed.connect(_resume)
	hud.restart_pressed.connect(_reset_run)
	hud.title_pressed.connect(_go_title)
	hud.sound_pressed.connect(_toggle_sound)
	hud.cannon_pressed.connect(_on_hud_cannon)


func _build_leaderboard() -> void:
	leaderboard = LeaderboardClient.new()
	leaderboard.name = "LeaderboardClient"
	add_child(leaderboard)


func _build_atmosphere() -> void:
	atmosphere = ComboAtmosphere.new()
	atmosphere.name = "ComboAtmosphere"
	add_child(atmosphere)
	atmosphere.setup(environment, sun)
	atmosphere.set_stage(stage)
	atmosphere.set_rails(_rails_ref, _rail_material)


# ---------------------------------------------------------------- run flow

func _reset_run() -> void:
	distance = 0.0
	points = 0.0
	combo = 0
	combo_best = 0
	combo_left = 0.0
	passes = 0
	fever = false
	fever_gauge = 0.0
	fever_arm = 4
	announced_grade = 0
	elapsed = 0.0
	callout_text = ""
	callout_left = 0.0
	_best_submitted = false
	run_mult = float(preset.get("score_mult", 1.0))
	combo_timer_max = float(preset.get("combo_time", 2.3))
	countdown = COUNTDOWN_SECONDS
	state = "countdown"
	player.configure(preset)
	player.reset()
	player.active = false
	spawner.configure(preset)
	spawner.reset()
	atmosphere.reset()
	fx.reset()
	_cam_pos = CAMERA_OFFSET
	camera.position = _cam_pos
	AudioBusManager.play_bgm_track("race")
	if hud != null:
		hud.hide_overlay()
	_push_hud()


func _step_countdown(delta: float) -> void:
	countdown -= delta
	if countdown <= 0.0:
		countdown = 0.0
		state = "play"
		player.active = true
		AudioBusManager.play_voice("turbo")


func _step_play(delta: float) -> void:
	elapsed += delta
	if combo > 0:
		combo_left -= delta
		if combo_left <= 0.0:
			_break_combo()
	if callout_left > 0.0:
		callout_left = maxf(0.0, callout_left - delta)

	var total := player.speed * delta
	var sub := maxi(1, int(ceil(total / SUB_STEP_METRES)))
	var step := total / float(sub)
	for _i in sub:
		distance += step
		spawner.maybe_spawn(distance, player.speed)
		spawner.advance(step, player.x)
		if state != "play":
			break
	player.distance = distance

	atmosphere.update_from_combo(combo, delta)
	fx.update(delta, player.speed, player.turbo_time > 0.0, atmosphere.stage)
	stage.scroll(total)


func _update_camera(delta: float) -> void:
	if camera == null or player == null:
		return
	var speed_t := clampf((player.speed - 24.0) / 40.0, 0.0, 1.0)
	var target := Vector3(player.x * 0.62, CAMERA_OFFSET.y - speed_t * 0.5, CAMERA_OFFSET.z + speed_t * 1.2)
	_cam_pos = _cam_pos.lerp(target, 1.0 - exp(-CAMERA_SMOOTH * delta))
	camera.position = _cam_pos
	var look_target := Vector3(player.x * 0.5, 1.1 + player.y * 0.6, -CAMERA_LOOK_AHEAD - speed_t * 6.0)
	if look_target.distance_to(_cam_pos) > 0.5:
		camera.look_at(look_target, Vector3.UP)


func _toggle_pause() -> void:
	if state != "play" and state != "countdown":
		return
	_prev_state = state
	state = "paused"
	player.active = false
	if hud != null:
		hud.show_pause()


func _resume() -> void:
	if state != "paused":
		return
	state = _prev_state
	player.active = state == "play"
	if hud != null:
		hud.hide_overlay()


func _go_title() -> void:
	get_tree().change_scene_to_file(TITLE_SCENE)


func _toggle_sound() -> void:
	SettingsStore.set_value("muted", not bool(SettingsStore.get_value("muted", false)))


func _on_hud_cannon() -> void:
	# 탱크 변신(Phase 2) 전까지는 대포 버튼이 숨겨져 있어 호출되지 않는다.
	pass


func _finish_run() -> void:
	if _best_submitted:
		return
	_best_submitted = true
	state = "over"
	player.active = false
	AudioBusManager.set_fever(false)
	AudioBusManager.stop_bgm(true)
	var final_score := int(round(points * run_mult))
	var nickname := String(SettingsStore.get_value("nickname", "박서준"))
	var payload := {
		"name": nickname,
		"score": final_score,
		"distance": int(round(distance)),
		"maxCombo": combo_best,
		"date": Time.get_datetime_string_from_system(true) + "Z",
	}
	var result := {"rank": 0, "remote_ok": false}
	if leaderboard != null:
		result = await leaderboard.submit_score(payload)
	if hud != null:
		hud.show_game_over({
			"score": final_score,
			"distance": distance,
			"max_combo": combo_best,
			"passes": passes,
			"rank": int(result.get("rank", 0)),
			"remote_ok": bool(result.get("remote_ok", false)),
		})


# ---------------------------------------------------------------- events

func _on_near_miss(actor: Dictionary, tightness: float) -> void:
	if state != "play":
		return
	passes += 1
	combo += 1
	combo_best = maxi(combo_best, combo)
	combo_timer_max = float(preset.get("combo_time", 2.3))
	combo_left = combo_timer_max
	var level := mini(7, combo)
	if level > announced_grade:
		announced_grade = level
		AudioBusManager.play_combo_grade(level, combo)
	var kind := String(actor.get("kind", "hatchback"))
	var base := 140.0
	if VehicleFactory.is_truck(kind):
		base = 220.0
	elif kind == "police" or kind == "taxi":
		base = 170.0
	var mult := FEVER_SCORE_MULT if fever else 1.0
	var pts := roundf((base + tightness * 120.0) * (1.0 + float(combo - 1) * 0.5) * mult)
	points += pts
	_show_callout(Difficulty.combo_name(combo), 1.15 if level >= 5 else 0.95)
	fx.add_shake(minf(0.55, 0.08 + float(level) * 0.03))

	if combo >= 10 and combo % 5 == 0:
		var slot := mini(7, 4 + int(combo / 5))
		AudioBusManager.play_voice(String(COMBO_VOICE_SLOTS[slot]))

	if not fever:
		fever_gauge = minf(100.0, fever_gauge + 14.0 + tightness * 14.0)
		if combo >= fever_arm or fever_gauge >= 100.0:
			_start_fever()


func _start_fever() -> void:
	fever = true
	fever_gauge = 100.0
	fever_arm = combo + 2
	_show_callout("피버 타임!", 1.2)
	fx.add_shake(0.3)
	AudioBusManager.play_voice("cp")
	AudioBusManager.set_fever(true)


func _break_combo() -> void:
	if fever:
		AudioBusManager.set_fever(false)
	combo = 0
	combo_left = 0.0
	announced_grade = 0
	fever = false


func _on_actor_crashed(actor: Dictionary) -> void:
	if state != "play" or player.stun > 0.0:
		return
	var kind := String(actor.get("kind", "hatchback"))
	var damage := CRASH_FUEL_DAMAGE
	if kind == "delivery" or kind == "pickup":
		damage = CRASH_FUEL_DAMAGE * 1.4
	player.apply_crash(damage)
	_break_combo()
	fx.add_shake(0.85)
	_show_callout("쿵!", 0.7)


func _on_player_crashed() -> void:
	pass


func _on_fuel_depleted() -> void:
	_finish_run()


func _on_ramp_triggered(_actor: Dictionary) -> void:
	if state != "play":
		return
	if player.request_jump(RAMP_JUMP_SCALE):
		points += RAMP_POINTS
		_show_callout("점프!", 0.8)
		fx.add_shake(0.2)


func _on_hud_steer(dir: int) -> void:
	if state == "play":
		player.steer(dir)


func _on_hud_jump() -> void:
	if state == "play":
		player.request_jump()


func _on_hud_turbo() -> void:
	if state == "play" and player.request_turbo():
		AudioBusManager.play_voice("turbo")


func _show_callout(text: String, seconds: float) -> void:
	callout_text = text
	callout_left = seconds
	callout_max = maxf(seconds, 0.01)


# ---------------------------------------------------------------- hud push

func _push_hud() -> void:
	if hud == null:
		return
	var stage_idx := atmosphere.stage if atmosphere != null else 0
	var palette := Difficulty.stage_palette(stage_idx)
	var countdown_text := ""
	if state == "countdown":
		if countdown <= COUNTDOWN_GO_AT:
			countdown_text = "출발!"
		else:
			countdown_text = str(int(ceil(countdown - COUNTDOWN_GO_AT)))
	var callout_alpha := 0.0
	if callout_left > 0.0:
		callout_alpha = clampf(callout_left / CALL_FADE_SECONDS, 0.0, 1.0)
	var speed_kmh := player.speed_kmh() if player != null else 0.0
	hud.update_state({
		"state": state,
		"score": int(round(points * run_mult)),
		"distance": distance,
		"speed_kmh": speed_kmh,
		"speed_ratio": clampf(speed_kmh / 210.0, 0.0, 1.0),
		"fuel": player.fuel if player != null else 0.0,
		"combo": combo,
		"combo_best": combo_best,
		"combo_ratio": clampf(combo_left / maxf(combo_timer_max, 0.01), 0.0, 1.0) if combo > 0 else 0.0,
		"stage": stage_idx,
		"palette": palette,
		"callout": callout_text,
		"callout_alpha": callout_alpha,
		"countdown_text": countdown_text,
		"passes": passes,
		"fever": fever,
		"turbo_ready": player != null and player.turbo_time <= 0.0 and player.turbo_cooldown <= 0.0 and player.fuel > 6.0,
		"cannon_visible": player != null and player.tank_time > 0.0,
		"muted": bool(SettingsStore.get_value("muted", false)),
	})


# ---------------------------------------------------------------- helpers

func _load_texture(path: String) -> Texture2D:
	if not ResourceLoader.exists(path):
		return null
	var res = load(path)
	if res is Texture2D:
		return res
	return null
