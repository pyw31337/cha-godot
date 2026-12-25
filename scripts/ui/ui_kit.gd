class_name UiKit
extends RefCounted
## 카툰 아케이드 UI 팩토리 — Jua/나눔고딕 폰트, 두꺼운 네이비 테두리, 글로시 버튼, 세이프에어리어 마진.

const INK := Color(0.055, 0.075, 0.16)
const CREAM := Color(1.0, 0.98, 0.92)
const YELLOW := Color(1.0, 0.80, 0.16)
const ORANGE := Color(1.0, 0.52, 0.10)
const MINT := Color(0.22, 0.82, 0.62)
const SKY := Color(0.18, 0.66, 0.98)
const RED := Color(0.95, 0.26, 0.22)
const WHITE := Color(1, 1, 1)

static var _fonts: Dictionary = {}
static var _tex: Dictionary = {}


static func font(kind: String = "bold") -> Font:
	if _fonts.has(kind):
		return _fonts[kind]
	var path: String = "res://assets/fonts/NanumGothic-Bold.ttf"
	match kind:
		"title":
			path = "res://assets/fonts/Jua-Regular.ttf"
		"bold":
			path = "res://assets/fonts/NanumGothic-Bold.ttf"
		"regular":
			path = "res://assets/fonts/NanumGothic-Regular.ttf"
	var f: Font = load(path)
	_fonts[kind] = f
	return f


static func tex(name: String) -> Texture2D:
	if _tex.has(name):
		return _tex[name]
	var t: Texture2D = load("res://assets/ui/%s.png" % name)
	_tex[name] = t
	return t


static func label(text: String, size: int = 28, color: Color = WHITE, outline: int = 0, outline_color: Color = INK, kind: String = "bold") -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font(kind))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if outline > 0:
		l.add_theme_color_override("font_outline_color", outline_color)
		l.add_theme_constant_override("outline_size", outline)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func stylebox(bg: Color, border: Color = INK, border_w: int = 5, radius: int = 26, shadow: int = 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	if shadow > 0:
		sb.shadow_color = Color(0.02, 0.03, 0.08, 0.35)
		sb.shadow_size = shadow
		sb.shadow_offset = Vector2(0, shadow * 0.6)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	sb.anti_aliasing = true
	return sb


static func panel(bg: Color = Color(0.07, 0.10, 0.22, 0.82), border: Color = INK, border_w: int = 4, radius: int = 28, shadow: int = 8) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", stylebox(bg, border, border_w, radius, shadow))
	return p


static func button(text: String, bg: Color = YELLOW, fg: Color = INK, font_size: int = 34, min_size: Vector2 = Vector2(300, 84)) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = min_size
	b.add_theme_font_override("font", font("title"))
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", fg)
	b.add_theme_color_override("font_hover_color", fg)
	b.add_theme_color_override("font_pressed_color", fg)
	b.add_theme_color_override("font_focus_color", fg)
	var sb_normal := stylebox(bg, INK, 5, mini(30, int(min_size.y * 0.36)), 6)
	var sb_hover := stylebox(bg.lightened(0.12), INK, 5, mini(30, int(min_size.y * 0.36)), 6)
	var sb_pressed := stylebox(bg.darkened(0.14), INK, 5, mini(30, int(min_size.y * 0.36)), 2)
	sb_pressed.content_margin_top = 12
	sb_normal.content_margin_top = 8
	b.add_theme_stylebox_override("normal", sb_normal)
	b.add_theme_stylebox_override("hover", sb_hover)
	b.add_theme_stylebox_override("pressed", sb_pressed)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return b


## 커스텀 이미지 아이콘 버튼 (둥근 버튼 PNG). size = 한 변 크기(px, 논리)
static func icon_button(tex_name: String, size: float = 72.0) -> TextureButton:
	var tb := TextureButton.new()
	tb.texture_normal = tex(tex_name)
	tb.ignore_texture_size = true
	tb.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	tb.custom_minimum_size = Vector2(size, size)
	tb.focus_mode = Control.FOCUS_NONE
	tb.mouse_filter = Control.MOUSE_FILTER_STOP
	return tb


## 슬라이더 (설정용)
static func slider(value: float) -> HSlider:
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.01
	s.value = value
	s.custom_minimum_size = Vector2(150, 44)
	s.focus_mode = Control.FOCUS_NONE
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.16, 0.2, 0.34, 0.9)
	track.set_corner_radius_all(10)
	track.content_margin_top = 8
	track.content_margin_bottom = 8
	var fill := StyleBoxFlat.new()
	fill.bg_color = YELLOW
	fill.set_corner_radius_all(10)
	fill.content_margin_top = 8
	fill.content_margin_bottom = 8
	s.add_theme_stylebox_override("slider", track)
	s.add_theme_stylebox_override("grabber_area", fill)
	s.add_theme_stylebox_override("grabber_area_highlight", fill)
	return s


## 세이프에어리어를 존중하는 풀스크린 마진 컨테이너
static func safe_root() -> MarginContainer:
	var root := MarginContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.anchor_right = 1.0
	root.anchor_bottom = 1.0
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return root


static func apply_safe_margin(mc: MarginContainer, base_x: int = 22, base_y: int = 16) -> void:
	var ml: int = base_x
	var mr: int = base_x
	var mt: int = base_y
	var mb: int = base_y
	if DisplayServer.get_name() != "headless":
		var safe: Rect2i = DisplayServer.get_display_safe_area()
		var scr: Vector2i = DisplayServer.screen_get_size()
		if safe.size.x > 0 and scr.x > 0 and safe.size.x < scr.x:
			var scale_f: float = float(mc.get_viewport_rect().size.x) / float(scr.x)
			ml = maxi(ml, int(float(safe.position.x) * scale_f) + base_x)
			mr = maxi(mr, int(float(scr.x - safe.position.x - safe.size.x) * scale_f) + base_x)
			mt = maxi(mt, int(float(safe.position.y) * scale_f) + base_y)
			mb = maxi(mb, int(float(scr.y - safe.position.y - safe.size.y) * scale_f) + base_y)
	mc.add_theme_constant_override("margin_left", ml)
	mc.add_theme_constant_override("margin_right", mr)
	mc.add_theme_constant_override("margin_top", mt)
	mc.add_theme_constant_override("margin_bottom", mb)


static func is_portrait(vp: Control) -> bool:
	var sz: Vector2 = vp.get_viewport_rect().size
	return sz.y > sz.x * 1.15
