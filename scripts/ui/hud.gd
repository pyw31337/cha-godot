extends CanvasLayer
## 주행 HUD — 점수·거리·속도, 콤보·콤보 게이지, 연료, 일시정지, 터치 버튼(좌/우/점프/터보),
## 콤보 외침(callout), 카운트다운, 일시정지·게임오버 오버레이.
## 앵커 기반 배치라 4:3(폴드2 펼침) ~ 20:9(폰) 모두 대응한다.

signal steer_left
signal steer_right
signal jump_pressed
signal turbo_pressed
signal pause_pressed
signal resume_pressed
signal restart_pressed
signal title_pressed

var _score_label: Label
var _distance_label: Label
var _speed_label: Label
var _combo_box: VBoxContainer
var _combo_label: Label
var _combo_best_label: Label
var _combo_bar: Dictionary
var _fuel_label: Label
var _fuel_bar: Dictionary
var _pause_btn: Button
var _callout_label: Label
var _countdown_label: Label
var _overlay: Control
var _overlay_title: Label
var _overlay_stats: Label
var _overlay_buttons: HBoxContainer


func _ready() -> void:
	layer = 10
	_build()


func _build() -> void:
	var root := Control.new()
	root.name = "HudRoot"
	UiTheme.full_rect(root)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# ---- 좌상단: 점수·거리·속도 ----
	var top_left := VBoxContainer.new()
	top_left.anchor_left = 0.0
	top_left.anchor_top = 0.0
	top_left.offset_left = 30
	top_left.offset_top = 16
	top_left.add_theme_constant_override("separation", 0)
	root.add_child(top_left)
	_score_label = UiTheme.make_label("0점", 54, UiTheme.TEXT_LIGHT, 12)
	top_left.add_child(_score_label)
	_distance_label = UiTheme.make_label("0 m", 28, UiTheme.TEXT_LIGHT, 6)
	top_left.add_child(_distance_label)
	_speed_label = UiTheme.make_label("0 km/h", 26, UiTheme.ACCENT_ALT, 6)
	top_left.add_child(_speed_label)

	# ---- 상단 중앙: 콤보 ----
	_combo_box = VBoxContainer.new()
	_combo_box.anchor_left = 0.5
	_combo_box.anchor_right = 0.5
	_combo_box.offset_left = -220
	_combo_box.offset_right = 220
	_combo_box.offset_top = 10
	_combo_box.offset_bottom = 150
	_combo_box.add_theme_constant_override("separation", 4)
	_combo_box.visible = false
	root.add_child(_combo_box)
	_combo_label = UiTheme.make_label("콤보 ×0", 50, UiTheme.TEXT_LIGHT, 12)
	_combo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_combo_box.add_child(_combo_label)
	var combo_center := CenterContainer.new()
	_combo_box.add_child(combo_center)
	_combo_bar = UiTheme.make_bar(Vector2(300, 16), UiTheme.GOOD)
	combo_center.add_child(_combo_bar["root"])
	_combo_best_label = UiTheme.make_label("최고 콤보 ×0", 22, UiTheme.TEXT_LIGHT, 5)
	_combo_best_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_combo_box.add_child(_combo_best_label)

	# ---- 우상단: 연료·일시정지 ----
	var top_right := VBoxContainer.new()
	top_right.anchor_left = 1.0
	top_right.anchor_right = 1.0
	top_right.offset_left = -300
	top_right.offset_right = -26
	top_right.offset_top = 16
	top_right.offset_bottom = 170
	top_right.add_theme_constant_override("separation", 6)
	top_right.alignment = BoxContainer.ALIGNMENT_BEGIN
	root.add_child(top_right)
	var fuel_row := HBoxContainer.new()
	fuel_row.alignment = BoxContainer.ALIGNMENT_END
	fuel_row.add_theme_constant_override("separation", 10)
	top_right.add_child(fuel_row)
	_fuel_label = UiTheme.make_label("연료 100%", 26, UiTheme.TEXT_LIGHT, 6)
	fuel_row.add_child(_fuel_label)
	var fuel_bar_center := CenterContainer.new()
	top_right.add_child(fuel_bar_center)
	_fuel_bar = UiTheme.make_bar(Vector2(270, 20), UiTheme.ACCENT)
	fuel_bar_center.add_child(_fuel_bar["root"])
	_pause_btn = UiTheme.make_button("Ⅱ", UiTheme.PANEL_LIGHT, UiTheme.TEXT_DARK, 34)
	_pause_btn.custom_minimum_size = Vector2(78, 78)
	_pause_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	_pause_btn.pressed.connect(func() -> void: pause_pressed.emit())
	top_right.add_child(_pause_btn)

	# ---- 중앙: 콜아웃 / 카운트다운 ----
	_callout_label = UiTheme.make_label("", 86, UiTheme.ACCENT, 16)
	_callout_label.anchor_left = 0.5
	_callout_label.anchor_right = 0.5
	_callout_label.anchor_top = 0.5
	_callout_label.anchor_bottom = 0.5
	_callout_label.offset_left = -420
	_callout_label.offset_right = 420
	_callout_label.offset_top = -150
	_callout_label.offset_bottom = 40
	_callout_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_callout_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_callout_label.modulate.a = 0.0
	root.add_child(_callout_label)

	_countdown_label = UiTheme.make_label("", 150, UiTheme.TEXT_LIGHT, 24)
	_countdown_label.anchor_left = 0.5
	_countdown_label.anchor_right = 0.5
	_countdown_label.anchor_top = 0.5
	_countdown_label.anchor_bottom = 0.5
	_countdown_label.offset_left = -300
	_countdown_label.offset_right = 300
	_countdown_label.offset_top = -160
	_countdown_label.offset_bottom = 80
	_countdown_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_countdown_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	root.add_child(_countdown_label)

	# ---- 터치 버튼: 좌하단 ◀ / 우하단 ▶ + 점프·터보 ----
	var steer_left_btn := _touch_button("◀", 140, 140, 54)
	steer_left_btn.anchor_left = 0.0
	steer_left_btn.anchor_top = 1.0
	steer_left_btn.anchor_bottom = 1.0
	steer_left_btn.offset_left = 28
	steer_left_btn.offset_right = 168
	steer_left_btn.offset_top = -190
	steer_left_btn.offset_bottom = -50
	steer_left_btn.pressed.connect(func() -> void: steer_left.emit())
	root.add_child(steer_left_btn)

	var right_column := VBoxContainer.new()
	right_column.anchor_left = 1.0
	right_column.anchor_right = 1.0
	right_column.anchor_top = 1.0
	right_column.anchor_bottom = 1.0
	right_column.offset_left = -168
	right_column.offset_right = -28
	right_column.offset_top = -470
	right_column.offset_bottom = -50
	right_column.alignment = BoxContainer.ALIGNMENT_END
	right_column.add_theme_constant_override("separation", 10)
	root.add_child(right_column)

	var jump_btn := _touch_button("점프", 140, 100, 34)
	jump_btn.pressed.connect(func() -> void: jump_pressed.emit())
	right_column.add_child(jump_btn)
	var turbo_btn := _touch_button("터보", 140, 100, 34)
	turbo_btn.pressed.connect(func() -> void: turbo_pressed.emit())
	right_column.add_child(turbo_btn)
	var steer_right_btn := _touch_button("▶", 140, 140, 54)
	steer_right_btn.pressed.connect(func() -> void: steer_right.emit())
	right_column.add_child(steer_right_btn)

	# ---- 오버레이 (일시정지 / 게임오버) ----
	_overlay = Control.new()
	UiTheme.full_rect(_overlay)
	_overlay.visible = false
	root.add_child(_overlay)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.05, 0.72)
	UiTheme.full_rect(dim)
	_overlay.add_child(dim)
	var center := CenterContainer.new()
	UiTheme.full_rect(center)
	_overlay.add_child(center)
	var panel := UiTheme.make_panel(UiTheme.PANEL_LIGHT, 34, 34)
	panel.custom_minimum_size = Vector2(620, 0)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 18)
	panel.add_child(box)
	_overlay_title = UiTheme.make_label("일시정지", 60, UiTheme.TEXT_DARK)
	_overlay_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_overlay_title)
	_overlay_stats = UiTheme.make_label("", 30, UiTheme.TEXT_DARK)
	_overlay_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_overlay_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_overlay_stats)
	_overlay_buttons = HBoxContainer.new()
	_overlay_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	_overlay_buttons.add_theme_constant_override("separation", 16)
	box.add_child(_overlay_buttons)


