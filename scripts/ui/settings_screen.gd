extends Control
## 설정 화면 — BGM/SFX/Voice/Combo 버스 볼륨, 음소거, VSync·최대 FPS, 난이도, 닉네임.

const TITLE_SCENE := "res://scenes/title.tscn"

var _slider_values: Dictionary = {}
var _toggle_buttons: Dictionary = {}
var _dynamic_buttons: Array[Button] = []
var _rows: VBoxContainer
var _nickname_edit: LineEdit


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	_sync_controls()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_go_back()


func _build() -> void:
	var bg := ColorRect.new()
	bg.color = UiTheme.BG
	var glow := ColorRect.new()
	glow.color = Color(0.12, 0.22, 0.45, 0.35)
	glow.anchor_right = 1.0
	glow.anchor_top = 0.0
	glow.anchor_bottom = 0.22
	add_child(glow)
	UiTheme.full_rect(bg)
	add_child(bg)

	var margin := MarginContainer.new()
	UiTheme.full_rect(margin)
	margin.add_theme_constant_override("margin_left", 64)
	margin.add_theme_constant_override("margin_right", 64)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_bottom", 24)
	add_child(margin)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	margin.add_child(column)

	column.add_child(UiTheme.make_label("설정", 60, Color(1.0, 0.86, 0.3), 10))

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)

	_rows = VBoxContainer.new()
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.add_theme_constant_override("separation", 14)
	scroll.add_child(_rows)

	_add_slider_row("BGM 볼륨", "bgm_vol")
	_add_slider_row("효과음(SFX) 볼륨", "sfx_vol")
	_add_slider_row("응원 보이스 볼륨", "voice_vol")
	_add_slider_row("콤보 외침 볼륨", "combo_vol")

	_add_toggle_row("전체 음소거", "muted")
	_add_toggle_row("응원 보이스 사용", "voice")
	_add_toggle_row("콤보 외침 사용", "combo_voice")
	_add_toggle_row("VSync (수직 동기화)", "vsync")

	_add_dynamic_row("최대 FPS", "max_fps", func() -> void: _on_fps_pressed())
	_add_dynamic_row("난이도", "difficulty", func() -> void: _on_difficulty_pressed())

	var nick_row := _make_row("닉네임 (리더보드 표시)")
	_nickname_edit = LineEdit.new()
	_nickname_edit.max_length = 12
	_nickname_edit.custom_minimum_size = Vector2(320, 68)
	_nickname_edit.add_theme_font_override("font", UiTheme.font("bold"))
	_nickname_edit.add_theme_font_size_override("font_size", 28)
	_nickname_edit.add_theme_color_override("font_color", UiTheme.TEXT_DARK)
	_nickname_edit.add_theme_color_override("font_placeholder_color", Color(0.4, 0.42, 0.5))
	_nickname_edit.add_theme_stylebox_override("normal", _line_edit_box(Color(0.98, 0.985, 1.0, 0.96)))
	_nickname_edit.add_theme_stylebox_override("focus", _line_edit_box(Color(1.0, 0.97, 0.85, 1.0)))
	_nickname_edit.text_submitted.connect(_on_nickname_submitted)
	_nickname_edit.focus_exited.connect(_on_nickname_commit)
	nick_row.add_child(_nickname_edit)
	_rows.add_child(nick_row)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 8)
	column.add_child(spacer)

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 24)
	column.add_child(buttons)
	var reset_btn := UiTheme.make_button("기본값으로", UiTheme.PANEL_LIGHT, UiTheme.TEXT_DARK, 30)
	reset_btn.pressed.connect(_on_reset_pressed)
	buttons.add_child(reset_btn)
	var back_btn := UiTheme.make_button("돌아가기", UiTheme.ACCENT, UiTheme.TEXT_DARK, 32)
	back_btn.pressed.connect(_go_back)
	buttons.add_child(back_btn)


