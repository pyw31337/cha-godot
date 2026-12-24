extends Node3D
## RaceWorld — 5차선 해안도로 주행 씬(Phase 0 플레이어블 골격).
## 전부 코드로 조립한다: 환경(HDRI)·도로(스크롤 PBR)·해안 소품 스크롤·플레이어 GV80·
## 트래픽·콤보 분위기·HUD·리더보드. 씬 파일은 이 스크립트를 단 루트 하나만 둔다.
## 원본 수치: pyw31337/cha src/game/sim.ts (차선 2.45m·속도 24→58·연료·아슬아슬 판정).

const LANE_WIDTH := 2.45
const ROAD_HALF := 7.375
const ROAD_WIDTH := 15.5
const ROAD_LENGTH := 260.0
const ROAD_START_Z := 14.0
const DASH_SPACING := 8.0
const DASH_LENGTH := 2.6
const DASH_BOUNDARIES := [-3.675, -1.225, 1.225, 3.675]
const SIDEWALK_WIDTH := 2.4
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
const TEX_DIR := "res://assets/textures/polyhaven/"
const HDRI_DIR := "res://assets/hdri/"
const POLYHAVEN_MODELS := "res://assets/models/polyhaven/"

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
var _road_material: StandardMaterial3D
var _sidewalk_material: StandardMaterial3D
var _sand_material: StandardMaterial3D
var _dashes: MultiMeshInstance3D
var _rail_material: StandardMaterial3D
var _scenery: Array[Dictionary] = []
var _cam_pos: Vector3 = CAMERA_OFFSET
var _rng := RandomNumberGenerator.new()

# 스크롤 텍스처 타일 크기(m)
var _road_tile := 8.0
var _sidewalk_tile := 4.0
var _sand_tile := 10.0


func _ready() -> void:
	_rng.randomize()
	var difficulty_id := String(SettingsStore.get_value("difficulty", "normal"))
	preset = Difficulty.get_preset(difficulty_id)
	_build_environment()
	_build_road()
	_build_dashes()
	_build_scenery()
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
		environment.sky = sky
	else:
		environment.background_mode = Environment.BG_COLOR
		environment.background_color = Color(0.42, 0.68, 0.92)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = ComboAtmosphere.DAY_AMBIENT
	environment.ambient_light_energy = 0.85
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.fog_enabled = true
	environment.fog_light_color = ComboAtmosphere.DAY_FOG
	environment.fog_density = ComboAtmosphere.DAY_FOG_DENSITY
	environment.fog_sky_affect = 0.35
	environment.glow_enabled = true
	environment.glow_intensity = 0.25
	environment.glow_bloom = 0.05
	environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	environment.adjustment_enabled = true
	environment.adjustment_contrast = 1.08
	environment.adjustment_saturation = 1.12

	world_env = WorldEnvironment.new()
	world_env.environment = environment
	add_child(world_env)

	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52.0, -32.0, 0.0)
	sun.light_color = ComboAtmosphere.DAY_SUN
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 110.0
	add_child(sun)


func _build_road() -> void:
	_road_material = _make_pbr_material("asphalt_02", ROAD_WIDTH / _road_tile, ROAD_LENGTH / _road_tile)
	var road := _make_plane(Vector2(ROAD_WIDTH, ROAD_LENGTH), _road_material)
	road.position = Vector3(0.0, 0.0, ROAD_START_Z - ROAD_LENGTH * 0.5)
	add_child(road)

	_sidewalk_material = _make_pbr_material("precast_stone_paving", SIDEWALK_WIDTH / _sidewalk_tile, ROAD_LENGTH / _sidewalk_tile)
	for side in [-1.0, 1.0]:
		var walk := _make_plane(Vector2(SIDEWALK_WIDTH, ROAD_LENGTH), _sidewalk_material)
		walk.position = Vector3(side * (ROAD_HALF + SIDEWALK_WIDTH * 0.5), 0.14, ROAD_START_Z - ROAD_LENGTH * 0.5)
		add_child(walk)

	_sand_material = _make_pbr_material("coast_sand_01", 26.0 / _sand_tile, ROAD_LENGTH / _sand_tile)
	for side in [-1.0, 1.0]:
		var sand := _make_plane(Vector2(26.0, ROAD_LENGTH), _sand_material)
		sand.position = Vector3(side * (ROAD_HALF + SIDEWALK_WIDTH + 13.0), -0.06, ROAD_START_Z - ROAD_LENGTH * 0.5)
		add_child(sand)

	# 바다(양쪽) — 단순 프리셋 PBR, 추후 물 셰이더로 교체
	var sea_mat := StandardMaterial3D.new()
	sea_mat.albedo_color = Color(0.04, 0.33, 0.58)
	sea_mat.roughness = 0.08
	sea_mat.metallic = 0.1
	for side in [-1.0, 1.0]:
		var sea := _make_plane(Vector2(150.0, ROAD_LENGTH + 220.0), sea_mat, false)
		sea.position = Vector3(side * (ROAD_HALF + SIDEWALK_WIDTH + 26.0 + 75.0), -0.7, ROAD_START_Z - ROAD_LENGTH * 0.5 - 40.0)
		add_child(sea)

	# 원거리 바닥(수평선 아래 메움)
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color(0.08, 0.2, 0.34)
	floor_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var ground := _make_plane(Vector2(900.0, 900.0), floor_mat, false)
	ground.position = Vector3(0.0, -1.2, -160.0)
	add_child(ground)


