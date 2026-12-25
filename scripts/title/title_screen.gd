class_name TitleScreen
extends Node3D
## 타이틀 — 밝은 해안도로를 달리는 화이트 GV80 실시간 3D 쇼케이스 + 로고/난이도/달려라!
## 가로: 왼쪽 UI 컬럼 · 오른쪽에 차량 쇼케이스 / 세로: 위 로고 · 가운데 차량 · 아래 조작 UI

signal start_race

var world: WorldBuilder
var hero: Node3D
var camera: Camera3D
var leaderboard: LeaderboardClient
var ui_layer: CanvasLayer
var _traffic: Array[MeshInstance3D] = []
var _t: float = 0.0
var _s: float = 30.0
var _wheel_spin: float = 0.0
var _lbl_best: Label
var _lbl_diff_name: Label
var _lbl_diff_short: Label
var _diff_icon: Label
var _btn_sound: TextureButton
var _overlay_host: CanvasLayer
var _transitioning: bool = false
var _portrait: bool = false


func _ready() -> void:
	_portrait = get_viewport().get_visible_rect().size.x < 900.0
	SettingsStore.changed.connect(_refresh_difficulty)
	world = WorldBuilder.new()
	add_child(world)
	hero = Gv80Builder.build_full()
	add_child(hero)
	camera = Camera3D.new()
	camera.fov = 42.0
	camera.near = 0.25
	camera.far = 700.0
	add_child(camera)
	camera.current = true
	leaderboard = LeaderboardClient.new()
	add_child(leaderboard)
	_build_traffic()
	_build_ui()
	world.apply_mood(0.0, 0, 0.0)
	AudioBusManager.stop_bgm()
	_refresh_difficulty()
	_refresh_best()


func _build_traffic() -> void:
	var lanes := [-2, -1, 1, 2]
	var kinds := ["car", "van", "car", "truck", "police", "bus"]
	for i in 6:
		var mi := MeshInstance3D.new()
		var kind: String = kinds[i % kinds.size()]
		mi.mesh = TrafficFactory.build(kind, (i * 3 + 1) % 8)
		mi.position = Vector3(float(lanes[i % 4]) * Road.LANE_W, 0, 40.0 + float(i) * 14.0)
		add_child(mi)
		_traffic.append(mi)


func _make_logo(text: String, size_px: int) -> Label:
	var l := UiKit.label(text, size_px, Color(1.0, 0.86, 0.20), 0, UiKit.INK, "title")
	l.add_theme_color_override("font_outline_color", UiKit.INK)
	l.add_theme_constant_override("outline_size", int(size_px * 0.16))
	l.add_theme_color_override("font_shadow_color", Color(0.85, 0.30, 0.05, 0.85))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", int(size_px * 0.07))
	l.add_theme_constant_override("shadow_outline_size", int(size_px * 0.16))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _build_ui() -> void:
	ui_layer = CanvasLayer.new()
	ui_layer.layer = 5
	add_child(ui_layer)
	var hud := Control.new()
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.anchor_right = 1.0
	hud.anchor_bottom = 1.0
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(hud)
	var safe := UiKit.safe_root()
	hud.add_child(safe)
	UiKit.apply_safe_margin(safe, 24, 16)

	if _portrait:
		_build_portrait(safe)
	else:
		_build_landscape(safe)

	var ov_layer := CanvasLayer.new()
	ov_layer.layer = 8
	ov_layer.name = "OverlayLayer"
	add_child(ov_layer)
	_overlay_host = ov_layer


func _top_icons(parent: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 6)
	parent.add_child(row)
	_btn_sound = UiKit.icon_button("btn-sound", 62)
	_btn_sound.pressed.connect(func() -> void:
		var cur: float = float(SettingsStore.get_value("master", 0.9))
		SettingsStore.set_value("master", 0.0 if cur > 0.05 else 0.9)
		AudioBusManager.apply_volumes()
		_refresh_sound()
	)
	row.add_child(_btn_sound)
	var btn_settings := UiKit.icon_button("btn-settings", 62)
	btn_settings.pressed.connect(func() -> void:
		AudioBusManager.play_sfx("click")
		_open_overlay(Overlays.build_settings(func() -> void: pass))
	)
	row.add_child(btn_settings)
	_refresh_sound()
	return row


func _build_landscape(safe: Control) -> void:
	var root_hb := HBoxContainer.new()
	root_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	safe.add_child(root_hb)
	# 왼쪽 컬럼
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(650, 0)
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	left.add_theme_constant_override("separation", 8)
	root_hb.add_child(left)
	_populate_left(left, false)
	# 오른쪽: 위 아이콘만
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_hb.add_child(right)
	_top_icons(right)
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(sp)
	var tip := UiKit.label("실시간 3D 쇼케이스 · 밝은 카툰 셀셰이딩", 20, UiKit.CREAM, 4, UiKit.INK)
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right.add_child(tip)


