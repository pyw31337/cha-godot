class_name RaceScreen
extends Node3D
## 주행 화면 — WorldBuilder(밝은 카툰 해안도로) + GV80/탱크/스포츠카 + SimCore 규칙 + HUD + 사운드 + 카메라.
## 세이프에어리어·3해상도(1280×800 / 1080×900 / 450×1000) 대응.

signal exit_to_title

const COUNTDOWN_SEC := 3.2
const PICKUP_FLY_SPEED := 24.0

var sim: SimCore
var world: WorldBuilder
var hero_root: Node3D
var gv80: Node3D
var tank_node: Node3D
var sport_node: Node3D
var camera: Camera3D
var leaderboard: LeaderboardClient

var state: String = "countdown"
var countdown: float = COUNTDOWN_SEC
var _countdown_step: int = -1
var _shake: float = 0.0
var _cam_punch: float = 0.0
var _cam_dist: float = 8.2
var _cam_height: float = 3.3
var _cam_fov: float = 62.0
var _cam_x: float = 0.0
var _prev_x: float = 0.0
var _prev_speed: float = 24.0
var _wheel_spin: float = 0.0
var _lean: float = 0.0
var _yaw_off: float = 0.0
var _pitch: float = 0.0
var _hitstop: float = 0.0
var _flash: float = 0.0
var _mood_stage: int = 0
var _time: float = 0.0
var _over_timer: float = -1.0
var _result_shown: bool = false
var _rank: int = 0
var _submitted: bool = false
var _rank_label: Label
var _best_info: Dictionary = {}

# HUD
var hud_layer: CanvasLayer
var hud_root: Control
var _lbl_score: Label
var _lbl_dist: Label
var _lbl_combo: Label
var _lbl_fuel_pct: Label
var _fuel_bar: Control
var _fuel_segs: Array[ColorRect] = []
var _fuel_seg_w: float = 19.0
var _lbl_gold: Label
var _lbl_speed: Label
var _lbl_speed_bar: Control
var _fever_bar: Control
var _combo_panel: PanelContainer
var _callout: Label
var _callout_tw: Tween
var _turbo_btn: TextureButton
var _turbo_pips: Array[ColorRect] = []
var _speed_lines: Control
var _popup_layer: Control
var _btn_sound: TextureButton
var _count_label: Label
var _hint_label: Label
var _overlay_root: Control
var _pause_panel: Control

# 액터 뷰 / 스파크
var _views: Dictionary = {}
var _spark_mm: MultiMesh
var _sparks: Array[Dictionary] = []
var _instance_counter: int = 0
var _flame_nodes: Array[Node3D] = []
var _compact: bool = false


func _ready() -> void:
	sim = SimCore.new()
	sim.setup(SettingsStore.difficulty_id())
	world = WorldBuilder.new()
	world.name = "World"
	add_child(world)
	_build_vehicles()
	_build_camera()
	_build_sparks()
	leaderboard = LeaderboardClient.new()
	add_child(leaderboard)
	_build_hud()
	_apply_world_mood(0.0, 0)
	AudioBusManager.play_bgm_race(true)
	AudioBusManager.set_fever(false)


func _build_vehicles() -> void:
	hero_root = Node3D.new()
	hero_root.name = "HeroRoot"
	add_child(hero_root)
	gv80 = Gv80Builder.build_full()
	gv80.name = "GV80"
	hero_root.add_child(gv80)
	tank_node = MeshInstance3D.new()
	(tank_node as MeshInstance3D).mesh = TrafficFactory.build_tank()
	tank_node.visible = false
	hero_root.add_child(tank_node)
	sport_node = MeshInstance3D.new()
	(sport_node as MeshInstance3D).mesh = TrafficFactory.build_sport()
	sport_node.visible = false
	hero_root.add_child(sport_node)
	for nm in ["BoostFlameL", "BoostFlameR"]:
		var fl: Node3D = gv80.get_node_or_null(nm) as Node3D
		if fl != null:
			_flame_nodes.append(fl)


func _build_camera() -> void:
	camera = Camera3D.new()
	camera.fov = _cam_fov
	camera.near = 0.25
	camera.far = 700.0
	add_child(camera)
	camera.current = true


func _build_sparks() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(0.7, 0.7)
	_spark_mm = MultiMesh.new()
	_spark_mm.transform_format = MultiMesh.TRANSFORM_3D
	_spark_mm.mesh = quad
	_spark_mm.instance_count = 56
	for i in 56:
		_spark_mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3(0, -100, 0)))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = _spark_mm
	mmi.material_override = Mats.spark(Color(1.0, 0.86, 0.35))
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	for i in 56:
		_sparks.append({"life": 0.0, "max_life": 1.0, "pos": Vector3.ZERO, "vel": Vector3.ZERO, "size": 1.0})


# ================================================================ HUD

