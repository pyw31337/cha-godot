extends Node3D
## 타이틀 화면 (v0.2.0) — 실시간 3D 쇼케이스: 펄 화이트 SUV 가 노을 해안도로(바다·가드레일·스카이라인·
## 야자수·가로등)를 질주하는 카메라 위에 게임 로고·난이도·`달려라!` 버튼·최고 기록만 배치한다.
## 개발자 문구(엔진/라이선스 표기) 없음.

const RACE_SCENE := "res://scenes/race.tscn"
const SETTINGS_SCENE := "res://scenes/settings.tscn"
const LEADERBOARD_SCENE := "res://scenes/leaderboard.tscn"
const HDRI_DIR := "res://assets/hdri/"
const SUNSET_HDRI := "res://assets/hdri/belfast_sunset_puresky_1k.hdr"

const HERO_X := 0.7
const DRIVE_SPEED := 15.0
const TRAFFIC_SPAN := 120.0

var stage: RaceStage
var hero: Node3D
var camera: Camera3D
var sun: DirectionalLight3D
var world_env: WorldEnvironment
var environment: Environment
var traffic: Array[Dictionary] = []

var _client: LeaderboardClient
var _difficulty_label: Label
var _difficulty_short: Label
var _best_label: Label
var _remote_label: Label
var _sound_btn: TextureButton
var _start_btn: Button
var _t: float = 0.0
var _scroll_total: float = 0.0
var _wheel_angle: float = 0.0
var _last_muted: bool = false


func _ready() -> void:
	_client = LeaderboardClient.new()
	_client.name = "LeaderboardClient"
	add_child(_client)
	_build_world()
	_build_ui()
	_refresh_difficulty()
	_refresh_best()
	_refresh_sound()
	_fetch_remote_best()
	AudioBusManager.play_bgm_track("race")
	SettingsStore.changed.connect(_on_settings_changed)


func _process(delta: float) -> void:
	_t += delta
	var dist := DRIVE_SPEED * delta
	_scroll_total += dist
	if stage != null:
		stage.scroll(dist)
	if hero != null:
		_wheel_angle += dist / VehicleFactory.WHEEL_RADIUS
		VehicleFactory.spin_wheels(hero, _wheel_angle)
		hero.position.x = HERO_X + sin(_t * 0.55) * 0.16
		hero.position.y = absf(sin(_t * 3.1)) * 0.012
		hero.rotation.z = sin(_t * 0.55 + 0.6) * 0.018
		hero.rotation.y = -sin(_t * 0.55) * 0.02
	for entry in traffic:
		var z: float = float(entry["z"]) + dist * 0.5
		if z > -16.0:
			z -= TRAFFIC_SPAN
		entry["z"] = z
		var node: Node3D = entry["node"]
		if is_instance_valid(node):
			node.position.z = z
			VehicleFactory.spin_wheels(node, float(entry.get("spin", 0.0)) + dist / VehicleFactory.WHEEL_RADIUS)
			entry["spin"] = float(entry.get("spin", 0.0)) + dist / VehicleFactory.WHEEL_RADIUS
	_update_camera()
	if _start_btn != null:
		var pulse := 0.5 + 0.5 * sin(_t * 3.2)
		_start_btn.modulate = Color(1.0 + 0.05 * pulse, 1.0 + 0.05 * pulse, 1.0 + 0.03 * pulse, 1.0)


func _update_camera() -> void:
	if camera == null or hero == null:
		return
	# 앞-3/4 에서 옆으로 천천히 스윕하는 시네마틱 궤도
	var phase := 0.5 + 0.5 * sin(_t * 0.2 - PI * 0.5)
	var a := lerpf(-0.92, 0.16, phase)
	var radius := 8.3 + 0.7 * sin(_t * 0.11)
	var height := 1.5 + 0.4 * sin(_t * 0.17 + 1.0)
	var target_pos := Vector3(HERO_X + cos(a) * radius, height, sin(a) * radius)
	var look := Vector3(HERO_X * 0.9, 0.08, -0.6)
	camera.position = camera.position.lerp(target_pos, 0.08 if _t > 0.05 else 1.0)
	camera.look_at(look, Vector3.UP)
	camera.fov = 36.0 + 3.0 * phase


