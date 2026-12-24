class_name ComboAtmosphere
extends Node
## 콤보 단계에 따른 환경 보간.
##   Stage 0   맑은 해안 (낮 HDRI · 밝은 안개 · 파란 하늘)
##   Stage 1~5 콤보 팔레트가 안개·태양광·주변광을 물들이며 어두워지기 시작
##   Stage 6+  제로의 영역 — 어둠 집중(주변광·하늘 에너지 급감), 좌우 DJMAX풍 네온 피버 레일 최대
## 원본: pyw31337/cha src/game/StageFx.tsx + sim.ts darkMix/zeroMix 보간.

signal stage_changed(stage: int)

const DAY_HDRI := "res://assets/hdri/syferfontein_18d_clear_puresky_1k.hdr"
const SUNSET_HDRI := "res://assets/hdri/belfast_sunset_puresky_1k.hdr"
const NIGHT_HDRI := "res://assets/hdri/rooftop_night_1k.hdr"

const TRANSITION_SPEED := 2.4

const DAY_AMBIENT := Color(0.62, 0.78, 0.95)
const DAY_FOG := Color(0.66, 0.84, 0.98)
const DAY_SUN := Color(1.0, 0.96, 0.88)
const ZERO_FOG := Color(0.12, 0.02, 0.04)
const ZERO_AMBIENT := Color(0.22, 0.05, 0.08)

const DAY_FOG_DENSITY := 0.0025
const DARK_FOG_DENSITY := 0.01
const ZERO_FOG_DENSITY := 0.035

var stage: int = 0
var combo: int = 0
var dark_mix: float = 0.0
var zero_mix: float = 0.0

var _env: Environment
var _sun: DirectionalLight3D
var _sky_material: PanoramaSkyMaterial
var _hdri_band: String = ""
var _hdri_cache: Dictionary = {}
var _rail_nodes: Array[Node3D] = []
var _rail_material: StandardMaterial3D


## (combo - 2) / 4 → 콤보 3부터 어두워지기 시작해 콤보 6에서 1.
static func compute_dark_target(combo_count: int) -> float:
	return clampf(float(combo_count - 2) / 4.0, 0.0, 1.0)


## (combo - 4) / 2 → 콤보 5→6 사이에 제로의 영역으로 진입.
static func compute_zero_target(combo_count: int) -> float:
	return clampf(float(combo_count - 4) / 2.0, 0.0, 1.0)


static func hdri_band_for(stage_value: int) -> String:
	if stage_value >= 6:
		return "night"
	if stage_value >= 3:
		return "sunset"
	return "day"


static func hdri_path_for(band: String) -> String:
	match band:
		"sunset":
			return SUNSET_HDRI
		"night":
			return NIGHT_HDRI
	return DAY_HDRI


static func rail_opacity_for(stage_value: int) -> float:
	if stage_value <= 0:
		return 0.0
	if stage_value <= 2:
		return 0.6
	if stage_value == 3:
		return 0.72
	if stage_value == 4:
		return 0.84
	if stage_value == 5:
		return 0.92
	return 1.0


func setup(environment: Environment, sun: DirectionalLight3D) -> void:
	_env = environment
	_sun = sun
	if _env != null and _env.sky != null and _env.sky.sky_material is PanoramaSkyMaterial:
		_sky_material = _env.sky.sky_material as PanoramaSkyMaterial
	_apply_hdri(hdri_band_for(stage), true)
	_apply()


func set_rails(nodes: Array, material: StandardMaterial3D) -> void:
	_rail_nodes.clear()
	for n in nodes:
		if n is Node3D:
			_rail_nodes.append(n)
	_rail_material = material
	_apply()


func update_from_combo(combo_count: int, dt: float) -> void:
	combo = combo_count
	var smooth := 1.0 - exp(-TRANSITION_SPEED * dt)
	dark_mix = lerpf(dark_mix, compute_dark_target(combo_count), smooth)
	zero_mix = lerpf(zero_mix, compute_zero_target(combo_count), smooth)
	var next_stage: int = int(clampf(float(combo_count), 0.0, 7.0))
	if next_stage != stage:
		stage = next_stage
		stage_changed.emit(stage)
	_apply_hdri(hdri_band_for(stage), false)
	_apply()


func reset() -> void:
	combo = 0
	dark_mix = 0.0
	zero_mix = 0.0
	if stage != 0:
		stage = 0
		stage_changed.emit(0)
	_apply_hdri("day", false)
	_apply()


## HUD·테스트에서 읽어 가는 현재 보간 스냅샷.
func snapshot() -> Dictionary:
	var pal := Difficulty.stage_palette(stage)
	return {
		"stage": stage,
		"palette": pal,
		"dark_mix": dark_mix,
		"zero_mix": zero_mix,
		"rail_opacity": rail_opacity_for(stage),
		"hdri_band": _hdri_band,
	}


func _apply() -> void:
	var pal := Difficulty.stage_palette(stage)
	if _env != null:
		var ambient := DAY_AMBIENT.lerp(pal["main"], dark_mix * 0.55).lerp(ZERO_AMBIENT, zero_mix)
		_env.ambient_light_color = ambient
		_env.ambient_light_energy = lerpf(lerpf(0.85, 0.55, dark_mix), 0.18, zero_mix)
		var fog_color := DAY_FOG.lerp(pal["alt"], dark_mix).lerp(ZERO_FOG, zero_mix)
		_env.fog_light_color = fog_color
		_env.fog_density = lerpf(lerpf(DAY_FOG_DENSITY, DARK_FOG_DENSITY, dark_mix), ZERO_FOG_DENSITY, zero_mix)
		_env.background_energy_multiplier = lerpf(lerpf(1.0, 0.6, dark_mix), 0.22, zero_mix)
		if _env.glow_enabled:
			_env.glow_intensity = lerpf(0.25, 1.15, zero_mix)
	if _sun != null:
		_sun.light_color = DAY_SUN.lerp(pal["main"], dark_mix * 0.8)
		_sun.light_energy = lerpf(lerpf(1.15, 0.7, dark_mix), 0.32, zero_mix)
	if _rail_material != null:
		var opacity := rail_opacity_for(stage)
		var rail_color: Color = pal["main"]
		rail_color.a = opacity
		_rail_material.albedo_color = rail_color
		_rail_material.emission = pal["main"]
		_rail_material.emission_energy_multiplier = lerpf(0.6, 3.2, opacity)
	for node in _rail_nodes:
		if is_instance_valid(node):
			node.visible = stage > 0


func _apply_hdri(band: String, force: bool) -> void:
	if not force and band == _hdri_band:
		return
	_hdri_band = band
	if _sky_material == null:
		return
	var path := hdri_path_for(band)
	if not _hdri_cache.has(path):
		if not ResourceLoader.exists(path):
			push_warning("ComboAtmosphere: missing HDRI %s" % path)
			return
		var tex = load(path)
		if not (tex is Texture2D):
			return
		_hdri_cache[path] = tex
	_sky_material.panorama = _hdri_cache[path]