func _build_hud() -> void:
	hud_layer = CanvasLayer.new()
	hud_layer.layer = 5
	add_child(hud_layer)

	# 속도선 (HUD 아래 레이어)
	var sl_layer := CanvasLayer.new()
	sl_layer.layer = 3
	add_child(sl_layer)
	_speed_lines = SpeedLines.new()
	_speed_lines.set_anchors_preset(Control.PRESET_FULL_RECT)
	_speed_lines.anchor_right = 1.0
	_speed_lines.anchor_bottom = 1.0
	_speed_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sl_layer.add_child(_speed_lines)

	hud_root = Control.new()
	hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_root.anchor_right = 1.0
	hud_root.anchor_bottom = 1.0
	hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_layer.add_child(hud_root)

	_compact = get_viewport().get_visible_rect().size.x < 900.0
	var safe := UiKit.safe_root()
	hud_root.add_child(safe)
	UiKit.apply_safe_margin(safe, 20, 14)

	# ---- 상단 바
	var top := VBoxContainer.new()
	top.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	safe.add_child(top)
	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 12)
	top.add_child(top_row)

	# 왼쪽: 연료 카드 + 코인
	var left_box := VBoxContainer.new()
	left_box.add_theme_constant_override("separation", 8)
	left_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_box.size_flags_stretch_ratio = 1.0
	top_row.add_child(left_box)
	var fuel_panel := UiKit.panel(Color(0.06, 0.09, 0.20, 0.80), UiKit.INK, 4, 22, 4)
	fuel_panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	left_box.add_child(fuel_panel)
	var fuel_hb := HBoxContainer.new()
	fuel_hb.add_theme_constant_override("separation", 8)
	fuel_panel.add_child(fuel_hb)
	var fuel_icon := TextureRect.new()
	fuel_icon.texture = UiKit.tex("icon-fuel")
	fuel_icon.custom_minimum_size = Vector2(46, 46)
	fuel_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fuel_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	fuel_hb.add_child(fuel_icon)
	var fuel_vb := VBoxContainer.new()
	fuel_vb.add_theme_constant_override("separation", 2)
	fuel_hb.add_child(fuel_vb)
	_lbl_fuel_pct = UiKit.label("연료 100%", 24, UiKit.WHITE, 5, UiKit.INK)
	fuel_vb.add_child(_lbl_fuel_pct)
	_fuel_bar = Control.new()
	_fuel_seg_w = 12.5 if _compact else 19.0
	_fuel_bar.custom_minimum_size = Vector2(_fuel_seg_w * 12.0, 20)
	fuel_vb.add_child(_fuel_bar)
	for i in 12:
		var seg := ColorRect.new()
		seg.color = Color(0.30, 0.90, 0.45)
		seg.position = Vector2(float(i) * _fuel_seg_w, 0)
		seg.size = Vector2(_fuel_seg_w - 4.0, 18)
		_fuel_bar.add_child(seg)
		_fuel_segs.append(seg)
	var coin_hb := HBoxContainer.new()
	coin_hb.add_theme_constant_override("separation", 6)
	left_box.add_child(coin_hb)
	var coin_icon := TextureRect.new()
	coin_icon.texture = UiKit.tex("icon-coin")
	coin_icon.custom_minimum_size = Vector2(40, 40)
	coin_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	coin_hb.add_child(coin_icon)
	_lbl_gold = UiKit.label("0", 30, UiKit.YELLOW, 6, UiKit.INK)
	coin_hb.add_child(_lbl_gold)

	# 가운데: 점수 · 거리 · 콤보 · 피버
	var center_box := VBoxContainer.new()
	center_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_box.size_flags_stretch_ratio = 1.6
	center_box.add_theme_constant_override("separation", 0)
	top_row.add_child(center_box)
	_lbl_score = UiKit.label("0", 52 if _compact else 64, UiKit.WHITE, 10 if _compact else 12, UiKit.INK, "title")
	_lbl_score.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center_box.add_child(_lbl_score)
	_lbl_dist = UiKit.label("0 m", 24, UiKit.CREAM, 5, UiKit.INK)
	_lbl_dist.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center_box.add_child(_lbl_dist)
	# 콤보 배지
	_combo_panel = UiKit.panel(Color(1.0, 0.62, 0.12, 0.92), UiKit.INK, 4, 18, 0)
	_combo_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_combo_panel.visible = false
	center_box.add_child(_combo_panel)
	_lbl_combo = UiKit.label("차차차! ×1", 26 if _compact else 30, UiKit.WHITE, 6, UiKit.INK, "title")
	_lbl_combo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_combo_panel.add_child(_lbl_combo)
	# 피버 게이지
	_fever_bar = FeverBar.new()
	_fever_bar.custom_minimum_size = Vector2(180 if _compact else 260, 22)
	_fever_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	center_box.add_child(_fever_bar)

	# 오른쪽: 사운드/일시정지
	var right_box := HBoxContainer.new()
	right_box.add_theme_constant_override("separation", 6)
	right_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_box.alignment = BoxContainer.ALIGNMENT_END
	top_row.add_child(right_box)
	_btn_sound = UiKit.icon_button("btn-sound", 62)
	_btn_sound.pressed.connect(_on_sound_pressed)
	right_box.add_child(_btn_sound)
	var btn_pause := UiKit.icon_button("btn-pause", 62)
	btn_pause.pressed.connect(_on_pause_pressed)
	right_box.add_child(btn_pause)
	_refresh_sound_icon()

	# ---- 하단 컨트롤 (좌: 터보/◀ · 우: 점프/▶ · 가운데: 속도계)
	var bottom_mc := MarginContainer.new()
	bottom_mc.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom_mc.anchor_top = 1.0
	bottom_mc.anchor_right = 1.0
	bottom_mc.anchor_bottom = 1.0
	bottom_mc.offset_top = -330.0
	bottom_mc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.apply_safe_margin(bottom_mc, 20, 12)
	hud_root.add_child(bottom_mc)
	var ctrl := Control.new()
	ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_mc.add_child(ctrl)

	# 왼쪽 컬럼: 터보 위 / ◀ 아래
	var left_col := VBoxContainer.new()
	left_col.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	left_col.anchor_top = 1.0
	left_col.anchor_bottom = 1.0
	left_col.offset_left = 0
	left_col.offset_top = -300
	left_col.offset_bottom = 0
	left_col.offset_right = 190
	left_col.alignment = BoxContainer.ALIGNMENT_END
	left_col.add_theme_constant_override("separation", 2)
	left_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ctrl.add_child(left_col)
	_turbo_btn = _make_hold_button("btn-turbo", 150, func() -> void: _press_turbo())
	left_col.add_child(_turbo_btn)
	var pips := HBoxContainer.new()
	pips.alignment = BoxContainer.ALIGNMENT_CENTER
	pips.add_theme_constant_override("separation", 6)
	pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_col.add_child(pips)
	for i in 3:
		var pip := ColorRect.new()
		pip.custom_minimum_size = Vector2(30, 10)
		pip.color = Color(1.0, 0.72, 0.15)
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pips.add_child(pip)
		_turbo_pips.append(pip)
	var btn_left := _make_hold_button("btn-left", 172, func() -> void: _press_steer(-1))
	left_col.add_child(btn_left)

	# 오른쪽 컬럼: 점프 위 / ▶ 아래
	var right_col := VBoxContainer.new()
	right_col.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	right_col.anchor_left = 1.0
	right_col.anchor_top = 1.0
	right_col.anchor_right = 1.0
	right_col.anchor_bottom = 1.0
	right_col.offset_left = -190
	right_col.offset_right = 0
	right_col.offset_top = -300
	right_col.offset_bottom = 0
	right_col.alignment = BoxContainer.ALIGNMENT_END
	right_col.add_theme_constant_override("separation", 2)
	right_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ctrl.add_child(right_col)
	var btn_jump := _make_hold_button("btn-jump", 150, func() -> void: _press_jump())
	right_col.add_child(btn_jump)
	var btn_right := _make_hold_button("btn-right", 172, func() -> void: _press_steer(1))
	right_col.add_child(btn_right)

	# 가운데 속도계
	var speed_panel := UiKit.panel(Color(0.06, 0.09, 0.20, 0.80), UiKit.INK, 4, 20, 4)
	speed_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	speed_panel.anchor_left = 0.5
	speed_panel.anchor_right = 0.5
	speed_panel.anchor_top = 1.0
	speed_panel.anchor_bottom = 1.0
	speed_panel.offset_left = -104 if _compact else -120
	speed_panel.offset_right = 104 if _compact else 120
	speed_panel.offset_top = -112
	speed_panel.offset_bottom = -14
	speed_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ctrl.add_child(speed_panel)
	var svb := VBoxContainer.new()
	svb.add_theme_constant_override("separation", 0)
	svb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	speed_panel.add_child(svb)
	_lbl_speed = UiKit.label("0 km/h", 34 if _compact else 40, UiKit.WHITE, 7 if _compact else 8, UiKit.INK, "title")
	_lbl_speed.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	svb.add_child(_lbl_speed)
	_lbl_speed_bar = SpeedBar.new()
	_lbl_speed_bar.custom_minimum_size = Vector2(176 if _compact else 210, 12)
	svb.add_child(_lbl_speed_bar)

	# 콜아웃 (중앙 상단)
	_callout = UiKit.label("", 78, UiKit.YELLOW, 16, UiKit.INK, "title")
	_callout.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_callout.anchor_left = 0.5
	_callout.anchor_right = 0.5
	_callout.anchor_top = 0.0
	_callout.anchor_bottom = 0.0
	var cw: float = 340.0 if _compact else 560.0
	_callout.offset_left = -cw
	_callout.offset_right = cw
	_callout.offset_top = 300.0 if _compact else 250.0
	_callout.offset_bottom = (360.0 if _compact else 360.0) + (50.0 if _compact else 0.0)
	_callout.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_callout.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_callout.modulate.a = 0.0
	_callout.pivot_offset = Vector2(cw, 55)
	hud_root.add_child(_callout)

	# 팝업 레이어
	_popup_layer = Control.new()
	_popup_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_popup_layer.anchor_right = 1.0
	_popup_layer.anchor_bottom = 1.0
	_popup_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(_popup_layer)

	# 카운트다운 라벨
	_count_label = UiKit.label("", 170, UiKit.YELLOW, 24, UiKit.INK, "title")
	_count_label.set_anchors_preset(Control.PRESET_CENTER)
	_count_label.anchor_left = 0.5
	_count_label.anchor_right = 0.5
	_count_label.anchor_top = 0.5
	_count_label.anchor_bottom = 0.5
	_count_label.offset_left = -300
	_count_label.offset_right = 300
	_count_label.offset_top = -200
	_count_label.offset_bottom = 20
	_count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_count_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hud_root.add_child(_count_label)

	_hint_label = UiKit.label("◀ ▶ 버튼·스와이프: 차로 이동   ⬆ 점프   🔥 터보", 18 if _compact else 22, UiKit.CREAM, 4, UiKit.INK)
	_hint_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_hint_label.anchor_left = 0.5
	_hint_label.anchor_right = 0.5
	_hint_label.anchor_top = 1.0
	_hint_label.anchor_bottom = 1.0
	var hw: float = 340.0 if _compact else 420.0
	_hint_label.offset_left = -hw
	_hint_label.offset_right = hw
	_hint_label.offset_top = -140.0 if _compact else -152.0
	_hint_label.offset_bottom = -108.0 if _compact else -120.0
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud_root.add_child(_hint_label)

	_overlay_root = Control.new()
	_overlay_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay_root.anchor_right = 1.0
	_overlay_root.anchor_bottom = 1.0
	_overlay_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(_overlay_root)


