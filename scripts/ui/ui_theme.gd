class_name UiTheme
extends RefCounted
## 화면 공통 색·폰트·버튼·패널·게이지.
## v0.2.0: 한글 폰트(Jua·나눔고딕 OFL) 내장, 잉크 카툰 커스텀 UI 에셋(assets/ui/*.png) 11종 +
## 생성 필(pill)·유리 패널 9-slice 로 기본 Godot 흰 버튼을 전부 대체한다.
## 화면 크기는 4:3(폴드2 펼침) ~ 20:9(폰) 까지 앵커로 대응한다.

const BG := Color(0.035, 0.045, 0.085)
const INK := Color(0.055, 0.05, 0.10)
const OUTLINE := Color(0.045, 0.04, 0.075)
const PANEL_LIGHT := Color(0.98, 0.985, 1.0, 0.95)
const PANEL_DARK := Color(0.05, 0.065, 0.125, 0.88)
const TEXT_LIGHT := Color(0.985, 0.99, 1.0)
const TEXT_DARK := Color(0.07, 0.08, 0.13)
const ACCENT := Color(1.0, 0.78, 0.16)
const ACCENT_ALT := Color(0.2, 0.86, 1.0)
const DANGER := Color(1.0, 0.3, 0.22)
const GOOD := Color(0.55, 1.0, 0.35)

const UI_DIR := "res://assets/ui/"
const FONT_TITLE := "res://assets/fonts/Jua-Regular.ttf"
const FONT_BOLD := "res://assets/fonts/NanumGothic-Bold.ttf"
const FONT_BODY := "res://assets/fonts/NanumGothic-Regular.ttf"

static var _font_cache: Dictionary = {}
static var _tex_cache: Dictionary = {}


## kind: "title"(Jua) | "bold"(나눔고딕 Bold) | "body"(나눔고딕 Regular)
static func font(kind: String = "title") -> Font:
	if _font_cache.has(kind):
		return _font_cache[kind]
	var path := FONT_TITLE
	if kind == "bold":
		path = FONT_BOLD
	elif kind == "body":
		path = FONT_BODY
	var f: Font = null
	if ResourceLoader.exists(path):
		var res = load(path)
		if res is Font:
			f = res
	_font_cache[kind] = f
	return f


static func texture(name: String) -> Texture2D:
	if _tex_cache.has(name):
		return _tex_cache[name]
	var path := UI_DIR + name
	var t: Texture2D = null
	if ResourceLoader.exists(path):
		var res = load(path)
		if res is Texture2D:
			t = res
	_tex_cache[name] = t
	return t


## 라벨. outline 은 픽셀 외곽선 두께(0 이면 없음). 폰트 기본은 Jua, 본문은 "bold"/"body".
static func make_label(text: String, size: int, color: Color = TEXT_LIGHT, outline: int = 0, font_kind: String = "title", shadow: bool = true) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var f := font(font_kind)
	if f != null:
		label.add_theme_font_override("font", f)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	if outline > 0:
		label.add_theme_constant_override("outline_size", outline)
		label.add_theme_color_override("font_outline_color", OUTLINE)
	if shadow:
		label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.02, 0.55))
		label.add_theme_constant_override("shadow_offset_x", 0)
		label.add_theme_constant_override("shadow_offset_y", maxi(2, int(size * 0.05)))
		label.add_theme_constant_override("shadow_outline_size", maxi(outline, 2))
	return label