func _build_dashes() -> void:
	var quad := PlaneMesh.new()
	quad.size = Vector2(0.14, DASH_LENGTH)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = quad
	var per_lane := int(ceil(ROAD_LENGTH / DASH_SPACING))
	mm.instance_count = DASH_BOUNDARIES.size() * per_lane
	var idx := 0
	for bx in DASH_BOUNDARIES:
		for i in per_lane:
			var t := Transform3D(Basis.IDENTITY, Vector3(float(bx), 0.02, ROAD_START_Z - float(i) * DASH_SPACING))
			mm.set_instance_transform(idx, t)
			idx += 1
	_dashes = MultiMeshInstance3D.new()
	_dashes.multimesh = mm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.95, 0.96, 0.98)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_dashes.material_override = mat
	_dashes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_dashes)


func _build_scenery() -> void:
	# 1) 반복 가드레일 — Kenney Racing Kit rail(68 tri) 저폴리, 12m 간격
	var rail_path := "res://assets/models/kenney_racing_kit/rail.glb"
	for side in [-1.0, 1.0]:
		var z := 10.0
		while z > -ROAD_LENGTH:
			var rail := _instantiate_scene(rail_path)
			if rail != null:
				add_child(rail)
				rail.scale = Vector3(4.0, 4.0, 12.0)
				_register_scenery(rail, z, side * (ROAD_HALF + 0.55), 0.0)
			z -= 12.0

	# 2) 가로등 — Kenney Racing Kit lightPostLarge(340 tri), 44m 간격
	var post_path := "res://assets/models/kenney_racing_kit/lightPostLarge.glb"
	for side in [-1.0, 1.0]:
		var z := 0.0
		while z > -ROAD_LENGTH:
			var post := _instantiate_scene(post_path)
			if post != null:
				add_child(post)
				post.scale = Vector3(7.5, 7.5, 7.5)
				post.rotation_degrees = Vector3(0.0, 90.0 if side < 0.0 else -90.0, 0.0)
				_register_scenery(post, z, side * (ROAD_HALF + SIDEWALK_WIDTH - 0.3), 0.0)
			z -= 44.0

	# 3) PBR 히어로 소품(Poly Haven, CC0) — 고폴리(방벽 60.9k tri · 가로등 30.6k tri)라 한두 개만
	var hero_barrier := _instantiate_scene(POLYHAVEN_MODELS + "concrete_road_barrier/concrete_road_barrier_1k.gltf")
	if hero_barrier != null:
		add_child(hero_barrier)
		hero_barrier.rotation_degrees = Vector3(0.0, 90.0, 0.0)
		_register_scenery(hero_barrier, -24.0, -(ROAD_HALF + SIDEWALK_WIDTH + 0.35), 0.02)
	var hero_lamp := _instantiate_scene(POLYHAVEN_MODELS + "street_lamp_01/street_lamp_01_1k.gltf")
	if hero_lamp != null:
		add_child(hero_lamp)
		_register_scenery(hero_lamp, -34.0, ROAD_HALF + SIDEWALK_WIDTH - 0.3, 0.0)

	# 4) 해안 야자수(Kenney Nature Kit, CC0 — 186~200 tri)
	var palm_names := ["tree_palm", "tree_palmTall", "tree_palmBend", "tree_palmShort", "tree_palmDetailedTall"]
	for side in [-1.0, 1.0]:
		var z := 4.0
		var i := 0
		while z > -ROAD_LENGTH:
			var palm_name: String = palm_names[(i + int(side)) % palm_names.size()]
			var palm := _instantiate_scene("res://assets/models/kenney_nature_kit/%s.glb" % palm_name)
			if palm != null:
				add_child(palm)
				palm.scale = Vector3.ONE * _rng.randf_range(4.2, 5.6)
				palm.rotation_degrees = Vector3(0.0, _rng.randf_range(0.0, 360.0), 0.0)
				_register_scenery(palm, z, side * (ROAD_HALF + SIDEWALK_WIDTH + _rng.randf_range(0.6, 3.0)), -0.05)
			z -= 26.0
			i += 1

	# 5) 도시 빌딩(Kenney City Kit Commercial/Suburban, CC0 — 1.1k~1.8k tri) — 해안도로 바깥 스카이라인
	var buildings := [
		"res://assets/models/kenney_city_commercial/building-a.glb",
		"res://assets/models/kenney_city_commercial/building-b.glb",
		"res://assets/models/kenney_city_commercial/building-skyscraper-a.glb",
		"res://assets/models/kenney_city_commercial/building-skyscraper-c.glb",
		"res://assets/models/kenney_city_commercial/building-d.glb",
		"res://assets/models/kenney_city_suburban/building-type-a.glb",
		"res://assets/models/kenney_city_suburban/building-type-d.glb",
	]
	for side in [-1.0, 1.0]:
		var z := -10.0
		var i := 0
		while z > -ROAD_LENGTH - 30.0:
			var bpath: String = buildings[(i * 2 + (0 if side < 0.0 else 3)) % buildings.size()]
			var bnode := _instantiate_scene(bpath)
			if bnode != null:
				add_child(bnode)
				bnode.scale = Vector3.ONE * _rng.randf_range(7.5, 11.0)
				bnode.rotation_degrees = Vector3(0.0, 90.0 if side < 0.0 else -90.0, 0.0)
				_register_scenery(bnode, z, side * (ROAD_HALF + SIDEWALK_WIDTH + _rng.randf_range(6.0, 12.0)), 0.0)
			z -= 38.0
			i += 1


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
		mesh.size = Vector3(0.22, 2.6, ROAD_LENGTH)
		var rail := MeshInstance3D.new()
		rail.mesh = mesh
		rail.material_override = _rail_material
		rail.position = Vector3(side * (ROAD_HALF + 0.75), 1.3, ROAD_START_Z - ROAD_LENGTH * 0.5)
		rail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rail.visible = false
		add_child(rail)
		rails.append(rail)
	_rails_ref = rails


