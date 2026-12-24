extends CanvasLayer
## 주행 HUD (v0.2.0 커스텀 UI).
## 좌: 터보(위)·◀(아래) / 우: 점프(위)·▶(아래) — 잉크 카툰 커스텀 아이콘 버튼(assets/ui/*.png).
## 하단 중앙: 기울어진 km/h 속도계 + 세그먼트 연료 게이지. 상단: 코인 아이콘 점수·거리, 콤보, 일시정지·소리.
## 앵커 기반 배치라 4:3(폴드2 펼침) ~ 20:9(폰) 모두 대응한다.

signal steer_left
signal steer_right
signal jump_pressed
signal turbo_pressed
signal cannon_pressed
signal pause_pressed
signal resume_pressed
signal restart_pressed
signal title_pressed
signal sound_pressed

var _score_label: Label
var _distance_label: Label
var _speed_label: Label
var _speed_gauge: Dictionary
var _combo_box: VBoxContainer
var _combo_label: Label
var _combo_best_label: Label
var _combo_bar: Dictionary
var _fuel_label: Label
var _fuel_segments: Dictionary
var _turbo_btn: TextureButton
var _cannon_btn: TextureButton
var _pause_btn: TextureButton
var _sound_btn: TextureButton
var _callout_label: Label
var _countdown_label: Label
var _overlay: Control
var _overlay_title: Label
var _overlay_stats: Label
var _overlay_buttons: HBoxContainer
var _last_muted: bool = false


func _ready() -> void:
	layer = 10
	_build()