## 둥근 잉크 테두리 버튼(설정·리더보드 등 보조 버튼). 기본 Godot 회색 버튼 대체.
static func style_button(btn: Button, bg: Color, fg: Color, font_size: int = 32, radius: int = 28) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = bg
	normal.set_corner_radius_all(radius)
	normal.set_border_width_all(4)
	normal.border_color = INK
	normal.content_margin_left = 28
	normal.content_margin_right = 28
	normal.content_margin_top = 12
	normal.content_margin_bottom = 14
	normal.shadow_color = Color(0.0, 0.0, 0.03, 0.45)
	normal.shadow_size = 6
	normal.shadow_offset = Vector2(0, 5)
	btn.add_theme_stylebox_override("normal", normal)
	var hover: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	hover.bg_color = bg.lightened(0.12)
	btn.add_theme_stylebox_override("hover", hover)
	var pressed: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	pressed.bg_color = bg.darkened(0.14)
	pressed.shadow_offset = Vector2(0, 1)
	pressed.shadow_size = 2
	btn.add_theme_stylebox_override("pressed", pressed)
	var focus: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	focus.bg_color = bg.lightened(0.05)
	btn.add_theme_stylebox_override("focus", focus)
	var disabled: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	disabled.bg_color = Color(bg.r, bg.g, bg.b, 0.35)
	btn.add_theme_stylebox_override("disabled", disabled)
	var f := font("title")
	if f != null:
		btn.add_theme_font_override("font", f)
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", fg)
	btn.add_theme_color_override("font_hover_color", fg)
	btn.add_theme_color_override("font_pressed_color", fg)
	btn.add_theme_color_override("font_focus_color", fg)
	btn.add_theme_color_override("font_disabled_color", Color(fg.r, fg.g, fg.b, 0.5))
	if fg.get_luminance() > 0.5:
		btn.add_theme_color_override("font_outline_color", OUTLINE)
		btn.add_theme_constant_override("outline_size", 0)


static func make_button(text: String, bg: Color = ACCENT, fg: Color = TEXT_DARK, font_size: int = 34) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.focus_mode = Control.FOCUS_NONE
	btn.custom_minimum_size = Vector2(240, 88)
	style_button(btn, bg, fg, font_size)
	btn.pivot_offset = Vector2(120, 44)
	btn.resized.connect(func() -> void: btn.pivot_offset = btn.size * 0.5)
	btn.button_down.connect(func() -> void: btn.scale = Vector2(0.95, 0.95))
	btn.button_up.connect(func() -> void: btn.scale = Vector2.ONE)
	return btn


## 커스텀 필(pill) 버튼 — btn-go.png(주황)·btn-blue.png(파랑) 9-slice 글래스 글로시.
## style: "go" | "blue"
static func make_pill_button(text: String, style: String = "go", font_size: int = 60, min_size: Vector2 = Vector2(520, 152)) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.focus_mode = Control.FOCUS_NONE
	btn.custom_minimum_size = min_size
	var tex_name := "btn-go.png" if style == "go" else "btn-blue.png"
	var tex := texture(tex_name)
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	var margin := 90 if style == "go" else 54
	sb.texture_margin_left = margin
	sb.texture_margin_right = margin
	sb.texture_margin_top = margin
	sb.texture_margin_bottom = margin
	sb.content_margin_left = 48
	sb.content_margin_right = 48
	sb.content_margin_top = 10
	sb.content_margin_bottom = 14
	btn.add_theme_stylebox_override("normal", sb)
	var hover: StyleBoxTexture = sb.duplicate() as StyleBoxTexture
	hover.modulate_color = Color(1.08, 1.08, 1.08, 1.0)
	btn.add_theme_stylebox_override("hover", hover)
	var pressed: StyleBoxTexture = sb.duplicate() as StyleBoxTexture
	pressed.modulate_color = Color(0.88, 0.88, 0.88, 1.0)
	btn.add_theme_stylebox_override("pressed", pressed)
	var focus: StyleBoxTexture = sb.duplicate() as StyleBoxTexture
	focus.modulate_color = Color(1.03, 1.03, 1.03, 1.0)
	btn.add_theme_stylebox_override("focus", focus)
	var disabled: StyleBoxTexture = sb.duplicate() as StyleBoxTexture
	disabled.modulate_color = Color(0.6, 0.6, 0.6, 0.6)
	btn.add_theme_stylebox_override("disabled", disabled)
	var f := font("title")
	if f != null:
		btn.add_theme_font_override("font", f)
	btn.add_theme_font_size_override("font_size", font_size)
	var fg := Color(1.0, 0.97, 0.86) if style == "go" else Color(0.96, 0.99, 1.0)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		btn.add_theme_color_override(c, fg)
	btn.add_theme_color_override("font_outline_color", Color(0.24, 0.08, 0.0) if style == "go" else Color(0.02, 0.12, 0.36))
	btn.add_theme_constant_override("outline_size", 10 if style == "go" else 7)
	btn.add_theme_color_override("font_disabled_color", Color(fg.r, fg.g, fg.b, 0.5))
	btn.resized.connect(func() -> void: btn.pivot_offset = btn.size * 0.5)
	btn.button_down.connect(func() -> void: btn.scale = Vector2(0.96, 0.96))
	btn.button_up.connect(func() -> void: btn.scale = Vector2.ONE)
	return btn