func _build_world() -> void:
	environment = Environment.new()
	var hdri: Texture2D = _load_tex(SUNSET_HDRI)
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
		environment.background_color = Color(0.95, 0.48, 0.25)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_sky_contribution = 1.0
	environment.ambient_light_energy = 0.5
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	environment.tonemap_exposure = 0.96
	environment.background_energy_multiplier = 0.42
	environment.tonemap_white = 1.0
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.86, 0.55, 0.42)
	environment.fog_density = 0.0018
	environment.fog_sky_affect = 0.15
	environment.fog_aerial_perspective = 0.35
	environment.glow_enabled = true
	environment.glow_normalized = false
	environment.glow_intensity = 0.72
	environment.glow_strength = 1.0
	environment.glow_bloom = 0.12
	environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	environment.glow_hdr_threshold = 0.92
	environment.glow_hdr_scale = 2.0
	environment.adjustment_enabled = true
	environment.adjustment_contrast = 1.14
	environment.adjustment_saturation = 1.2
	environment.adjustment_brightness = 1.0
	world_env = WorldEnvironment.new()
	world_env.environment = environment
	add_child(world_env)

	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-13.0, 232.0, 0.0)
	sun.light_color = Color(1.0, 0.62, 0.38)
	sun.light_energy = 1.6
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 70.0
	sun.shadow_blur = 1.6
	add_child(sun)

	# 히어로 SUV 앞쪽(카메라 쪽) 소프트 필 라이트 — 역광 노을에서도 펄 화이트 차체가 살도록
	var fill := OmniLight3D.new()
	fill.name = "HeroFill"
	fill.position = Vector3(HERO_X + 4.6, 2.8, -5.2)
	fill.light_color = Color(0.82, 0.9, 1.0)
	fill.light_energy = 2.4
	fill.omni_range = 15.0
	fill.omni_attenuation = 1.2
	fill.shadow_enabled = false
	add_child(fill)

	stage = RaceStage.new()
	stage.name = "TitleStage"
	add_child(stage)
	stage.build(true)
	stage.set_emissive_boost(1.6)

	hero = VehicleFactory.build_car("gv80", true, true)
	hero.name = "HeroSUV"
	hero.position = Vector3(HERO_X, 0.0, 0.0)
	add_child(hero)

	# 트래픽 몇 대가 앞서 달린다
	var specs := [
		{"kind": "hatchback", "lane": 1.0, "z": -46.0},
		{"kind": "sedan", "lane": -1.0, "z": -72.0},
		{"kind": "delivery", "lane": 1.0, "z": -98.0},
		{"kind": "taxi", "lane": -1.0, "z": -126.0},
	]
	for spec in specs:
		var car := VehicleFactory.build_car(String(spec["kind"]), true)
		car.position = Vector3(float(spec["lane"]) * 2.45, 0.0, float(spec["z"]))
		add_child(car)
		traffic.append({"node": car, "z": float(spec["z"]), "spin": 0.0})

	camera = Camera3D.new()
	camera.name = "ShowcaseCamera"
	camera.fov = 40.0
	camera.near = 0.2
	camera.far = 560.0
	add_child(camera)
	camera.current = true
	camera.position = Vector3(HERO_X + 5.2, 1.55, -5.6)


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.name = "TitleUI"
	layer.layer = 5
	add_child(layer)
	var root := Control.new()
	UiTheme.full_rect(root)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)

	# 하단 가독성 그라디언트
	var grad := Gradient.new()
	grad.set_color(0, Color(0.02, 0.02, 0.07, 0.0))
	grad.set_color(1, Color(0.02, 0.02, 0.08, 0.82))
	var gtex := GradientTexture2D.new()
	gtex.gradient = grad
	gtex.fill_from = Vector2(0.0, 0.0)
	gtex.fill_to = Vector2(0.0, 1.0)
	gtex.width = 8
	gtex.height = 128
	var shade := TextureRect.new()
	shade.texture = gtex
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.anchor_left = 0.0
	shade.anchor_right = 1.0
	shade.anchor_top = 0.38
	shade.anchor_bottom = 1.0
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(shade)

	# 상단 가독성 그라디언트(로고 뒤)
	var grad2 := Gradient.new()
	grad2.set_color(0, Color(0.02, 0.02, 0.08, 0.62))
	grad2.set_color(1, Color(0.02, 0.02, 0.08, 0.0))
	var gtex2 := GradientTexture2D.new()
	gtex2.gradient = grad2
	gtex2.fill_from = Vector2(0.0, 0.0)
	gtex2.fill_to = Vector2(0.0, 1.0)
	gtex2.width = 8
	gtex2.height = 128
	var shade2 := TextureRect.new()
	shade2.texture = gtex2
	shade2.stretch_mode = TextureRect.STRETCH_SCALE
	shade2.anchor_left = 0.0
	shade2.anchor_right = 1.0
	shade2.anchor_top = 0.0
	shade2.anchor_bottom = 0.34
	shade2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(shade2)

	# 우상단: 소리·설정 아이콘 버튼
	var top_right := HBoxContainer.new()
	top_right.anchor_left = 1.0
	top_right.anchor_right = 1.0
	top_right.offset_left = -200
	top_right.offset_right = -20
	top_right.offset_top = 14
	top_right.offset_bottom = 110
	top_right.alignment = BoxContainer.ALIGNMENT_END
	top_right.add_theme_constant_override("separation", 6)
	root.add_child(top_right)
	_sound_btn = UiTheme.make_icon_button("btn-sound.png", 72.0)
	_sound_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_sound_btn.pressed.connect(_toggle_sound)
	top_right.add_child(_sound_btn)
	var gear := UiTheme.make_icon_button("btn-settings.png", 84.0)
	gear.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	gear.pressed.connect(func() -> void: get_tree().change_scene_to_file(SETTINGS_SCENE))
	top_right.add_child(gear)

	# 로고
	var logo_box := VBoxContainer.new()
	logo_box.anchor_left = 0.5
	logo_box.anchor_right = 0.5
	logo_box.anchor_top = 0.0
	logo_box.anchor_bottom = 0.0
	logo_box.offset_left = -560
	logo_box.offset_right = 560
	logo_box.offset_top = 30
	logo_box.offset_bottom = 250
	logo_box.alignment = BoxContainer.ALIGNMENT_BEGIN
	logo_box.add_theme_constant_override("separation", -6)
	logo_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(logo_box)
	var title := UiTheme.make_label("박서준 차차차", 124, Color(1.0, 0.85, 0.2), 22)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.rotation_degrees = -2.2
	title.resized.connect(func() -> void: title.pivot_offset = title.size * 0.5)
	logo_box.add_child(title)
	var sub := UiTheme.make_label("아빠 차 화이트 SUV와 떠나는 노을 해안 질주", 30, Color(0.96, 0.98, 1.0), 8, "bold")
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	logo_box.add_child(sub)

	# 하단: 난이도 · 달려라! · 최고 기록
	var bottom := VBoxContainer.new()
	bottom.anchor_left = 0.5
	bottom.anchor_right = 0.5
	bottom.anchor_top = 1.0
	bottom.anchor_bottom = 1.0
	bottom.offset_left = -520
	bottom.offset_right = 520
	bottom.offset_top = -326
	bottom.offset_bottom = -18
	bottom.alignment = BoxContainer.ALIGNMENT_END
	bottom.add_theme_constant_override("separation", 8)
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bottom)

	var diff_row := HBoxContainer.new()
	diff_row.alignment = BoxContainer.ALIGNMENT_CENTER
	diff_row.add_theme_constant_override("separation", 18)
	bottom.add_child(diff_row)
	var left_btn := UiTheme.make_icon_button("btn-left.png", 84.0)
	left_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	left_btn.pressed.connect(func() -> void: _cycle_difficulty(-1))
	diff_row.add_child(left_btn)
	var diff_box := VBoxContainer.new()
	diff_box.custom_minimum_size = Vector2(420, 0)
	diff_box.alignment = BoxContainer.ALIGNMENT_CENTER
	diff_box.add_theme_constant_override("separation", -4)
	diff_row.add_child(diff_box)
	_difficulty_label = UiTheme.make_label("보통", 50, Color(1.0, 0.86, 0.3), 10)
	_difficulty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	diff_box.add_child(_difficulty_label)
	_difficulty_short = UiTheme.make_label("", 22, Color(0.92, 0.97, 1.0), 6, "bold")
	_difficulty_short.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	diff_box.add_child(_difficulty_short)
	var right_btn := UiTheme.make_icon_button("btn-right.png", 84.0)
	right_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	right_btn.pressed.connect(func() -> void: _cycle_difficulty(1))
	diff_row.add_child(right_btn)

	_start_btn = UiTheme.make_pill_button("달려라!", "go", 68, Vector2(520, 152))
	_start_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_start_btn.pressed.connect(_on_start_pressed)
	bottom.add_child(_start_btn)

	var best_row := HBoxContainer.new()
	best_row.alignment = BoxContainer.ALIGNMENT_CENTER
	best_row.add_theme_constant_override("separation", 10)
	bottom.add_child(best_row)
	var coin := TextureRect.new()
	coin.texture = UiTheme.texture("icon-coin.png")
	coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	coin.custom_minimum_size = Vector2(44, 44)
	coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	best_row.add_child(coin)
	_best_label = UiTheme.make_label("", 25, Color(1.0, 0.96, 0.82), 6, "bold")
	best_row.add_child(_best_label)

	_remote_label = UiTheme.make_label("", 20, Color(0.42, 0.92, 1.0), 5, "bold")
	_remote_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bottom.add_child(_remote_label)