func _build_portrait(safe: Control) -> void:
	var root_vb := VBoxContainer.new()
	root_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_theme_constant_override("separation", 0)
	safe.add_child(root_vb)
	_top_icons(root_vb)
	var top := VBoxContainer.new()
	top.add_theme_constant_override("separation", 4)
	root_vb.add_child(top)
	var logo := _make_logo("박서준 차차차", 96)
	top.add_child(logo)
	var sub := UiKit.label("아빠 차 화이트 GV80과 떠나는 해안 질주", 28, UiKit.WHITE, 8, UiKit.INK)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top.add_child(sub)
	var mid := Control.new()
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_vb.add_child(mid)
	var bottom := VBoxContainer.new()
	bottom.alignment = BoxContainer.ALIGNMENT_END
	bottom.add_theme_constant_override("separation", 8)
	root_vb.add_child(bottom)
	_populate_left(bottom, true)


func _populate_left(col: VBoxContainer, compact: bool) -> void:
	var logo_size: int = 84 if compact else 112
	if not compact:
		var logo := _make_logo("박서준 차차차", logo_size)
		logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		col.add_child(logo)
		var sub := UiKit.label("아빠 차 화이트 GV80과 떠나는 해안 질주", 30, UiKit.WHITE, 8, UiKit.INK)
		col.add_child(sub)
		var gap0 := Control.new()
		gap0.custom_minimum_size = Vector2(0, 6)
		col.add_child(gap0)

	# 난이도 선택 카드
	var diff_panel := UiKit.panel(Color(0.06, 0.09, 0.22, 0.80), UiKit.INK, 4, 26, 6)
	diff_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER if compact else Control.SIZE_SHRINK_BEGIN
	col.add_child(diff_panel)
	var diff_hb := HBoxContainer.new()
	diff_hb.add_theme_constant_override("separation", 10)
	diff_panel.add_child(diff_hb)
	var btn_prev := UiKit.icon_button("btn-left", 66)
	btn_prev.pressed.connect(func() -> void:
		SettingsStore.cycle_difficulty(-1)
		AudioBusManager.play_sfx("click")
	)
	diff_hb.add_child(btn_prev)
	var diff_vb := VBoxContainer.new()
	diff_vb.custom_minimum_size = Vector2(360 if not compact else 330, 0)
	diff_vb.add_theme_constant_override("separation", 0)
	diff_hb.add_child(diff_vb)
	_diff_icon = UiKit.label("🏁", 32, UiKit.YELLOW, 0, UiKit.INK)
	_diff_icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	diff_vb.add_child(_diff_icon)
	_lbl_diff_name = UiKit.label("보통", 44, UiKit.YELLOW, 8, UiKit.INK, "title")
	_lbl_diff_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	diff_vb.add_child(_lbl_diff_name)
	_lbl_diff_short = UiKit.label("기본 난이도 · 콤보 2.5초", 22, UiKit.CREAM)
	_lbl_diff_short.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	diff_vb.add_child(_lbl_diff_short)
	var btn_next := UiKit.icon_button("btn-right", 66)
	btn_next.pressed.connect(func() -> void:
		SettingsStore.cycle_difficulty(1)
		AudioBusManager.play_sfx("click")
	)
	diff_hb.add_child(btn_next)

	var gap2 := Control.new()
	gap2.custom_minimum_size = Vector2(0, 8)
	col.add_child(gap2)

	# 달려라!
	var go_btn := UiKit.button("달려라!", UiKit.YELLOW, UiKit.INK, 62 if compact else 70, Vector2(480 if compact else 560, 112 if compact else 128))
	go_btn.name = "GoButton"
	go_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER if compact else Control.SIZE_SHRINK_BEGIN
	go_btn.pressed.connect(func() -> void:
		if _transitioning:
			return
		_transitioning = true
		AudioBusManager.play_sfx("start")
		start_race.emit()
	)
	col.add_child(go_btn)

	var gap3 := Control.new()
	gap3.custom_minimum_size = Vector2(0, 4)
	col.add_child(gap3)

	_lbl_best = UiKit.label("아직 기록이 없어요 — 첫 주자가 되어 보세요!", 25, UiKit.WHITE, 6, UiKit.INK)
	_lbl_best.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if compact else HORIZONTAL_ALIGNMENT_LEFT
	col.add_child(_lbl_best)

	var bottom_row := HBoxContainer.new()
	bottom_row.alignment = BoxContainer.ALIGNMENT_CENTER if compact else BoxContainer.ALIGNMENT_BEGIN
	bottom_row.add_theme_constant_override("separation", 12)
	col.add_child(bottom_row)
	var b_board := UiKit.button("🏆 리더보드", UiKit.MINT, UiKit.INK, 28, Vector2(240, 64))
	b_board.pressed.connect(func() -> void:
		AudioBusManager.play_sfx("click")
		_open_overlay(Overlays.build_leaderboard(leaderboard, func() -> void: pass))
	)
	bottom_row.add_child(b_board)
	var b_set := UiKit.button("⚙ 설정", UiKit.SKY, UiKit.WHITE, 28, Vector2(240, 64))
	b_set.pressed.connect(func() -> void:
		AudioBusManager.play_sfx("click")
		_open_overlay(Overlays.build_settings(func() -> void: pass))
	)
	bottom_row.add_child(b_set)