func _build_player() -> void:
	player = VehicleController.new()
	player.name = "PlayerGV80"
	add_child(player)
	player.setup_visual(VehicleFactory.build_car("gv80", true))
	player.configure(preset)
	player.crashed.connect(_on_player_crashed)
	player.fuel_depleted.connect(_on_fuel_depleted)


func _build_camera() -> void:
	camera = Camera3D.new()
	camera.name = "ChaseCamera"
	camera.fov = BASE_FOV
	camera.near = 0.3
	camera.far = 420.0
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


func _build_leaderboard() -> void:
	leaderboard = LeaderboardClient.new()
	leaderboard.name = "LeaderboardClient"
	add_child(leaderboard)


func _build_atmosphere() -> void:
	atmosphere = ComboAtmosphere.new()
	atmosphere.name = "ComboAtmosphere"
	add_child(atmosphere)
	atmosphere.setup(environment, sun)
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
	_scroll_world(total)


func _scroll_world(total: float) -> void:
	# 텍스처 UV 스크롤(도로·보도·모래) — 월드가 카메라 쪽(+z)으로 흐른다
	if _road_material != null:
		_road_material.uv1_offset = Vector3(0.0, fposmod(distance / _road_tile, 1.0), 0.0)
	if _sidewalk_material != null:
		_sidewalk_material.uv1_offset = Vector3(0.0, fposmod(distance / _sidewalk_tile, 1.0), 0.0)
	if _sand_material != null:
		_sand_material.uv1_offset = Vector3(0.0, fposmod(distance / _sand_tile, 1.0), 0.0)
	if _dashes != null:
		_dashes.position.z = fposmod(distance, DASH_SPACING)
	# 도로변 소품은 +z 로 흐르고, 화면 뒤로 완전히 지나가면 앞쪽 끝으로 되돌린다
	var wrap_span := ROAD_LENGTH + 20.0
	for entry in _scenery:
		var z: float = float(entry["z"]) + total
		if z > ROAD_START_Z + 10.0:
			z -= wrap_span
		entry["z"] = z
		var node: Node3D = entry["node"]
		if is_instance_valid(node):
			node.position.z = z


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


