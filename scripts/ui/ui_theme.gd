class_name UiTheme
extends RefCounted
## 화면 공통 색·버튼·패널 스타일. 라이트 배경 위 검은 잉크 테두리, 굵은 타이포, 큰 터치 버튼.
## 화면 크기는 4:3(폴드2 펼침) ~ 20:9(폰) 까지 앵커·여백(px 고정)으로 대응한다.

const BG := Color(0.047, 0.055, 0.102)
const INK := Color(0.063, 0.063, 0.086)
const PANEL_LIGHT := Color(0.98, 0.985, 1.0, 0.94)
const PANEL_DARK := Color(0.09, 0.1, 0.16, 0.9)
const TEXT_LIGHT := Color(0.97, 0.98, 1.0)
const TEXT_DARK := Color(0.07, 0.08, 0.13)
const ACCENT := Color(1.0, 0.76, 0.16)
const ACCENT_ALT := Color(0.2, 0.86, 1.0)
const DANGER := Color(1.0, 0.3, 0.22)
const GOOD := Color(0.55, 1.0, 0.35)


static func make_label(text: String, size: int, color: Color = TEXT_LIGHT, outline: int = 0) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	if outline > 0:
		label.add_theme_constant_override("outline_size", outline)
		label.add_theme_color_override("font_outline_color", INK)
	return label


static func style_button(btn: Button, bg: Color, fg: Color, font_size: int = 32, radius: int = 24) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = bg
	normal.set_corner_radius_all(radius)
	normal.set_border_width_all(3)
	normal.border_color = INK
	normal.content_margin_left = 26
	normal.content_margin_right = 26
	normal.content_margin_top = 12
	normal.content_margin_bottom = 12
	btn.add_theme_stylebox_override("normal", normal)
	var hover: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	hover.bg_color = bg.lightened(0.14)
	btn.add_theme_stylebox_override("hover", hover)
	var pressed: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	pressed.bg_color = bg.darkened(0.16)
	btn.add_theme_stylebox_override("pressed", pressed)
	var focus: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	focus.bg_color = bg.lightened(0.06)
	btn.add_theme_stylebox_override("focus", focus)
	var disabled: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	disabled.bg_color = Color(bg.r, bg.g, bg.b, 0.35)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", fg)
	btn.add_theme_color_override("font_hover_color", fg)
	btn.add_theme_color_override("font_pressed_color", fg)
	btn.add_theme_color_override("font_focus_color", fg)
	btn.add_theme_color_override("font_disabled_color", Color(fg.r, fg.g, fg.b, 0.5))


static func make_button(text: String, bg: Color = ACCENT, fg: Color = TEXT_DARK, font_size: int = 34) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.focus_mode = Control.FOCUS_NONE
	btn.custom_minimum_size = Vector2(240, 88)
	style_button(btn, bg, fg, font_size)
	return btn


static func make_panel(bg: Color = PANEL_LIGHT, radius: int = 30, margin: int = 28) -> PanelContainer:
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	sb.set_border_width_all(4)
	sb.border_color = INK
	sb.set_content_margin_all(margin)
	panel.add_theme_stylebox_override("panel", sb)
	return panel


static func make_bar(size: Vector2, fill_color: Color, back_color: Color = Color(1, 1, 1, 0.18)) -> Dictionary:
	var back := Panel.new()
	back.custom_minimum_size = size
	var sb := StyleBoxFlat.new()
	sb.bg_color = back_color
	sb.set_corner_radius_all(int(size.y / 2.0))
	sb.set_border_width_all(2)
	sb.border_color = INK
	back.add_theme_stylebox_override("panel", sb)
	var fill := ColorRect.new()
	fill.color = fill_color
	fill.position = Vector2(2, 2)
	fill.size = Vector2(size.x - 4, size.y - 4)
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.add_child(fill)
	return {"root": back, "fill": fill, "width": size.x - 4}


static func set_bar_ratio(bar: Dictionary, ratio: float) -> void:
	var fill: ColorRect = bar["fill"]
	fill.size = Vector2(maxf(0.0, float(bar["width"]) * clampf(ratio, 0.0, 1.0)), fill.size.y)


static func full_rect(control: Control) -> void:
	control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