func _make_hold_button(tex_name: String, size: float, on_down: Callable) -> TextureButton:
	var b := UiKit.icon_button(tex_name, size)
	b.modulate = Color(1, 1, 1, 1)
	b.button_down.connect(func() -> void:
		b.modulate = Color(1.18, 1.18, 1.18, 1.0)
		on_down.call()
	)
	b.button_up.connect(func() -> void:
		b.modulate = Color(1, 1, 1, 1)
	)
	return b


func _press_steer(dir: int) -> void:
	if state != "play":
		return
	sim.request_steer(dir)


func _press_jump() -> void:
	if state != "play":
		return
	sim.request_jump()


func _press_turbo() -> void:
	if state != "play":
		return
	sim.request_turbo()


func _on_sound_pressed() -> void:
	var cur: float = float(SettingsStore.get_value("master", 0.9))
	SettingsStore.set_value("master", 0.0 if cur > 0.05 else 0.9)
	AudioBusManager.apply_volumes()
	_refresh_sound_icon()


func _refresh_sound_icon() -> void:
	var muted: bool = float(SettingsStore.get_value("master", 0.9)) <= 0.05
	if _btn_sound != null:
		_btn_sound.texture_normal = UiKit.tex("btn-mute" if muted else "btn-sound")


# ================================================================ 입력

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var ke := event as InputEventKey
		if ke.pressed and not ke.echo:
			match ke.keycode:
				KEY_LEFT, KEY_A:
					_press_steer(-1)
				KEY_RIGHT, KEY_D:
					_press_steer(1)
				KEY_UP, KEY_W, KEY_SPACE:
					_press_jump()
				KEY_DOWN, KEY_S, KEY_SHIFT:
					_press_turbo()
				KEY_ESCAPE, KEY_P:
					_on_pause_pressed()
	elif event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			_touch_start = st.position
			_touch_active = true
	elif event is InputEventScreenDrag:
		var dr := event as InputEventScreenDrag
		if _touch_active:
			_touch_accum += dr.relative
			var th_x: float = 30.0 * _ui_scale()
			var th_y: float = 34.0 * _ui_scale()
			if _touch_accum.x > th_x:
				_touch_accum = Vector2.ZERO
				_press_steer(1)
			elif _touch_accum.x < -th_x:
				_touch_accum = Vector2.ZERO
				_press_steer(-1)
			elif _touch_accum.y < -th_y:
				_touch_accum = Vector2.ZERO
				_press_jump()
			elif _touch_accum.y > th_y * 1.3:
				_touch_accum = Vector2.ZERO
				_press_turbo()
	elif event is InputEventScreenTouch:
		_touch_active = false


var _touch_start: Vector2 = Vector2.ZERO
var _touch_accum: Vector2 = Vector2.ZERO
var _touch_active: bool = false


func _ui_scale() -> float:
	var sz: Vector2 = get_viewport().get_visible_rect().size
	return maxf(0.35, sz.x / 1280.0)


# ================================================================ 프레임

func _process(delta: float) -> void:
	_time += delta
	delta = minf(delta, 0.05)
	if state == "paused":
		return
	if _hitstop > 0.0:
		_hitstop -= delta
		_update_visuals(delta * 0.15)
		return
	if state == "countdown":
		_step_countdown(delta)
	elif state == "play":
		var prev_s: float = sim.speed
		sim.step(delta)
		_prev_speed = prev_s
		_handle_events()
		if sim.status == "over":
			_enter_over()
	elif state == "over":
		_over_timer -= delta
		if not _result_shown and _over_timer <= 0.0:
			_result_shown = true
			_show_result()
	_update_visuals(delta)
	_update_hud(delta)


func _step_countdown(delta: float) -> void:
	countdown -= delta
	var step: int = int(ceil(countdown - 0.7))
	if countdown <= 0.7 and _countdown_step != 0:
		_countdown_step = 0
		_count_label.text = "GO!"
		_count_label.add_theme_color_override("font_color", UiKit.YELLOW)
		AudioBusManager.play_sfx("start")
		AudioBusManager.play_voice("start")
		state = "play"
		sim.elapsed = 0.0
		_count_label.set_meta("go_at", _time)
		return
	if step != _countdown_step and step > 0:
		_countdown_step = step
		_count_label.text = str(step)
		_count_label.add_theme_color_override("font_color", UiKit.WHITE)
		AudioBusManager.play_sfx("count")
	# GO 표시 페이드
	if _count_label.text == "GO!":
		var t: float = _time - float(_count_label.get_meta("go_at", _time))
		_count_label.modulate.a = clampf(1.0 - t / 0.8, 0.0, 1.0)
		_count_label.scale = Vector2.ONE * (1.0 + 0.25 * clampf(1.0 - t * 3.0, 0.0, 1.0))


func _enter_over() -> void:
	state = "over"
	_over_timer = 1.1
	AudioBusManager.set_fever(false)
	AudioBusManager.stop_bgm()
	AudioBusManager.play_sfx("break")
	_callout_text("연료 소진!" if sim.death_reason == "fuel" else "쿵! 연료 소진!", Color(1.0, 0.4, 0.3), 1.4, 84)
	_best_info = SettingsStore.record_run(sim.score_value(), int(sim.distance), sim.combo_best, sim.gold)
	_submit_score()