func _finish_run() -> void:
	if _best_submitted:
		return
	_best_submitted = true
	state = "over"
	player.active = false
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
	var kind := String(actor.get("kind", "sedan"))
	var base := 140.0
	if kind == "truck" or kind == "truck_flat" or kind == "delivery" or kind == "van" or kind == "garbage":
		base = 220.0
	elif kind == "sport" or kind == "police" or kind == "ambulance":
		base = 180.0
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


func _break_combo() -> void:
	combo = 0
	combo_left = 0.0
	announced_grade = 0
	fever = false


func _on_actor_crashed(actor: Dictionary) -> void:
	if state != "play" or player.stun > 0.0:
		return
	var kind := String(actor.get("kind", "sedan"))
	var damage := CRASH_FUEL_DAMAGE
	if kind == "truck" or kind == "truck_flat" or kind == "garbage":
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
	var stage := atmosphere.stage if atmosphere != null else 0
	var palette := Difficulty.stage_palette(stage)
	var countdown_text := ""
	if state == "countdown":
		if countdown <= COUNTDOWN_GO_AT:
			countdown_text = "출발!"
		else:
			countdown_text = str(int(ceil(countdown - COUNTDOWN_GO_AT)))
	var callout_alpha := 0.0
	if callout_left > 0.0:
		callout_alpha = clampf(callout_left / CALL_FADE_SECONDS, 0.0, 1.0)
	hud.update_state({
		"state": state,
		"score": int(round(points * run_mult)),
		"distance": distance,
		"speed_kmh": player.speed_kmh() if player != null else 0.0,
		"fuel": player.fuel if player != null else 0.0,
		"combo": combo,
		"combo_best": combo_best,
		"combo_ratio": clampf(combo_left / maxf(combo_timer_max, 0.01), 0.0, 1.0) if combo > 0 else 0.0,
		"stage": stage,
		"palette": palette,
		"callout": callout_text,
		"callout_alpha": callout_alpha,
		"countdown_text": countdown_text,
		"passes": passes,
		"fever": fever,
	})


# ---------------------------------------------------------------- helpers

func _register_scenery(node: Node3D, z: float, x: float, y: float) -> void:
	node.position = Vector3(x, y, z)
	_scenery.append({"node": node, "z": z})


func _instantiate_scene(path: String) -> Node3D:
	if not ResourceLoader.exists(path):
		return null
	var res = load(path)
	if res is PackedScene:
		return res.instantiate() as Node3D
	return null


func _make_plane(size: Vector2, material: Material, cast_shadow: bool = false) -> MeshInstance3D:
	var mesh := PlaneMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _make_pbr_material(base_name: String, tile_x: float, tile_y: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _load_texture(TEX_DIR + base_name + "_diffuse_1k.jpg")
	mat.normal_enabled = true
	mat.normal_texture = _load_texture(TEX_DIR + base_name + "_nor_gl_1k.jpg")
	mat.normal_scale = 1.0
	var arm := _load_texture(TEX_DIR + base_name + "_arm_1k.jpg")
	if arm != null:
		mat.ao_enabled = true
		mat.ao_texture = arm
		mat.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
		mat.roughness_texture = arm
		mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		mat.roughness = 1.0
	mat.uv1_scale = Vector3(tile_x, tile_y, 1.0)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return mat


func _load_texture(path: String) -> Texture2D:
	if not ResourceLoader.exists(path):
		return null
	var res = load(path)
	if res is Texture2D:
		return res
	return null
