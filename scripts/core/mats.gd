class_name Mats
extends RefCounted
## 공용 머티리얼 팩토리 & 캐시 — 셰이더 1개(toon)를 파라미터 조합별로 공유해 드로우콜/상태 전환을 최소화.

const INK := Color(0.055, 0.075, 0.16)

static var _cache: Dictionary = {}


static func _outline(width: float, ink: Color = INK) -> ShaderMaterial:
	var key := "outline_%.4f_%s" % [width, ink.to_html()]
	if _cache.has(key):
		return _cache[key]
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/outline.gdshader")
	m.set_shader_parameter("thickness", width)
	m.set_shader_parameter("outline_color", ink)
	_cache[key] = m
	return m


static func clear_cache() -> void:
	_cache.clear()


## 카툰 셀 셰이딩 머티리얼.
## vertex_color=true → 메쉬 정점 색 사용, inst_color=true → MultiMesh INSTANCE_CUSTOM.rgb 사용
static func toon(color: Color = Color.WHITE, outline: float = 0.0, spec: float = 0.0, shininess: float = 42.0,
		rim: float = 0.0, emission: float = 0.0, vertex_color: bool = false, inst_color: bool = false,
		emission_color: Color = Color(0, 0, 0), outline_color: Color = INK, rim_color: Color = Color(0.78, 0.93, 1.0)) -> ShaderMaterial:
	var key := "toon_%s_%.4f_%.2f_%.1f_%.2f_%.2f_%s_%s_%s_%s" % [
		color.to_html(), outline, spec, shininess, rim, emission, str(vertex_color), str(inst_color),
		emission_color.to_html(), outline_color.to_html() + ("_rim" + rim_color.to_html() if rim > 0.0 else "")]
	if _cache.has(key):
		return _cache[key]
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/toon.gdshader")
	m.set_shader_parameter("base_color", color)
	m.set_shader_parameter("spec_strength", spec)
	m.set_shader_parameter("spec_shininess", shininess)
	m.set_shader_parameter("rim_strength", rim)
	m.set_shader_parameter("rim_color", rim_color)
	m.set_shader_parameter("emission_energy", emission)
	m.set_shader_parameter("emission_color", emission_color)
	m.set_shader_parameter("use_vertex_color", vertex_color)
	m.set_shader_parameter("use_instance_color", inst_color)
	if outline > 0.0:
		m.next_pass = _outline(outline, outline_color)
	_cache[key] = m
	return m


## 발광(언셰이드) 머티리얼 — 램프·코인·네온 등
static func emissive(color: Color, energy: float = 1.0) -> Material:
	var key := "emis_%s_%.2f" % [color.to_html(), energy]
	if _cache.has(key):
		return _cache[key]
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.albedo_color = Color(color.r * energy, color.g * energy, color.b * energy, 1.0)
	_cache[key] = sm
	return sm


## 가산 글로우 빌보드 (할로)
static func halo(color: Color, energy: float = 1.0) -> ShaderMaterial:
	var key := "halo_%s_%.2f" % [color.to_html(), energy]
	if _cache.has(key):
		return _cache[key]
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/halo.gdshader")
	m.set_shader_parameter("halo_color", color)
	m.set_shader_parameter("energy", energy)
	_cache[key] = m
	return m


static func spark(color: Color) -> ShaderMaterial:
	var key := "spark_%s" % color.to_html()
	if _cache.has(key):
		return _cache[key]
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/spark.gdshader")
	m.set_shader_parameter("color", color)
	_cache[key] = m
	return m


static func building(outline: float = 0.06) -> ShaderMaterial:
	var key := "building_%.3f" % outline
	if _cache.has(key):
		return _cache[key]
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/building.gdshader")
	if outline > 0.0:
		m.next_pass = _outline(outline)
	_cache[key] = m
	return m


static func road() -> ShaderMaterial:
	if _cache.has("road"):
		return _cache["road"]
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/road.gdshader")
	_cache["road"] = m
	return m


static func ocean() -> ShaderMaterial:
	if _cache.has("ocean"):
		return _cache["ocean"]
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/ocean.gdshader")
	_cache["ocean"] = m
	return m


static func neon(color: Color = Color(0.15, 0.95, 1.0), energy: float = 1.2) -> ShaderMaterial:
	var key := "neon_%s_%.2f" % [color.to_html(), energy]
	if _cache.has(key):
		return _cache[key]
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/neon.gdshader")
	m.set_shader_parameter("neon_color", color)
	m.set_shader_parameter("energy", energy)
	_cache[key] = m
	return m


static func ramp() -> ShaderMaterial:
	if _cache.has("ramp"):
		return _cache["ramp"]
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/ramp.gdshader")
	_cache["ramp"] = m
	return m


static func grille() -> ShaderMaterial:
	if _cache.has("grille"):
		return _cache["grille"]
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/grille.gdshader")
	_cache["grille"] = m
	return m