func _submit_score() -> void:
	if _submitted:
		return
	_submitted = true
	var nm: String = String(SettingsStore.get_value("nickname", "박서준"))
	if LeaderboardClient.offline_mode:
		_rank = 1
		if _rank_label != null and is_instance_valid(_rank_label):
			_rank_label.text = "오프라인 검수 모드 · 기록 저장됨"
		return
	var res: Dictionary = await leaderboard.submit_score(nm, sim.score_value(), int(sim.distance), sim.combo_best)
	_rank = int(res.get("rank", 0))
	if _rank_label != null and is_instance_valid(_rank_label):
		_rank_label.text = ("🏆 명예의 전당 %d위!" % _rank) if _rank > 0 else ("오프라인 기록 · 최고 %d점" % int(_best_info.get("prev_best", 0)))


# ================================================================ 시각 업데이트

func _update_visuals(delta: float) -> void:
	var ps: float = sim.distance
	world.update_world(ps, delta)
	_update_hero(delta)
	_update_camera(delta)
	_update_actors(delta)
	_update_sparks(delta)
	# 피버/제로의 영역 분위기
	var stg: int = sim.stage
	if sim.fever and stg < 7:
		stg = 7
	_apply_world_mood(sim.fever_mix, stg)


func _apply_world_mood(mix_v: float, stage_idx: int) -> void:
	world.apply_mood(mix_v, stage_idx, _time)
	_shake = maxf(_shake, 0.0)


func _update_hero(delta: float) -> void:
	var ps: float = sim.distance
	var px: float = sim.x
	var vx: float = (px - _prev_x) / maxf(delta, 0.001)
	_prev_x = px
	_lean = lerpf(_lean, clampf(-vx * 0.012, -0.10, 0.10), clampf(delta * 10.0, 0.0, 1.0))
	_yaw_off = lerpf(_yaw_off, clampf(vx * 0.008, -0.09, 0.09), clampf(delta * 10.0, 0.0, 1.0))
	_wheel_spin += sim.speed * delta / Gv80Builder.WHEEL_R
	var show_gv: bool = sim.tank_t <= 0.0 and sim.sport_t <= 0.0
	gv80.visible = show_gv
	tank_node.visible = sim.tank_t > 0.0
	sport_node.visible = sim.sport_t > 0.0
	# 탱크/스포츠도 같은 루트에서 변형
	if tank_node.visible:
		gv80.visible = false
	# 바퀴 회전
	for wname in ["WheelFL", "WheelFR", "WheelRL", "WheelRR"]:
		var w: Node3D = gv80.get_node_or_null(wname) as Node3D
		if w != null:
			w.rotation.x = _wheel_spin if wname.ends_with("L") else -_wheel_spin
	# 부스트 불꽃
	var flame_on: bool = (sim.boost > 0.0 or sim.fever or sim.tank_t > 0.0 or sim.sport_t > 0.0) and state == "play"
	for fl in _flame_nodes:
		fl.visible = flame_on
		if flame_on:
			var sc: float = 0.8 + 0.35 * sin(_time * 38.0) + (0.5 if sim.tank_t > 0.0 else 0.0)
			fl.scale = Vector3(1.0, sc, 1.0)
	# 루트 전진 + 자세
	var pos := Road.point(ps, px, sim.y + 0.04)
	hero_root.position = pos
	hero_root.rotation = Vector3(0.0, Road.yaw(ps), 0.0)
	# 차체 자세 (피치/리어/스턴트)
	var accel: float = (sim.speed - _prev_speed) / maxf(delta, 0.001)
	_pitch = lerpf(_pitch, clampf(accel * 0.004, -0.05, 0.05) - sim.nod * 0.09, clampf(delta * 12.0, 0.0, 1.0))
	var roll_v: float = _lean + sim.flip
	var yaw_v: float = _yaw_off + (sim.spin_yaw if sim.stunt == "flat" else 0.0)
	hero_root.rotation.y = Road.yaw(ps) + yaw_v
	hero_root.rotation.x = 0.0
	hero_root.rotation.z = road_bank(ps) * 0.0
	# 차체(자식)에 피치·롤 적용: hero_root 회전은 도로 요 + 스턴트, 자식 모델에 추가 기울기
	var model: Node3D = tank_node if tank_node.visible else (sport_node if sport_node.visible else gv80)
	model.rotation.x = _pitch
	model.rotation.z = _lean * 0.6 + sim.flip
	# 노면 그림자 스쿼시 등은 생략 (실제 그림자 사용)
	# 크래시 셰이크
	if sim.crash_shake > 0.0:
		_shake = maxf(_shake, sim.crash_shake * 0.55)


func road_bank(_s: float) -> float:
	return 0.0


func _update_camera(delta: float) -> void:
	var ps: float = sim.distance
	var aspect: float = _aspect()
	var portrait: bool = aspect < 0.9
	# 동적 거리: 저속 가까이 · 고속/터보/피버 멀리
	var sp_n: float = clampf((sim.speed - 24.0) / 36.0, 0.0, 1.0)
	var want_dist: float = lerpf(7.6, 10.6, sp_n)
	var want_h: float = lerpf(3.1, 4.0, sp_n)
	if sim.boost > 0.0 or sim.fever or sim.sport_t > 0.0:
		want_dist += 1.3
		want_h += 0.35
	if sim.tank_t > 0.0:
		want_dist += 1.0
		want_h += 0.5
	if portrait:
		want_dist *= 0.84
		want_h *= 0.92
	_cam_dist = lerpf(_cam_dist, want_dist, clampf(delta * 2.6, 0.0, 1.0))
	_cam_height = lerpf(_cam_height, want_h, clampf(delta * 2.6, 0.0, 1.0))
	_cam_x = lerpf(_cam_x, sim.x * 0.62, clampf(delta * 5.0, 0.0, 1.0))
	var want_fov: float = lerpf(60.0, 70.0, sp_n)
	if sim.boost > 0.0:
		want_fov += 9.0
	if sim.fever:
		want_fov += 5.0
	if sim.sport_t > 0.0:
		want_fov += 8.0
	if portrait:
		want_fov = want_fov * 0.90
	_cam_punch = maxf(0.0, _cam_punch - delta * 3.0)
	_cam_fov = lerpf(_cam_fov, want_fov + _cam_punch * 6.0, clampf(delta * 4.0, 0.0, 1.0))
	camera.fov = _cam_fov
	camera.keep_aspect = Camera3D.KEEP_WIDTH if portrait else Camera3D.KEEP_HEIGHT
	# 추적 위치
	var shake_amt: float = _shake * float(SettingsStore.get_value("shake", 1.0))
	_shake = maxf(0.0, _shake - delta * 2.4)
	var sh := Vector3(sin(_time * 61.0) * shake_amt * 0.35, sin(_time * 47.0 + 1.3) * shake_amt * 0.30, 0.0) if shake_amt > 0.001 else Vector3.ZERO
	var cam_pos: Vector3 = Road.point(ps - _cam_dist, _cam_x, _cam_height + sim.y * 0.45) + sh
	var look_pos: Vector3 = Road.point(ps + 7.5, sim.x * 0.80, 1.25 + sim.y * 0.5) + sh * 0.5
	camera.look_at_from_position(cam_pos, look_pos, Vector3.UP)