func _open_overlay(ov: Control) -> void:
	if _overlay_host == null:
		return
	for c in _overlay_host.get_children():
		c.queue_free()
	_overlay_host.add_child(ov)


func _refresh_sound() -> void:
	var muted: bool = float(SettingsStore.get_value("master", 0.9)) <= 0.05
	if _btn_sound != null:
		_btn_sound.texture_normal = UiKit.tex("btn-mute" if muted else "btn-sound")


func _refresh_difficulty() -> void:
	var p: Dictionary = Difficulty.preset(SettingsStore.difficulty_id())
	if _lbl_diff_name != null:
		_lbl_diff_name.text = String(p["label"])
		_lbl_diff_name.add_theme_color_override("font_color", Color(String(p["color"])))
		_lbl_diff_short.text = String(p["short"])
		_diff_icon.text = String(p["emoji"])


func _refresh_best() -> void:
	var rec: Dictionary = SettingsStore.records()
	if _lbl_best == null:
		return
	if int(rec.get("best", 0)) > 0:
		_lbl_best.text = "🏆 최고 기록 %d점 · 콤보 ×%d · %.2f km" % [int(rec["best"]), int(rec.get("best_combo", 0)), float(rec.get("best_distance", 0)) / 320.0]
	else:
		_lbl_best.text = "아직 기록이 없어요 — 첫 주자가 되어 보세요!"


func _process(delta: float) -> void:
	_t += delta
	delta = minf(delta, 0.05)
	_s += 21.0 * delta
	var ps: float = _s
	world.update_world(ps, delta)
	# 쇼케이스 차량 주행 (부드러운 차선 웨이브)
	var px: float = sin(_t * 0.42) * 2.3 + sin(_t * 0.17) * 1.1
	var vx: float = cos(_t * 0.42) * 2.3 * 0.42
	_wheel_spin += 21.0 * delta / Gv80Builder.WHEEL_R
	hero.position = Road.point(ps, px, 0.04)
	hero.rotation = Vector3(0.0, Road.yaw(ps) + clampf(vx * 0.05, -0.12, 0.12), 0.0)
	for wname in ["WheelFL", "WheelFR", "WheelRL", "WheelRR"]:
		var w: Node3D = hero.get_node_or_null(wname) as Node3D
		if w != null:
			w.rotation.x = _wheel_spin if wname.ends_with("L") else -_wheel_spin
	# 트래픽
	for i in _traffic.size():
		var car: MeshInstance3D = _traffic[i]
		var off: float = 46.0 + float(i) * 15.0 + fposmod(_t * 3.0 + float(i) * 9.0, 40.0)
		var s_car: float = ps + off
		car.position = Road.point(s_car, float([-2, -1, 1, 2][i % 4]) * Road.LANE_W, 0.0)
		car.rotation = Vector3(0.0, Road.yaw(s_car), 0.0)
	# 카메라: 천천히 차 주위를 도는 와이드 쇼케이스
	var az: float = 2.5 + sin(_t * 0.21) * 1.55
	var r: float = (9.3 if not _portrait else 8.2) + sin(_t * 0.13) * 0.7
	var cam_s: float = ps + cos(az) * r
	var cam_x: float = px + sin(az) * r * 0.92
	var cam_h: float = 2.15 + sin(_t * 0.17) * 0.55
	if _portrait:
		cam_h += 0.6
	var cam_pos: Vector3 = Road.point(cam_s, cam_x, cam_h)
	var look_pos: Vector3 = Road.point(ps + 0.6, px * 0.8, 0.95)
	if not _portrait:
		# 가로: 차량이 화면 오른쪽 2/3 지점에 오도록 시선점을 카메라 왼쪽으로 이동
		var fwd: Vector3 = look_pos - cam_pos
		fwd.y = 0.0
		if fwd.length() > 0.01:
			var right_vec: Vector3 = fwd.normalized().cross(Vector3.UP)
			look_pos += right_vec * (-1.75)
	else:
		# 세로: 차량이 화면 위쪽(가운데보다 위)에 오도록 시선점을 아래로
		look_pos.y -= 2.2
	camera.look_at_from_position(cam_pos, look_pos, Vector3.UP)
	camera.fov = 46.0 if _portrait else 64.0
	camera.keep_aspect = Camera3D.KEEP_WIDTH


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var ke := event as InputEventKey
		if ke.pressed and not ke.echo:
			if ke.keycode == KEY_ENTER or ke.keycode == KEY_SPACE:
				if not _transitioning:
					_transitioning = true
					start_race.emit()
			elif ke.keycode == KEY_LEFT:
				SettingsStore.cycle_difficulty(-1)
			elif ke.keycode == KEY_RIGHT:
				SettingsStore.cycle_difficulty(1)