func _line_edit_box(bg: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(18)
	sb.set_border_width_all(4)
	sb.border_color = UiTheme.INK
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	return sb


func _make_row(title: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	var label := UiTheme.make_label(title, 28, UiTheme.TEXT_LIGHT, 5, "bold")
	label.custom_minimum_size = Vector2(340, 0)
	row.add_child(label)
	return row


func _add_slider_row(title: String, key: String) -> void:
	var row := _make_row(title)
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.custom_minimum_size = Vector2(360, 56)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var value_label := UiTheme.make_label("0%", 26, UiTheme.ACCENT_ALT)
	value_label.custom_minimum_size = Vector2(90, 0)
	slider.value_changed.connect(func(v: float) -> void:
		SettingsStore.set_value(key, v)
		value_label.text = "%d%%" % int(round(v * 100.0))
	)
	row.add_child(slider)
	row.add_child(value_label)
	_rows.add_child(row)
	_slider_values[key] = {"slider": slider, "label": value_label}


func _add_toggle_row(title: String, key: String) -> void:
	var row := _make_row(title)
	var btn := UiTheme.make_button("켜짐", UiTheme.ACCENT_ALT, UiTheme.TEXT_DARK, 26)
	btn.custom_minimum_size = Vector2(180, 68)
	btn.pressed.connect(func() -> void:
		var next_value: bool = not bool(SettingsStore.get_value(key, false))
		SettingsStore.set_value(key, next_value)
		_sync_controls()
	)
	row.add_child(btn)
	_rows.add_child(row)
	_toggle_buttons[key] = btn


func _add_dynamic_row(title: String, key: String, on_press: Callable) -> void:
	var row := _make_row(title)
	var btn := UiTheme.make_button("", UiTheme.ACCENT_ALT, UiTheme.TEXT_DARK, 26)
	btn.custom_minimum_size = Vector2(260, 68)
	btn.pressed.connect(on_press)
	row.add_child(btn)
	_rows.add_child(row)
	_dynamic_buttons.append(btn)
	btn.set_meta("key", key)


func _sync_controls() -> void:
	for key in _slider_values.keys():
		var entry: Dictionary = _slider_values[key]
		var v := float(SettingsStore.get_value(key, 0.5))
		var slider: HSlider = entry["slider"]
		slider.set_value_no_signal(v)
		var label: Label = entry["label"]
		label.text = "%d%%" % int(round(v * 100.0))
	for key in _toggle_buttons.keys():
		var btn: Button = _toggle_buttons[key]
		var on := bool(SettingsStore.get_value(key, false))
		btn.text = "켜짐" if on else "꺼짐"
		btn.modulate = Color(1, 1, 1, 1) if on else Color(1, 1, 1, 0.6)
	for btn in _dynamic_buttons:
		var key := String(btn.get_meta("key"))
		if key == "max_fps":
			btn.text = "%d FPS" % int(SettingsStore.get_value("max_fps", 60))
		elif key == "difficulty":
			var id := String(SettingsStore.get_value("difficulty", "normal"))
			btn.text = Difficulty.label_of(id)
	if _nickname_edit != null and not _nickname_edit.has_focus():
		_nickname_edit.text = String(SettingsStore.get_value("nickname", "박서준"))


func _on_fps_pressed() -> void:
	var choices: Array = SettingsStore.FPS_CHOICES
	var current := int(SettingsStore.get_value("max_fps", 60))
	var idx := choices.find(current)
	var next_value: int = choices[(idx + 1) % choices.size()]
	SettingsStore.set_value("max_fps", next_value)
	_sync_controls()


func _on_difficulty_pressed() -> void:
	SettingsStore.cycle_difficulty(1)
	_sync_controls()


func _on_nickname_submitted(_text: String) -> void:
	_on_nickname_commit()


func _on_nickname_commit() -> void:
	if _nickname_edit == null:
		return
	SettingsStore.set_value("nickname", _nickname_edit.text)
	_nickname_edit.text = String(SettingsStore.get_value("nickname", "박서준"))


func _on_reset_pressed() -> void:
	SettingsStore.reset_defaults()
	_sync_controls()


func _go_back() -> void:
	_on_nickname_commit()
	get_tree().change_scene_to_file(TITLE_SCENE)