func _aspect() -> float:
	var sz: Vector2 = get_viewport().get_visible_rect().size
	if sz.y <= 0.0:
		return 1.6
	return sz.x / sz.y


func _update_actors(delta: float) -> void:
	var ps: float = sim.distance
	var alive_keys := {}
	for a in sim.actors:
		if not a.alive:
			continue
		if a.z < -6.0 and not (a.kind == "ramp" or a.kind == "ramp_roll"):
			continue
		var key: int = a.get_instance_id()
		alive_keys[key] = true
		var node: Node3D = _views.get(key, null) as Node3D
		if node == null:
			node = _make_actor_view(a)
			_views[key] = node
		var s_a: float = ps + a.z
		var rot_y: float = Road.yaw(s_a)
		var extra_y: float = a.y
		if a.kind == "coin":
			extra_y = 0.95 + sin(a.bob * 3.0 + float(a.lane)) * 0.12
			node.rotation = Vector3(PI * 0.5, _time * 3.2 + float(a.lane), 0.0)
		elif a.kind == "fuel":
			extra_y = 0.1 + sin(a.bob * 2.6) * 0.08
			node.rotation = Vector3(0.0, sin(a.bob * 1.5) * 0.4, 0.0)
		elif a.kind == "tank" or a.kind == "sport":
			extra_y = 0.2 + sin(a.bob * 2.4) * 0.12
			node.rotation = Vector3(0.0, _time * 2.0, 0.0)
		elif a.kind == "ramp" or a.kind == "ramp_roll":
			extra_y = 0.02
			node.rotation = Vector3(0.0, rot_y, 0.0)
		else:
			# 차량: 날아가는 중이면 회전
			var basis := Basis(Vector3.UP, rot_y)
			if a.fly > 0.0:
				basis = basis * Basis(Vector3(1, 0, 0), a.fly_angle) * Basis(Vector3(0, 0, 1), a.fly_angle * 0.6)
				extra_y += 0.0
			node.transform = Transform3D(basis, Road.point(s_a, a.base_x, extra_y))
			continue
		node.position = Road.point(s_a, a.base_x, extra_y)
	# 죽은 액터 뷰 정리
	for key in _views.keys():
		if not alive_keys.has(key):
			var n: Node3D = _views[key] as Node3D
			if is_instance_valid(n):
				n.queue_free()
			_views.erase(key)


func _make_actor_view(a: SimCore.Actor) -> Node3D:
	var mi := MeshInstance3D.new()
	match a.kind:
		"coin":
			mi.mesh = TrafficFactory.build_coin()
			mi.scale = Vector3(0.72, 0.72, 0.72)
		"fuel":
			mi.mesh = TrafficFactory.build_fuel_can()
		"tank", "sport":
			mi.mesh = TrafficFactory.build_pickup(a.kind)
		"ramp":
			mi.mesh = TrafficFactory.build_ramp(false)
		"ramp_roll":
			mi.mesh = TrafficFactory.build_ramp(true)
		_:
			mi.mesh = TrafficFactory.build(a.kind, a.color)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


# ------------------------------------------------------------ 스파크

func _spawn_spark(pos: Vector3, vel: Vector3, life: float, size: float) -> void:
	for sp in _sparks:
		if float(sp["life"]) <= 0.0:
			sp["life"] = life
			sp["max_life"] = life
			sp["pos"] = pos
			sp["vel"] = vel
			sp["size"] = size
			return


func _burst(world_pos: Vector3, count: int, speed: float, up: float, life: float) -> void:
	for i in count:
		var ang: float = randf() * TAU
		var v := Vector3(cos(ang) * speed * randf_range(0.4, 1.0), up * randf_range(0.5, 1.0), sin(ang) * speed * randf_range(0.4, 1.0) + 6.0)
		_spawn_spark(world_pos, v, life * randf_range(0.7, 1.1), randf_range(0.6, 1.2))


func _update_sparks(delta: float) -> void:
	for i in _sparks.size():
		var sp: Dictionary = _sparks[i]
		if float(sp["life"]) <= 0.0:
			continue
		sp["life"] = float(sp["life"]) - delta
		var p: Vector3 = sp["pos"]
		var v: Vector3 = sp["vel"]
		v.y -= 16.0 * delta
		p += v * delta
		sp["pos"] = p
		sp["vel"] = v
		var f: float = clampf(float(sp["life"]) / float(sp["max_life"]), 0.0, 1.0)
		var sc: float = float(sp["size"]) * (0.4 + f * 0.9)
		_spark_mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3(sc, sc, sc)), p))


# ------------------------------------------------------------ 이벤트 처리

