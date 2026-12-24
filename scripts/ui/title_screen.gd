extends Control
## 타이틀 화면 — 출발 / 난이도 / 설정 / 리더보드 / 최고 기록.

const RACE_SCENE := "res://scenes/race.tscn"
const SETTINGS_SCENE := "res://scenes/settings.tscn"
const LEADERBOARD_SCENE := "res://scenes/leaderboard.tscn"

var _difficulty_label: Label
var _difficulty_short: Label
var _best_label: Label
var _remote_label: Label
var _client: LeaderboardClient


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_client = LeaderboardClient.new()
	_client.name = "LeaderboardClient"
	add_child(_client)
	_build()
	_refresh_difficulty()
	_refresh_best()
	_fetch_remote_best()


func _build() -> void:
	var bg := ColorRect.new()
	bg.color = UiTheme.BG
	UiTheme.full_rect(bg)
	add_child(bg)

	var band_top := ColorRect.new()
	band_top.color = Color(0.14, 0.62, 0.86, 0.35)
	band_top.anchor_right = 1.0
	band_top.anchor_top = 0.0
	band_top.anchor_bottom = 0.16
	band_top.offset_bottom = 0.0
	add_child(band_top)

	var band_bottom := ColorRect.new()
	band_bottom.color = Color(1.0, 0.55, 0.18, 0.28)
	band_bottom.anchor_right = 1.0
	band_bottom.anchor_top = 0.84
	band_bottom.anchor_bottom = 1.0
	add_child(band_bottom)

	var margin := MarginContainer.new()
	UiTheme.full_rect(margin)
	margin.add_theme_constant_override("margin_left", 56)
	margin.add_theme_constant_override("margin_right", 56)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_bottom", 24)
	add_child(margin)

	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 14)
	margin.add_child(column)

	var kicker := UiTheme.make_label("해안도로 질주 · Godot 4 Android", 24, UiTheme.ACCENT_ALT)
	kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(kicker)

	var title := UiTheme.make_label("박서준 차차차", 92, UiTheme.TEXT_LIGHT, 22)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)

	var sub := UiTheme.make_label("아빠 차 화이트 GV80으로 떠나는 5차선 해안 질주", 26, UiTheme.TEXT_LIGHT)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(sub)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 12)
	column.add_child(spacer)

	# 난이도 선택
	var diff_row := HBoxContainer.new()
	diff_row.alignment = BoxContainer.ALIGNMENT_CENTER
	diff_row.add_theme_constant_override("separation", 16)
	column.add_child(diff_row)
	var left_btn := UiTheme.make_button("◀", UiTheme.ACCENT_ALT, UiTheme.TEXT_DARK, 34)
	left_btn.custom_minimum_size = Vector2(96, 84)
	left_btn.pressed.connect(func() -> void: _cycle_difficulty(-1))
	diff_row.add_child(left_btn)

	var diff_box := VBoxContainer.new()
	diff_box.custom_minimum_size = Vector2(360, 0)
	diff_box.alignment = BoxContainer.ALIGNMENT_CENTER
	diff_row.add_child(diff_box)
	_difficulty_label = UiTheme.make_label("보통", 44, UiTheme.ACCENT, 8)
	_difficulty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	diff_box.add_child(_difficulty_label)
	_difficulty_short = UiTheme.make_label("", 22, UiTheme.TEXT_LIGHT)
	_difficulty_short.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	diff_box.add_child(_difficulty_short)

	var right_btn := UiTheme.make_button("▶", UiTheme.ACCENT_ALT, UiTheme.TEXT_DARK, 34)
	right_btn.custom_minimum_size = Vector2(96, 84)
	right_btn.pressed.connect(func() -> void: _cycle_difficulty(1))
	diff_row.add_child(right_btn)

	var start_btn := UiTheme.make_button("출발!", UiTheme.ACCENT, UiTheme.TEXT_DARK, 52)
	start_btn.custom_minimum_size = Vector2(420, 112)
	start_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	start_btn.pressed.connect(_on_start_pressed)
	column.add_child(start_btn)

	var menu_row := HBoxContainer.new()
	menu_row.alignment = BoxContainer.ALIGNMENT_CENTER
	menu_row.add_theme_constant_override("separation", 20)
	column.add_child(menu_row)
	var settings_btn := UiTheme.make_button("설정", UiTheme.PANEL_LIGHT, UiTheme.TEXT_DARK, 30)
	settings_btn.pressed.connect(func() -> void: get_tree().change_scene_to_file(SETTINGS_SCENE))
	menu_row.add_child(settings_btn)
	var board_btn := UiTheme.make_button("리더보드", UiTheme.PANEL_LIGHT, UiTheme.TEXT_DARK, 30)
	board_btn.pressed.connect(func() -> void: get_tree().change_scene_to_file(LEADERBOARD_SCENE))
	menu_row.add_child(board_btn)

	_best_label = UiTheme.make_label("", 28, UiTheme.TEXT_LIGHT)
	_best_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_best_label)
	_remote_label = UiTheme.make_label("", 22, UiTheme.ACCENT_ALT)
	_remote_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_remote_label)

	var footer := UiTheme.make_label("무료 오픈소스 에셋(CC0) · Godot 4 · Galaxy Z Fold 2 / Galaxy Tab S7 대응", 18, Color(1, 1, 1, 0.6))
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(footer)


func _cycle_difficulty(step: int) -> void:
	SettingsStore.cycle_difficulty(step)
	_refresh_difficulty()


func _refresh_difficulty() -> void:
	var id := String(SettingsStore.get_value("difficulty", "normal"))
	var emoji := String(Difficulty.EMOJIS.get(id, "🏁"))
	_difficulty_label.text = "%s  %s" % [emoji, Difficulty.label_of(id)]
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
		_remote_label.text = "공유 리더보드: 오프라인 (로컬 기록으로 계속)"
		return
	var top: Dictionary = scores[0]
	_remote_label.text = "공유 1위  %s  %s점 · 최대 콤보 ×%d" % [
		str(top.get("name", "박서준")),
		_thousands(int(top.get("score", 0))),
		int(top.get("max_combo", 0)),
	]


func _on_start_pressed() -> void:
	get_tree().change_scene_to_file(RACE_SCENE)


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