func _touch_button(text: String, w: float, h: float, font_size: int) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.focus_mode = Control.FOCUS_NONE
	btn.custom_minimum_size = Vector2(w, h)
	UiTheme.style_button(btn, Color(1, 1, 1, 0.82), UiTheme.TEXT_DARK, font_size, 30)
	return btn


## RaceWorld 가 매 프레임 상태를 밀어 준다.
func update_state(state: Dictionary) -> void:
	_score_label.text = "%s점" % _thousands(int(state.get("score", 0)))
	_distance_label.text = _format_distance(float(state.get("distance", 0.0)))
	_speed_label.text = "%d km/h" % int(round(float(state.get("speed_kmh", 0.0))))

	var fuel := float(state.get("fuel", 100.0))
	_fuel_label.text = "연료 %d%%" % int(ceil(clampf(fuel, 0.0, 100.0)))
	UiTheme.set_bar_ratio(_fuel_bar, fuel / 100.0)
	var fuel_fill: ColorRect = _fuel_bar["fill"]
	fuel_fill.color = UiTheme.DANGER if fuel < 25.0 else UiTheme.ACCENT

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


func hide_overlay() -> void:
	_overlay.visible = false


func show_pause() -> void:
	_show_overlay("일시정지", "잠깐 숨 고르는 중\n난이도: %s" % Difficulty.label_of(String(SettingsStore.get_value("difficulty", "normal"))), [
		{"text": "계속", "bg": UiTheme.ACCENT, "signal": resume_pressed},
		{"text": "다시", "bg": UiTheme.PANEL_LIGHT, "signal": restart_pressed},
		{"text": "타이틀", "bg": UiTheme.PANEL_LIGHT, "signal": title_pressed},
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
		{"text": "다시 달리기", "bg": UiTheme.ACCENT, "signal": restart_pressed},
		{"text": "타이틀", "bg": UiTheme.PANEL_LIGHT, "signal": title_pressed},
	])


func _show_overlay(title: String, stats: String, buttons: Array) -> void:
	_overlay_title.text = title
	_overlay_stats.text = stats
	for child in _overlay_buttons.get_children():
		child.queue_free()
	for spec in buttons:
		var btn := UiTheme.make_button(String(spec["text"]), spec["bg"], UiTheme.TEXT_DARK, 30)
		btn.custom_minimum_size = Vector2(170, 80)
		var sig: Signal = spec["signal"]
		btn.pressed.connect(func() -> void: sig.emit())
		_overlay_buttons.add_child(btn)
	_overlay.visible = true
	_pause_btn.visible = false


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