func _build() -> void:
	var root := Control.new()
	root.name = "HudRoot"
	UiTheme.full_rect(root)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# ---- 좌상단: 코인 점수·거리 ----
	var top_left := HBoxContainer.new()
	top_left.anchor_left = 0.0
	top_left.anchor_top = 0.0
	top_left.offset_left = 22
	top_left.offset_top = 14
	top_left.add_theme_constant_override("separation", 10)
	top_left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(top_left)
	var coin := TextureRect.new()
	coin.texture = UiTheme.texture("icon-coin.png")
	coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	coin.custom_minimum_size = Vector2(58, 58)
	coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_left.add_child(coin)
	var left_col := VBoxContainer.new()
	left_col.add_theme_constant_override("separation", -4)
	left_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_left.add_child(left_col)
	_score_label = UiTheme.make_label("0점", 58, UiTheme.TEXT_LIGHT, 12)
	left_col.add_child(_score_label)
	_distance_label = UiTheme.make_label("0 m", 28, Color(0.86, 0.95, 1.0), 7, "bold")
	left_col.add_child(_distance_label)

	# ---- 상단 중앙: 콤보 ----
	_combo_box = VBoxContainer.new()
	_combo_box.anchor_left = 0.5
	_combo_box.anchor_right = 0.5
	_combo_box.offset_left = -240
	_combo_box.offset_right = 240
	_combo_box.offset_top = 8
	_combo_box.offset_bottom = 150
	_combo_box.add_theme_constant_override("separation", 2)
	_combo_box.visible = false
	_combo_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_combo_box)
	_combo_label = UiTheme.make_label("콤보 ×0", 54, UiTheme.TEXT_LIGHT, 13)
	_combo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_combo_box.add_child(_combo_label)
	var combo_center := CenterContainer.new()
	combo_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_combo_box.add_child(combo_center)
	_combo_bar = UiTheme.make_bar(Vector2(320, 14), UiTheme.GOOD)
	combo_center.add_child(_combo_bar["root"])
	_combo_best_label = UiTheme.make_label("최고 콤보 ×0", 22, UiTheme.TEXT_LIGHT, 6, "bold")
	_combo_best_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_combo_box.add_child(_combo_best_label)

	# ---- 우상단: 소리·일시정지 ----
	var top_right := HBoxContainer.new()
	top_right.anchor_left = 1.0
	top_right.anchor_right = 1.0
	top_right.offset_left = -200
	top_right.offset_right = -18
	top_right.offset_top = 12
	top_right.offset_bottom = 110
	top_right.alignment = BoxContainer.ALIGNMENT_END
	top_right.add_theme_constant_override("separation", 4)
	root.add_child(top_right)
	_sound_btn = UiTheme.make_icon_button("btn-sound.png", 72.0)
	_sound_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_sound_btn.pressed.connect(func() -> void: sound_pressed.emit())
	top_right.add_child(_sound_btn)
	_pause_btn = UiTheme.make_icon_button("btn-pause.png", 84.0)
	_pause_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_pause_btn.pressed.connect(func() -> void: pause_pressed.emit())
	top_right.add_child(_pause_btn)

	# ---- 중앙: 콜아웃 / 카운트다운 ----
	_callout_label = UiTheme.make_label("", 92, UiTheme.ACCENT, 18)
	_callout_label.anchor_left = 0.5
	_callout_label.anchor_right = 0.5
	_callout_label.anchor_top = 0.5
	_callout_label.anchor_bottom = 0.5
	_callout_label.offset_left = -460
	_callout_label.offset_right = 460
	_callout_label.offset_top = -160
	_callout_label.offset_bottom = 30
	_callout_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_callout_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_callout_label.modulate.a = 0.0
	root.add_child(_callout_label)

	_countdown_label = UiTheme.make_label("", 190, Color(1.0, 0.92, 0.35), 24)
	_countdown_label.anchor_left = 0.5
	_countdown_label.anchor_right = 0.5
	_countdown_label.anchor_top = 0.5
	_countdown_label.anchor_bottom = 0.5
	_countdown_label.offset_left = -360
	_countdown_label.offset_right = 360
	_countdown_label.offset_top = -170
	_countdown_label.offset_bottom = 90
	_countdown_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_countdown_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	root.add_child(_countdown_label)

	# ---- 좌하단: [대포]·터보(위)·◀(아래) ----
	var left_column := VBoxContainer.new()
	left_column.anchor_left = 0.0
	left_column.anchor_right = 0.0
	left_column.anchor_top = 1.0
	left_column.anchor_bottom = 1.0
	left_column.offset_left = 20
	left_column.offset_right = 186
	left_column.offset_top = -420
	left_column.offset_bottom = -18
	left_column.alignment = BoxContainer.ALIGNMENT_END
	left_column.add_theme_constant_override("separation", 4)
	left_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(left_column)
	_cannon_btn = UiTheme.make_icon_button("btn-cannon.png", 150.0)
	_cannon_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_cannon_btn.visible = false
	_cannon_btn.pressed.connect(func() -> void: cannon_pressed.emit())
	left_column.add_child(_cannon_btn)
	_turbo_btn = UiTheme.make_icon_button("btn-turbo.png", 158.0)
	_turbo_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_turbo_btn.pressed.connect(func() -> void: turbo_pressed.emit())
	left_column.add_child(_turbo_btn)
	var steer_left_btn := UiTheme.make_icon_button("btn-left.png", 158.0)
	steer_left_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	steer_left_btn.pressed.connect(func() -> void: steer_left.emit())
	left_column.add_child(steer_left_btn)

	# ---- 우하단: 점프(위)·▶(아래) ----
	var right_column := VBoxContainer.new()
	right_column.anchor_left = 1.0
	right_column.anchor_right = 1.0
	right_column.anchor_top = 1.0
	right_column.anchor_bottom = 1.0
	right_column.offset_left = -186
	right_column.offset_right = -20
	right_column.offset_top = -420
	right_column.offset_bottom = -18
	right_column.alignment = BoxContainer.ALIGNMENT_END
	right_column.add_theme_constant_override("separation", 4)
	right_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(right_column)
	var jump_btn := UiTheme.make_icon_button("btn-jump.png", 158.0)
	jump_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	jump_btn.pressed.connect(func() -> void: jump_pressed.emit())
	right_column.add_child(jump_btn)
	var steer_right_btn := UiTheme.make_icon_button("btn-right.png", 158.0)
	steer_right_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	steer_right_btn.pressed.connect(func() -> void: steer_right.emit())
	right_column.add_child(steer_right_btn)

	# ---- 하단 중앙: 기울어진 km/h 속도계 + 세그먼트 연료 게이지 ----
	var bottom_center := VBoxContainer.new()
	bottom_center.anchor_left = 0.5
	bottom_center.anchor_right = 0.5
	bottom_center.anchor_top = 1.0
	bottom_center.anchor_bottom = 1.0
	bottom_center.offset_left = -280
	bottom_center.offset_right = 280
	bottom_center.offset_top = -196
	bottom_center.offset_bottom = -14
	bottom_center.alignment = BoxContainer.ALIGNMENT_END
	bottom_center.add_theme_constant_override("separation", 4)
	bottom_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bottom_center)

	# 기울어진 속도계(-6°)
	var speed_tilt := Control.new()
	speed_tilt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	speed_tilt.custom_minimum_size = Vector2(300, 96)
	speed_tilt.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	speed_tilt.rotation_degrees = -6.0
	bottom_center.add_child(speed_tilt)
	var speed_row := HBoxContainer.new()
	speed_row.alignment = BoxContainer.ALIGNMENT_CENTER
	speed_row.add_theme_constant_override("separation", 8)
	speed_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	speed_row.position = Vector2(0, 0)
	speed_row.size = Vector2(300, 96)
	speed_tilt.add_child(speed_row)
	_speed_label = UiTheme.make_label("0", 80, Color(1.0, 0.95, 0.6), 14)
	_speed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_speed_label.custom_minimum_size = Vector2(150, 0)
	speed_row.add_child(_speed_label)
	var unit_col := VBoxContainer.new()
	unit_col.alignment = BoxContainer.ALIGNMENT_CENTER
	unit_col.add_theme_constant_override("separation", -6)
	unit_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	speed_row.add_child(unit_col)
	var unit := UiTheme.make_label("km/h", 28, UiTheme.ACCENT_ALT, 7, "bold")
	unit_col.add_child(unit)
	_speed_gauge = UiTheme.make_segment_bar(10, Vector2(14, 12), 3)
	unit_col.add_child(_speed_gauge["root"])

	# 연료 세그먼트
	var fuel_row := HBoxContainer.new()
	fuel_row.alignment = BoxContainer.ALIGNMENT_CENTER
	fuel_row.add_theme_constant_override("separation", 10)
	fuel_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_center.add_child(fuel_row)
	var fuel_icon := TextureRect.new()
	fuel_icon.texture = UiTheme.texture("icon-fuel.png")
	fuel_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fuel_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	fuel_icon.custom_minimum_size = Vector2(46, 46)
	fuel_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fuel_row.add_child(fuel_icon)
	var fuel_col := VBoxContainer.new()
	fuel_col.add_theme_constant_override("separation", 0)
	fuel_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fuel_row.add_child(fuel_col)
	_fuel_label = UiTheme.make_label("연료 100%", 20, UiTheme.TEXT_LIGHT, 5, "bold")
	_fuel_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fuel_col.add_child(_fuel_label)
	_fuel_segments = UiTheme.make_segment_bar(12, Vector2(24, 18), 4)
	fuel_col.add_child(_fuel_segments["root"])

	# ---- 오버레이 (일시정지 / 게임오버) ----
	_overlay = Control.new()
	UiTheme.full_rect(_overlay)
	_overlay.visible = false
	root.add_child(_overlay)
	var dim := ColorRect.new()
	dim.color = Color(0.015, 0.02, 0.05, 0.74)
	UiTheme.full_rect(dim)
	_overlay.add_child(dim)
	var center := CenterContainer.new()
	UiTheme.full_rect(center)
	_overlay.add_child(center)
	var panel := UiTheme.make_sliced_panel(false, 34)
	panel.custom_minimum_size = Vector2(640, 0)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 16)
	panel.add_child(box)
	_overlay_title = UiTheme.make_label("일시정지", 64, Color(1.0, 0.9, 0.4), 10)
	_overlay_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_overlay_title)
	_overlay_stats = UiTheme.make_label("", 30, UiTheme.TEXT_LIGHT, 6, "bold")
	_overlay_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_overlay_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_overlay_stats)
	_overlay_buttons = HBoxContainer.new()
	_overlay_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	_overlay_buttons.add_theme_constant_override("separation", 16)
	box.add_child(_overlay_buttons)