func _cycle_difficulty(step: int) -> void:
	SettingsStore.cycle_difficulty(step)
	_refresh_difficulty()


func _refresh_difficulty() -> void:
	var id := String(SettingsStore.get_value("difficulty", "normal"))
	_difficulty_label.text = Difficulty.label_of(id)
	_difficulty_short.text = Difficulty.short_of(id)


func _refresh_best() -> void:
	var best := _client.local_best()
	if best.is_empty():
		_best_label.text = "아직 기록이 없어요 — 첫 출발을 기다리는 중!"
	else:
		_best_label.text = "내 최고 기록  %s점 · %s · 최대 콤보 ×%d" % [
			_thousands(int(best.get("score", 0))),
			_format_distance(int(best.get("distance", 0))),
			int(best.get("max_combo", 0)),
		]


func _fetch_remote_best() -> void:
	var scores := await _client.fetch_scores(1)
	if scores.is_empty():
		_remote_label.text = "공유 리더보드: 오프라인 (이 기기 기록으로 계속)"
		return
	var top: Dictionary = scores[0]
	_remote_label.text = "공유 1위  %s  %s점 · 최대 콤보 ×%d" % [
		str(top.get("name", "박서준")),
		_thousands(int(top.get("score", 0))),
		int(top.get("max_combo", 0)),
	]


func _toggle_sound() -> void:
	SettingsStore.set_value("muted", not bool(SettingsStore.get_value("muted", false)))


func _refresh_sound() -> void:
	var muted := bool(SettingsStore.get_value("muted", false))
	_last_muted = muted
	if _sound_btn != null:
		_sound_btn.texture_normal = UiTheme.texture("btn-mute.png" if muted else "btn-sound.png")


func _on_settings_changed(_settings: Dictionary) -> void:
	_refresh_sound()
	_refresh_difficulty()


func _on_start_pressed() -> void:
	get_tree().change_scene_to_file(RACE_SCENE)


func _load_tex(path: String) -> Texture2D:
	if not ResourceLoader.exists(path):
		return null
	var res = load(path)
	if res is Texture2D:
		return res
	return null


func _thousands(value: int) -> String:
	var text := str(absi(value))
	var out := ""
	while text.length() > 3:
		out = "," + text.substr(text.length() - 3) + out
		text = text.substr(0, text.length() - 3)
	return ("-" if value < 0 else "") + text + out


func _format_distance(metres: int) -> String:
	var km := float(metres) / 1000.0
	if km >= 10.0:
		return "%d km" % int(round(km))
	return "%.2f km" % km