func _handle_events() -> void:
	for ev in sim.events:
		var t: String = String(ev.get("type", ""))
		match t:
			"lane":
				AudioBusManager.play_sfx("click", 1.3, 0.1)
			"jump":
				AudioBusManager.play_sfx("jump")
			"land":
				AudioBusManager.play_sfx("land")
				_burst(Road.point(sim.distance, sim.x, 0.2), 5, 3.0, 2.0, 0.3)
			"turbo":
				AudioBusManager.play_sfx("turbo")
				AudioBusManager.play_voice("turbo", 1.05)
				_callout_text("터보!", Color(1.0, 0.62, 0.18), 0.8, 72)
				_cam_punch = maxf(_cam_punch, 0.8)
				_burst(Road.point(sim.distance - 1.5, sim.x, 0.55), 8, 5.0, 4.0, 0.4)
			"turbo_charge":
				AudioBusManager.play_sfx("coin", 1.4)
			"graze":
				var xo: float = float(ev.get("x", 0.0))
				var near: Vector3 = Road.point(sim.distance + 0.5, sim.x + xo * 0.55, 0.9)
				_burst(near, 9 if bool(ev.get("razor", false)) else 5, 6.0, 4.0, 0.35)
				if bool(ev.get("slice", false)):
					AudioBusManager.play_sfx("slice")
					_popup("칼추월! +80", Color(1.0, 0.85, 0.3), xo)
				elif bool(ev.get("razor", false)):
					AudioBusManager.play_sfx("slice", 1.1)
					_popup("아슬아슬! +120", Color(1.0, 0.92, 0.5), xo)
				else:
					AudioBusManager.play_sfx("combo", 1.0, 0.06)
			"combo":
				var c: int = int(ev.get("combo", 0))
				_update_combo_label(c)
				_combo_panel.scale = Vector2(1.18, 1.18)
				var tw := create_tween()
				tw.tween_property(_combo_panel, "scale", Vector2.ONE, 0.18)
			"stage":
				var stg: int = int(ev.get("stage", 0))
				var cname: String = Difficulty.combo_name(int(ev.get("combo", 0)))
				var col: Color = Difficulty.stage_color(stg)
				_callout_text("%s ×%d" % [cname, int(ev.get("combo", 0))], col, 0.95, 86)
				_cam_punch = maxf(_cam_punch, 0.45)
				if stg <= 7:
					AudioBusManager.play_combo_voice(stg)
				elif Difficulty.is_milestone(int(ev.get("combo", 0))):
					AudioBusManager.play_fever_beyond()
				_mood_stage = stg
			"combo_end":
				_combo_panel.visible = false
			"crash":
				var heavy: bool = bool(ev.get("heavy", false))
				AudioBusManager.play_sfx("crash", 0.85 if heavy else 1.0)
				AudioBusManager.play_sfx("skid", 1.0, 0.05)
				_shake = 1.0 if heavy else 0.75
				_cam_punch = 1.0
				_hitstop = 0.06
				var xc: float = float(ev.get("x", 0.0))
				_burst(Road.point(sim.distance - 0.5, sim.x + xc * 0.5, 0.9), 14, 8.0, 6.0, 0.5)
				if bool(ev.get("had_combo", false)):
					_callout_text("콤보 브레이크!", Color(1.0, 0.32, 0.28), 1.05, 82)
				else:
					_callout_text("쿵!", Color(1.0, 0.55, 0.3), 0.85, 96)
				_combo_panel.visible = false
				AudioBusManager.set_fever(false)
			"smash":
				var xsm: float = float(ev.get("x", 0.0))
				_burst(Road.point(sim.distance + 0.5, sim.x + xsm, 1.0), 10, 7.0, 6.0, 0.45)
				AudioBusManager.play_sfx("explode", 1.05, 0.05)
				_cam_punch = maxf(_cam_punch, 0.5)
				_shake = maxf(_shake, 0.4)
			"overhead":
				# 공중 통과(지붕 위) — 점프 오버! / 에어 패스! 보너스 (콤보 미적립)
				var xov: float = float(ev.get("x", 0.0))
				var zov: float = float(ev.get("z", -2.0))
				_burst(Road.point(sim.distance + zov, sim.x + xov, 1.2), 8, 5.0, 3.0, 0.35)
				AudioBusManager.play_sfx("combo", 1.18, 0.04)
				AudioBusManager.play_voice("good", 1.06)
				var label_over: String = "에어 패스!" if String(ev.get("via", "jump")) == "ramp" else "점프 오버!"
				_callout_text("%s +%d" % [label_over, SimCore.OVERHEAD_BONUS], Color(1.0, 0.92, 0.45), 0.95, 78)
				_cam_punch = maxf(_cam_punch, 0.45)
			"domino":
				AudioBusManager.play_sfx("explode", 0.85)
			"cannon":
				AudioBusManager.play_sfx("cannon")
				_shake = maxf(_shake, 0.35)
				_burst(Road.point(sim.distance - 3.2, sim.x, 1.5), 6, 5.0, 3.0, 0.3)
			"explode":
				_burst(Road.point(sim.distance + float(ev.get("z", 5.0)), sim.x + float(ev.get("x", 0.0)), 1.0), 16, 9.0, 5.0, 0.55)
			"pass":
				pass
			"coin":
				AudioBusManager.play_sfx("coin", 1.0, 0.08)
				_popup("+60", Color(1.0, 0.86, 0.25), float(ev.get("x", 0.0)))
			"fuel":
				AudioBusManager.play_sfx("fuel")
				_callout_text("연료 +%d%%" % int(Difficulty.TUNING["fuel_can_amount"]), Color(0.45, 0.95, 0.55), 0.8, 62)
			"pickup_tank":
				AudioBusManager.play_sfx("transform")
				AudioBusManager.play_voice("daedan")
				_callout_text("탱크 변신!", Color(0.7, 0.95, 0.4), 1.1, 88)
				_cam_punch = 0.6
			"pickup_sport":
				AudioBusManager.play_sfx("transform", 1.15)
				_callout_text("스포츠카 변신!", Color(1.0, 0.45, 0.35), 1.1, 84)
				_cam_punch = 0.6
			"tank_end":
				_callout_text("탱크 해제", Color(0.85, 0.9, 1.0), 0.6, 48)
			"sport_end":
				_callout_text("스포츠카 해제", Color(0.85, 0.9, 1.0), 0.6, 48)
			"ramp":
				if not bool(ev.get("roll", false)):
					AudioBusManager.play_sfx("jump", 0.85)
					_callout_text("점프대!", Color(1.0, 0.85, 0.3), 0.7, 64)
				_cam_punch = 0.5
			"stunt_start":
				AudioBusManager.play_sfx("stunt")
				_callout_text("배럴롤!", Color(0.45, 0.95, 1.0), 0.9, 76)
			"stunt":
				var nm: String = String(ev.get("kind", "barrel"))
				var label_txt: String = {"barrel": "배럴롤!", "flat": "플랫스핀!", "cork": "코크스크류!"}.get(nm, "묘기!")
				_callout_text("%s +400" % label_txt, Color(0.45, 0.95, 1.0), 1.0, 74)
				AudioBusManager.play_sfx("checkpoint", 1.1)
				AudioBusManager.play_voice("good")
			"checkpoint":
				AudioBusManager.play_sfx("checkpoint")
				AudioBusManager.play_voice("cp")
				_callout_text("체크포인트! +800", Color(0.4, 0.9, 1.0), 1.1, 70)
				_cam_punch = 0.5
				_burst(Road.point(sim.distance + 2.0, sim.x, 1.2), 14, 8.0, 7.0, 0.6)
			"fever_start":
				AudioBusManager.play_sfx("fever")
				AudioBusManager.play_voice("legend")
				AudioBusManager.set_fever(true)
				_callout_text("FEVER!! ×2", Color(1.0, 0.35, 0.75), 1.2, 96)
				_cam_punch = 0.7
			"fever_end":
				AudioBusManager.set_fever(false)
			"game_over":
				pass


func _callout_text(text: String, color: Color, dur: float, size_px: int) -> void:
	if _compact:
		size_px = int(float(size_px) * 0.72)
	_callout.text = text
	_callout.add_theme_color_override("font_color", color)
	_callout.add_theme_font_size_override("font_size", size_px)
	_callout.modulate.a = 1.0
	_callout.scale = Vector2(1.35, 1.35)
	if _callout_tw != null and _callout_tw.is_valid():
		_callout_tw.kill()
	_callout_tw = create_tween()
	_callout_tw.set_parallel(true)
	_callout_tw.tween_property(_callout, "scale", Vector2.ONE, 0.16).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	_callout_tw.tween_property(_callout, "modulate:a", 0.0, 0.28).set_delay(maxf(0.1, dur - 0.28))


func _popup(text: String, color: Color, x_off: float) -> void:
	var lbl := UiKit.label(text, 30, color, 7, UiKit.INK)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.position = Vector2(640 + clampf(x_off, -4.0, 4.0) * 65.0 - 150, 470 + randf_range(-20, 10))
	lbl.custom_minimum_size = Vector2(300, 40)
	_popup_layer.add_child(lbl)
	lbl.pivot_offset = Vector2(150, 20)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y - 70.0, 0.6).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.3).set_delay(0.32)
	tw.chain().tween_callback(func() -> void: lbl.queue_free())


