extends Control
## 리더보드 화면 — 전 기기 공유 기록(Cloudflare Worker + D1)과 이 기기 기록을 합쳐 보여 준다.

const TITLE_SCENE := "res://scenes/title.tscn"
const ROW_LIMIT := 20

var _client: LeaderboardClient
var _list: VBoxContainer
var _status: Label
var _refresh_btn: Button
var _loading: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_client = LeaderboardClient.new()
	_client.name = "LeaderboardClient"
	add_child(_client)
	_build()
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_tree().change_scene_to_file(TITLE_SCENE)


func _build() -> void:
	var bg := ColorRect.new()
	bg.color = UiTheme.BG
	UiTheme.full_rect(bg)
	add_child(bg)

	var margin := MarginContainer.new()
	UiTheme.full_rect(margin)
	margin.add_theme_constant_override("margin_left", 56)
	margin.add_theme_constant_override("margin_right", 56)
	margin.add_theme_constant_override("margin_top", 26)
	margin.add_theme_constant_override("margin_bottom", 22)
	add_child(margin)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	margin.add_child(column)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 20)
	column.add_child(header)
	var title := UiTheme.make_label("리더보드", 54, UiTheme.TEXT_LIGHT, 12)
	header.add_child(title)
	_status = UiTheme.make_label("불러오는 중...", 24, UiTheme.ACCENT_ALT)
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	header.add_child(_status)

	var nick := UiTheme.make_label("내 닉네임: %s" % String(SettingsStore.get_value("nickname", "박서준")), 24, UiTheme.TEXT_LIGHT)
	column.add_child(nick)

	var panel := UiTheme.make_panel(UiTheme.PANEL_LIGHT, 26, 18)
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(panel)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)

	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 6)
	scroll.add_child(_list)

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 24)
	column.add_child(buttons)
	_refresh_btn = UiTheme.make_button("새로고침", UiTheme.PANEL_LIGHT, UiTheme.TEXT_DARK, 30)
	_refresh_btn.pressed.connect(_refresh)
	buttons.add_child(_refresh_btn)
	var back_btn := UiTheme.make_button("돌아가기", UiTheme.ACCENT, UiTheme.TEXT_DARK, 32)
	back_btn.pressed.connect(func() -> void: get_tree().change_scene_to_file(TITLE_SCENE))
	buttons.add_child(back_btn)


func _refresh() -> void:
	if _loading:
		return
	_loading = true
	_refresh_btn.disabled = true
	_status.text = "불러오는 중..."
	var result: Dictionary = await _client.load_board(ROW_LIMIT)
	_loading = false
	_refresh_btn.disabled = false
	var entries: Array = result.get("entries", [])
	var remote_ok := bool(result.get("remote_ok", false))
	_status.text = "공유 리더보드 연결됨" if remote_ok else "오프라인 — 이 기기 기록만 표시"
	_populate(entries)


func _populate(entries: Array) -> void:
	for child in _list.get_children():
		child.queue_free()
	if entries.is_empty():
		var empty := UiTheme.make_label("아직 기록이 없어요. 첫 주행을 시작해 보세요!", 28, UiTheme.TEXT_DARK)
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_list.add_child(empty)
		return
	var header_row := HBoxContainer.new()
	header_row.add_theme_constant_override("separation", 14)
	_list.add_child(header_row)
	header_row.add_child(_cell("#", 70, 22, Color(0.3, 0.33, 0.45)))
	header_row.add_child(_cell("이름", 220, 22, Color(0.3, 0.33, 0.45)))
	header_row.add_child(_cell("점수", 220, 22, Color(0.3, 0.33, 0.45)))
	header_row.add_child(_cell("거리", 160, 22, Color(0.3, 0.33, 0.45)))
	header_row.add_child(_cell("최대 콤보", 150, 22, Color(0.3, 0.33, 0.45)))
	header_row.add_child(_cell("날짜", 150, 22, Color(0.3, 0.33, 0.45)))

	for i in entries.size():
		var e: Dictionary = entries[i]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		_list.add_child(row)
		var rank_color := UiTheme.TEXT_DARK if i > 0 else Color(0.86, 0.42, 0.02)
		row.add_child(_cell("%d" % (i + 1), 70, 28, rank_color))
		var name_text := str(e.get("name", "박서준"))
		if bool(e.get("local", false)):
			name_text += " ·이 기기"
		row.add_child(_cell(name_text, 220, 28, UiTheme.TEXT_DARK))
		row.add_child(_cell(_thousands(int(e.get("score", 0))), 220, 28, UiTheme.TEXT_DARK))
		row.add_child(_cell(_format_distance(int(e.get("distance", 0))), 160, 26, UiTheme.TEXT_DARK))
		row.add_child(_cell("×%d" % int(e.get("max_combo", 0)), 150, 26, UiTheme.TEXT_DARK))
		row.add_child(_cell(_short_date(str(e.get("date", ""))), 150, 24, Color(0.3, 0.33, 0.45)))


func _cell(text: String, width: float, font_size: int, color: Color) -> Label:
	var label := UiTheme.make_label(text, font_size, color)
	label.custom_minimum_size = Vector2(width, 0)
	label.clip_text = true
	return label


func _short_date(iso: String) -> String:
	if iso.length() >= 10:
		return iso.substr(5, 5)
	return iso


func _thousands(value: int) -> String:
	var text := str(maxi(value, 0))
	var out := ""
	while text.length() > 3:
		out = "," + text.substr(text.length() - 3) + out
		text = text.substr(0, text.length() - 3)
	return text + out


func _format_distance(metres: int) -> String:
	var km := float(metres) / 1000.0
	if km >= 10.0:
		return "%d km" % int(round(km))
	return "%.2f km" % km