## RaceWorld 가 매 프레임 상태를 밀어 준다.
func update_state(state: Dictionary) -> void:
	_score_label.text = "%s점" % _thousands(int(state.get("score", 0)))
	_distance_label.text = _format_distance(float(state.get("distance", 0.0)))
	_speed_label.text = "%d" % int(round(float(state.get("speed_kmh", 0.0))))
	UiTheme.set_segment_bar(_speed_gauge, float(state.get("speed_ratio", 0.0)), Color(0.35, 0.9, 1.0), Color(0.35, 0.9, 1.0), 0.0)

	var fuel := clampf(float(state.get("fuel", 100.0)), 0.0, 100.0)
	_fuel_label.text = "연료 %d%%" % int(ceil(fuel))
	UiTheme.set_segment_bar(_fuel_segments, fuel / 100.0, UiTheme.ACCENT, UiTheme.DANGER, 0.25)

	var combo := int(state.get("combo", 0))
	_combo_box.visible = combo > 0
	if combo > 0:
		var palette: Dictionary = state.get("palette", {})
		var main_color: Color = palette.get("main", UiTheme.GOOD)
		_combo_label.text = "콤보 ×%d  %s" % [combo, Difficulty.combo_name(combo)]
		_combo_label.add_theme_color_override("font_color", main_color)
		_combo_best_label.text = "최고 콤보 ×%d" % int(state.get("combo_best", combo))
		UiTheme.set_bar_ratio(_combo_bar, float(state.get("combo_ratio", 0.0)))
		var combo_fill: ColorRect = _combo_bar["fill"]
		combo_fill.color = main_color

	_callout_label.text = str(state.get("callout", ""))
	_callout_label.modulate.a = clampf(float(state.get("callout_alpha", 0.0)), 0.0, 1.0)
	if _callout_label.modulate.a > 0.0:
		var pal: Dictionary = state.get("palette", {})
		_callout_label.add_theme_color_override("font_color", pal.get("core", UiTheme.ACCENT))

	_countdown_label.text = str(state.get("countdown_text", ""))

	var run_state := str(state.get("state", "play"))
	_pause_btn.disabled = run_state != "play" and run_state != "countdown"
	_pause_btn.visible = _overlay.visible == false
	_sound_btn.visible = _overlay.visible == false
	_sound_btn.disabled = _pause_btn.disabled

	var muted := bool(state.get("muted", false))
	if muted != _last_muted:
		_last_muted = muted
		_sound_btn.texture_normal = UiTheme.texture("btn-mute.png" if muted else "btn-sound.png")

	var turbo_ready := bool(state.get("turbo_ready", true))
	_turbo_btn.modulate = Color(1, 1, 1, 1) if turbo_ready else Color(0.5, 0.5, 0.56, 0.86)
	_cannon_btn.visible = bool(state.get("cannon_visible", false)) and not _overlay.visible