func _update_combo_label(c: int) -> void:
	if c <= 0:
		_combo_panel.visible = false
		return
	_combo_panel.visible = true
	var nm: String = Difficulty.combo_name(c)
	var col: Color = Difficulty.stage_color(Difficulty.stage_for_combo(c))
	_lbl_combo.text = "%s ×%d" % [nm, c]
	var sb := _combo_panel.get_theme_stylebox("panel") as StyleBoxFlat
	if sb != null:
		var c2: Color = col.darkened(0.25)
		c2.a = 0.95
		sb.bg_color = c2
	_combo_panel.pivot_offset = _combo_panel.size * 0.5


func _update_hud(_delta: float) -> void:
	if _lbl_score == null:
		return
	_lbl_score.text = str(sim.score_value())
	var dist_m: int = int(sim.distance)
	_lbl_dist.text = ("%.2f km · %d m" % [sim.km_value(), dist_m]) if dist_m >= 1000 else ("%d m" % dist_m)
	_lbl_gold.text = str(sim.gold)
	# 연료
	var fuel_pct: int = int(ceil(sim.fuel))
	_lbl_fuel_pct.text = "연료 %d%%" % fuel_pct
	var lit: int = int(ceil(clampf(sim.fuel, 0.0, 100.0) / 100.0 * 12.0))
	for i in _fuel_segs.size():
		var seg: ColorRect = _fuel_segs[i]
		if i < lit:
			seg.color = Color(0.30, 0.90, 0.45) if sim.fuel > 25.0 else Color(1.0, 0.36, 0.30)
		else:
			seg.color = Color(0.18, 0.24, 0.36)
	# 속도
	_lbl_speed.text = "%d km/h" % int(round(Difficulty.speed_kmh(sim.speed)))
	(_lbl_speed_bar as SpeedBar).value = clampf((sim.speed - 20.0) / 55.0, 0.0, 1.0)
	(_lbl_speed_bar as SpeedBar).boost = sim.boost > 0.0 or sim.fever
	(_lbl_speed_bar as SpeedBar).queue_redraw()
	(_fuel_bar as Control).queue_redraw()
	(_fever_bar as FeverBar).value = 1.0 if sim.fever else clampf(sim.fever_gauge / 100.0, 0.0, 1.0)
	(_fever_bar as FeverBar).fever = sim.fever
	(_fever_bar as FeverBar).armed = sim.combo >= int(Difficulty.TUNING["fever_arm"])
	(_fever_bar as FeverBar).queue_redraw()
	# 터보 pips
	for i in _turbo_pips.size():
		_turbo_pips[i].color = Color(1.0, 0.72, 0.15) if i < sim.turbo else Color(0.22, 0.27, 0.40)
	(_speed_lines as SpeedLines).intensity = clampf((sim.speed - 38.0) / 30.0, 0.0, 1.0) * 0.75 + (0.55 if sim.boost > 0.0 or sim.fever else 0.0)
	(_speed_lines as SpeedLines).queue_redraw()
	if _hint_label != null:
		_hint_label.modulate.a = clampf(1.0 - sim.elapsed / 4.0, 0.0, 1.0)


# ================================================================ 일시정지 · 결과

func _on_pause_pressed() -> void:
	if state == "play" or state == "countdown":
		state = "paused"
		AudioBusManager.duck_bgm(1.0)
		AudioBusManager.set_paused(true)
		_show_pause()
	elif state == "paused":
		_resume()


func _resume() -> void:
	state = "play" if sim.status == "play" and _countdown_step == 0 else ("countdown" if _countdown_step != 0 else "play")
	AudioBusManager.duck_bgm(0.0)
	AudioBusManager.set_paused(false)
	if _pause_panel != null and is_instance_valid(_pause_panel):
		_pause_panel.queue_free()
		_pause_panel = null


func _show_pause() -> void:
	if _pause_panel != null and is_instance_valid(_pause_panel):
		_pause_panel.queue_free()
	var shade := Control.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.anchor_right = 1.0
	shade.anchor_bottom = 1.0
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay_root.add_child(shade)
	_pause_panel = shade
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.04, 0.10, 0.62)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.anchor_right = 1.0
	dim.anchor_bottom = 1.0
	shade.add_child(dim)
	var mc := MarginContainer.new()
	mc.set_anchors_preset(Control.PRESET_FULL_RECT)
	mc.anchor_right = 1.0
	mc.anchor_bottom = 1.0
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		mc.add_theme_constant_override(side, 26)
	shade.add_child(mc)
	var center := CenterContainer.new()
	mc.add_child(center)
	var panel := UiKit.panel(Color(0.075, 0.10, 0.23, 0.95), UiKit.INK, 5, 34, 12)
	center.add_child(panel)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 34)
	margin.add_theme_constant_override("margin_right", 34)
	margin.add_theme_constant_override("margin_top", 26)
	margin.add_theme_constant_override("margin_bottom", 26)
	panel.add_child(margin)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	margin.add_child(vb)
	var title := UiKit.label("일시정지", 56, UiKit.YELLOW, 10, UiKit.INK, "title")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)
	var b_resume := UiKit.button("계속 달리기", UiKit.YELLOW, UiKit.INK, 36, Vector2(420, 84))
	b_resume.pressed.connect(func() -> void:
		AudioBusManager.play_sfx("click")
		_resume()
	)
	vb.add_child(b_resume)
	var b_restart := UiKit.button("다시 시작", UiKit.MINT, UiKit.INK, 32, Vector2(420, 76))
	b_restart.pressed.connect(func() -> void:
		AudioBusManager.play_sfx("click")
		AudioBusManager.set_paused(false)
		AudioBusManager.duck_bgm(0.0)
		AudioBusManager.set_fever(false)
		_restart_in_place()
	)
	vb.add_child(b_restart)
	var b_settings := UiKit.button("설정", UiKit.SKY, UiKit.WHITE, 32, Vector2(420, 76))
	b_settings.pressed.connect(func() -> void:
		AudioBusManager.play_sfx("click")
		var ov: Control = Overlays.build_settings(func() -> void: pass)
		_overlay_root.add_child(ov)
	)
	vb.add_child(b_settings)
	var b_title := UiKit.button("타이틀로", UiKit.RED, UiKit.WHITE, 32, Vector2(420, 76))
	b_title.pressed.connect(func() -> void:
		AudioBusManager.play_sfx("click")
		AudioBusManager.set_paused(false)
		AudioBusManager.duck_bgm(0.0)
		AudioBusManager.stop_bgm()
		AudioBusManager.set_fever(false)
		exit_to_title.emit()
	)
	vb.add_child(b_title)


func _restart_in_place() -> void:
	# 같은 씬 인스턴스에서 바로 다시 시작
	AudioBusManager.set_paused(false)
	AudioBusManager.duck_bgm(0.0)
	for c in _overlay_root.get_children():
		c.queue_free()
	for key in _views.keys():
		var n: Node3D = _views[key] as Node3D
		if is_instance_valid(n):
			n.queue_free()
	_views.clear()
	sim.setup(SettingsStore.difficulty_id())
	world.reset_world(0.0)
	state = "countdown"
	countdown = COUNTDOWN_SEC
	_countdown_step = -1
	_over_timer = -1.0
	_result_shown = false
	_submitted = false
	_rank = 0
	_overlay_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_count_label.modulate.a = 1.0
	_count_label.text = ""
	_count_label.scale = Vector2.ONE
	_combo_panel.visible = false
	_callout.modulate.a = 0.0
	_pause_panel = null
	AudioBusManager.set_fever(false)
	AudioBusManager.play_bgm_race(true)