## 커스텀 아이콘 버튼(btn-left/right/turbo/jump/pause/sound/mute/settings/cannon). 원형 잉크 버튼 PNG.
static func make_icon_button(tex_name: String, size_px: float = 140.0) -> TextureButton:
	var btn := TextureButton.new()
	btn.texture_normal = texture(tex_name)
	btn.ignore_texture_size = true
	btn.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	btn.custom_minimum_size = Vector2(size_px, size_px)
	btn.focus_mode = Control.FOCUS_NONE
	btn.resized.connect(func() -> void: btn.pivot_offset = btn.size * 0.5)
	btn.button_down.connect(func() -> void:
		btn.scale = Vector2(0.91, 0.91)
		btn.modulate = Color(0.86, 0.86, 0.86, 1.0)
	)
	btn.button_up.connect(func() -> void:
		btn.scale = Vector2.ONE
		btn.modulate = Color(1, 1, 1, 1)
	)
	return btn


static func make_panel(bg: Color = PANEL_LIGHT, radius: int = 30, margin: int = 28) -> PanelContainer:
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	sb.set_border_width_all(4)
	sb.border_color = INK
	sb.set_content_margin_all(margin)
	sb.shadow_color = Color(0.0, 0.0, 0.03, 0.5)
	sb.shadow_size = 12
	sb.shadow_offset = Vector2(0, 6)
	panel.add_theme_stylebox_override("panel", sb)
	return panel


## 9-slice 유리 패널(panel-glass.png / panel-light.png).
static func make_sliced_panel(light: bool = false, margin: int = 26) -> PanelContainer:
	var panel := PanelContainer.new()
	var sb := StyleBoxTexture.new()
	sb.texture = texture("panel-light.png" if light else "panel-glass.png")
	var m := 52
	sb.texture_margin_left = m
	sb.texture_margin_right = m
	sb.texture_margin_top = m
	sb.texture_margin_bottom = m
	sb.content_margin_left = margin
	sb.content_margin_right = margin
	sb.content_margin_top = margin
	sb.content_margin_bottom = margin
	panel.add_theme_stylebox_override("panel", sb)
	return panel


static func make_bar(size: Vector2, fill_color: Color, back_color: Color = Color(1, 1, 1, 0.18)) -> Dictionary:
	var back := Panel.new()
	back.custom_minimum_size = size
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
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


## 세그먼트 게이지(연료·속도계) — 둥근 사각 칸 count 개.
static func make_segment_bar(count: int, seg_size: Vector2, gap: int = 6) -> Dictionary:
	var root := HBoxContainer.new()
	root.add_theme_constant_override("separation", gap)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var segs: Array[Panel] = []
	for i in count:
		var p := Panel.new()
		p.custom_minimum_size = seg_size
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(1, 1, 1, 0.10)
		sb.set_corner_radius_all(int(seg_size.y * 0.28))
		sb.set_border_width_all(2)
		sb.border_color = Color(0.04, 0.035, 0.08, 0.95)
		p.add_theme_stylebox_override("panel", sb)
		root.add_child(p)
		segs.append(p)
	return {"root": root, "segments": segs, "count": count, "last_filled": -1, "last_low": false}


static func set_segment_bar(bar: Dictionary, ratio: float, fill_color: Color, low_color: Color = DANGER, low_threshold: float = 0.25) -> void:
	var segs: Array = bar["segments"]
	var n: int = int(bar["count"])
	var filled := int(ceil(clampf(ratio, 0.0, 1.0) * float(n)))
	var low: bool = ratio <= low_threshold
	if int(bar["last_filled"]) == filled and bool(bar["last_low"]) == low:
		return
	bar["last_filled"] = filled
	bar["last_low"] = low
	for i in n:
		var p: Panel = segs[i]
		var sb: StyleBoxFlat = p.get_theme_stylebox("panel")
		if i < filled:
			sb.bg_color = low_color if low else fill_color
		else:
			sb.bg_color = Color(1, 1, 1, 0.10)


static func full_rect(control: Control) -> void:
	control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