func hide_overlay() -> void:
	_overlay.visible = false
	_pause_btn.visible = true
	_sound_btn.visible = true


func show_pause() -> void:
	_show_overlay("일시정지", "잠깐 숨 고르는 중\n난이도: %s" % Difficulty.label_of(String(SettingsStore.get_value("difficulty", "normal"))), [
		{"text": "계속", "style": "go", "signal": resume_pressed},
		{"text": "다시", "style": "blue", "signal": restart_pressed},
		{"text": "타이틀", "style": "blue", "signal": title_pressed},
	])


func show_game_over(info: Dictionary) -> void:
	var lines: Array[String] = []
	lines.append("%s점" % _thousands(int(info.get("score", 0))))
	lines.append("%s 주행 · 최고 콤보 ×%d · 아슬아슬 %d회" % [
		_format_distance(float(info.get("distance", 0.0))),
		int(info.get("max_combo", 0)),
		int(info.get("passes", 0)),
	])
	var rank := int(info.get("rank", 0))
	if rank > 0:
		lines.append("리더보드 %d위%s" % [rank, " (공유)" if bool(info.get("remote_ok", false)) else " (이 기기)"])
	else:
		lines.append("리더보드: 오프라인 저장")
	_show_overlay("도착!", "\n".join(lines), [
		{"text": "다시 달리기", "style": "go", "signal": restart_pressed},
		{"text": "타이틀", "style": "blue", "signal": title_pressed},
	])


func _show_overlay(title: String, stats: String, buttons: Array) -> void:
	_overlay_title.text = title
	_overlay_stats.text = stats
	for child in _overlay_buttons.get_children():
		child.queue_free()
	for spec in buttons:
		var btn := UiTheme.make_pill_button(String(spec["text"]), String(spec["style"]), 36, Vector2(190, 76))
		var sig: Signal = spec["signal"]
		btn.pressed.connect(func() -> void: sig.emit())
		_overlay_buttons.add_child(btn)
	_overlay.visible = true
	_pause_btn.visible = false
	_sound_btn.visible = false


func set_countdown_text(text: String) -> void:
	_countdown_label.text = text


func _thousands(value: int) -> String:
	var text := str(maxi(value, 0))
	var out := ""
	while text.length() > 3:
		out = "," + text.substr(text.length() - 3) + out
		text = text.substr(0, text.length() - 3)
	return text + out


func _format_distance(metres: float) -> String:
	if metres >= 1000.0:
		return "%.2f km" % (metres / 1000.0)
	return "%d m" % int(round(metres))