func _show_result() -> void:
	var new_best: bool = bool(_best_info.get("new_best", false))
	var shade := Control.new()
	shade.name = "ResultShade"
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.anchor_right = 1.0
	shade.anchor_bottom = 1.0
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay_root.add_child(shade)
	_overlay_root.mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.04, 0.10, 0.66)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.anchor_right = 1.0
	dim.anchor_bottom = 1.0
	shade.add_child(dim)
	var mc := MarginContainer.new()
	mc.set_anchors_preset(Control.PRESET_FULL_RECT)
	mc.anchor_right = 1.0
	mc.anchor_bottom = 1.0
	mc.add_theme_constant_override("margin_left", 22)
	mc.add_theme_constant_override("margin_right", 22)
	mc.add_theme_constant_override("margin_top", 18)
	mc.add_theme_constant_override("margin_bottom", 18)
	shade.add_child(mc)
	var center := CenterContainer.new()
	mc.add_child(center)
	var panel := UiKit.panel(Color(0.075, 0.10, 0.23, 0.96), UiKit.INK, 5, 36, 14)
	panel.name = "ResultPanel"
	center.add_child(panel)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 34)
	margin.add_theme_constant_override("margin_right", 34)
	margin.add_theme_constant_override("margin_top", 22)
	margin.add_theme_constant_override("margin_bottom", 24)
	panel.add_child(margin)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	margin.add_child(vb)

	var title := UiKit.label("게임 오버!", 52, UiKit.YELLOW, 10, UiKit.INK, "title")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)
	var reason := UiKit.label("연료를 다 썼어요!" if sim.death_reason == "fuel" else "쿵! 연료가 바닥났어요", 26, UiKit.CREAM)
	reason.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(reason)

	var score := UiKit.label("%d점" % sim.score_value(), 84, UiKit.WHITE, 14, UiKit.INK, "title")
	score.name = "ResultScore"
	score.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(score)
	if new_best:
		var nb := UiKit.label("🎉 최고 기록 갱신!", 30, UiKit.MINT, 6, UiKit.INK, "title")
		nb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(nb)
	else:
		var pb := UiKit.label("최고 기록 %d점" % int(_best_info.get("prev_best", 0)), 24, UiKit.CREAM)
		pb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(pb)

	var stats_panel := UiKit.panel(Color(0.12, 0.16, 0.34, 0.85), Color(0.3, 0.38, 0.62), 3, 20, 0)
	vb.add_child(stats_panel)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 26)
	grid.add_theme_constant_override("v_separation", 2)
	stats_panel.add_child(grid)
	var stats := [
		["거리", "%.2f km" % sim.km_value()], ["최고 콤보", "×%d" % sim.combo_best],
		["코인", "%d개" % sim.gold], ["최고 속도", "%d km/h" % int(round(Difficulty.speed_kmh(sim.max_speed)))],
	]
	for st in stats:
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", 0)
		var k_lbl := UiKit.label(String(st[0]), 22, UiKit.CREAM)
		k_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(k_lbl)
		var v_lbl := UiKit.label(String(st[1]), 32, UiKit.YELLOW, 6, UiKit.INK, "title")
		v_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(v_lbl)
		grid.add_child(cell)

	var rank_lbl := UiKit.label(("🏆 명예의 전당 %d위!" % _rank) if _rank > 0 else "기록 저장 중...", 28, Color(0.60, 0.95, 0.82))
	rank_lbl.name = "ResultRank"
	rank_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(rank_lbl)
	_rank_label = rank_lbl

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 4)
	vb.add_child(spacer)

	var b_retry := UiKit.button("다시 달리기", UiKit.YELLOW, UiKit.INK, 40, Vector2(460, 92))
	b_retry.name = "RetryButton"
	b_retry.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b_retry.pressed.connect(func() -> void:
		AudioBusManager.play_sfx("click")
		_restart_in_place()
	)
	vb.add_child(b_retry)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	vb.add_child(row)
	var b_title := UiKit.button("타이틀", UiKit.SKY, UiKit.WHITE, 32, Vector2(220, 74))
	b_title.pressed.connect(func() -> void:
		AudioBusManager.play_sfx("click")
		AudioBusManager.stop_bgm()
		AudioBusManager.set_fever(false)
		exit_to_title.emit()
	)
	row.add_child(b_title)
	var b_board := UiKit.button("리더보드", UiKit.MINT, UiKit.INK, 32, Vector2(220, 74))
	b_board.pressed.connect(func() -> void:
		AudioBusManager.play_sfx("click")
		var ov: Control = Overlays.build_leaderboard(leaderboard, func() -> void: pass)
		_overlay_root.add_child(ov)
	)
	row.add_child(b_board)


# ================================================================ 보조 위젯

class SpeedLines extends Control:
	var intensity: float = 0.0

	func _draw() -> void:
		if intensity <= 0.02:
			return
		var sz: Vector2 = size
		var c: Vector2 = sz * 0.5
		var seed_v: int = int(Time.get_ticks_msec() / 40.0)
		for i in 22:
			var rnd: float = fposmod(sin(float(i) * 91.7 + float(seed_v % 1000) * 13.3) * 43758.5453, 1.0)
			var ang: float = float(i) / 22.0 * TAU + rnd * 0.3
			var r0: float = minf(sz.x, sz.y) * (0.42 + 0.12 * rnd)
			var r1: float = r0 + minf(sz.x, sz.y) * (0.10 + 0.25 * rnd)
			var d := Vector2(cos(ang), sin(ang))
			var col := Color(1, 1, 1, 0.24 * intensity * (0.5 + 0.5 * rnd))
			draw_line(c + d * r0, c + d * r1, col, 3.0 + 3.0 * rnd, true)


class SpeedBar extends Control:
	var value: float = 0.0
	var boost: bool = false

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		draw_rect(Rect2(0, 0, w, h), Color(0.16, 0.2, 0.34), true)
		var col: Color = Color(1.0, 0.55, 0.15) if boost else Color(0.35, 0.85, 1.0)
		draw_rect(Rect2(0, 0, w * clampf(value, 0.0, 1.0), h), col, true)
		draw_rect(Rect2(0, 0, w, h), Color(0.05, 0.07, 0.16), false, 2.5)


class FeverBar extends Control:
	var value: float = 0.0
	var fever: bool = false
	var armed: bool = false

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		draw_rect(Rect2(0, 0, w, h), Color(0.12, 0.15, 0.30), true)
		var col: Color = Color(1.0, 0.32, 0.72) if fever else (Color(1.0, 0.78, 0.22) if armed else Color(0.55, 0.72, 1.0))
		draw_rect(Rect2(0, 0, w * clampf(value, 0.0, 1.0), h), col, true)
		draw_rect(Rect2(0, 0, w, h), Color(0.05, 0.07, 0.16), false, 2.5)
		var f: Font = UiKit.font("bold")
		var txt: String = "FEVER!!" if fever else ("FEVER 준비 · 콤보 7 달성!" if armed else "FEVER")
		draw_string(f, Vector2(6, h - 4), txt, HORIZONTAL_ALIGNMENT_CENTER, w - 12, 15, Color(1, 1, 1, 0.95))
