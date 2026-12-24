class_name VehicleFactory
extends RefCounted
## 고폴리 PBR 차량 조립 — tevy.dev CC0 1.0 GLB (실제 미터 단위·분리 휠·클리어코트 페인트).
## v0.2.0 (2026-12-25): Kenney 로우폴리 폐기. 주인공 화이트 SUV(suv.glb, 44,388 tris)와
## 트래픽 6종(해치백·왜건·택시·배달밴·경찰차·픽업). tevy 모델은 +Z 가 앞이라 180° 돌려
## 게임 진행 방향(-Z)을 보게 한다. 재질은 인스턴스별 surface override 로 손본다:
##   paint → 펄 화이트 + metallic 0.35 · roughness 0.14 · clearcoat 1.0 (반사)
##   glass → 어두운 틴트 유리, lamp → 두 줄 LED 발광(히어로는 별도 LED 스트립 메시 추가).

const MODEL_ROOT := "res://assets/models/tevy/"
const WHEEL_RADIUS := 0.355
const WHEEL_NAMES := ["wheel_FL", "wheel_FR", "wheel_RL", "wheel_RR"]

const CAR_SPEC := {
	"gv80": {"file": "suv.glb", "paint": Color(0.93, 0.945, 0.965), "hero": true},
	"hatchback": {"file": "hatchback.glb"},
	"sedan": {"file": "estate_car.glb"},
	"taxi": {"file": "city_taxi.glb"},
	"delivery": {"file": "delivery_van.glb"},
	"police": {"file": "police_car.glb"},
	"pickup": {"file": "pickup_truck.glb"},
}

## 충돌 판정 반폭 배수(차선 폭 대비) — sim.ts 와 동일: 트럭 0.62, 일반 0.48.
const TRUCK_KINDS := ["delivery", "pickup"]

static var _mat_cache: Dictionary = {}


static func model_path(kind: String) -> String:
	if CAR_SPEC.has(kind):
		return MODEL_ROOT + String(CAR_SPEC[kind]["file"])
	return ""


static func is_truck(kind: String) -> bool:
	return kind in TRUCK_KINDS


static func half_width_for(kind: String, lane_width: float) -> float:
	return lane_width * (0.62 if is_truck(kind) else 0.48)


## 차량 한 대를 Node3D 로 만든다. 원점은 차량 발밑 중앙, 앞은 -Z.
static func build_car(kind: String, with_shadow: bool = true, hero_lamps: bool = false) -> Node3D:
	var root := Node3D.new()
	root.name = "Car_%s" % kind
	var spec: Dictionary = CAR_SPEC.get(kind, CAR_SPEC["gv80"])
	var path := model_path(kind)
	var inst: Node3D = null
	if path != "" and ResourceLoader.exists(path):
		var res = load(path)
		if res is PackedScene:
			inst = (res as PackedScene).instantiate() as Node3D
	if inst == null:
		root.add_child(_placeholder_box(kind))
		return root
	inst.name = "Model"
	# tevy 모델 앞 = +Z → 게임 진행 방향(-Z)을 보도록 180° 회전
	inst.rotation_degrees = Vector3(0.0, 180.0, 0.0)
	root.add_child(inst)
	_apply_shadow(inst, with_shadow)
	_tune_materials(inst, kind, spec)
	var is_hero: bool = bool(spec.get("hero", false)) or hero_lamps
	_collect_wheels(root, kind, inst)
	if is_hero:
		_add_dual_led_lamps(root, kind)
		_add_headlight_spots(root)
	return root


static func _collect_wheels(root: Node3D, kind: String, inst: Node3D) -> void:
	var wheels: Array = []
	var bases: Array = []
	for nm in WHEEL_NAMES:
		var w := inst.find_child(nm, true, false) as Node3D
		if w != null:
			wheels.append(w)
			bases.append(w.basis)
	root.set_meta("wheels", wheels)
	root.set_meta("wheel_bases", bases)
	root.set_meta("car_kind", kind)


## 바퀴 회전(angle: 라디안). 모든 바퀴를 차체 가로축 기준으로 돌려 좌우 회전 방향을 맞춘다.
static func spin_wheels(root: Node3D, angle: float) -> void:
	if root == null:
		return
	var wheels: Array = root.get_meta("wheels", [])
	var bases: Array = root.get_meta("wheel_bases", [])
	var rot := Basis(Vector3.RIGHT, -angle)
	for i in wheels.size():
		var w = wheels[i]
		if is_instance_valid(w):
			(w as Node3D).basis = rot * (bases[i] as Basis)


static func _tune_materials(inst: Node3D, kind: String, spec: Dictionary) -> void:
	for mi in _mesh_instances(inst):
		var mesh: Mesh = mi.mesh
		if mesh == null:
			continue
		for s in mesh.get_surface_count():
			var mat = mesh.surface_get_material(s)
			if mat is BaseMaterial3D:
				var tuned := _tuned_material(kind, spec, mat as BaseMaterial3D)
				if tuned != null:
					mi.set_surface_override_material(s, tuned)


static func _tuned_material(kind: String, spec: Dictionary, mat: BaseMaterial3D) -> BaseMaterial3D:
	var raw_name := String(mat.resource_name)
	var key := raw_name.split(".")[0].replace("_body", "")
	var hero: bool = bool(spec.get("hero", false))
	var cache_key := "%s|%s|%s" % [kind, key, "hero" if hero else "std"]
	if _mat_cache.has(cache_key):
		return _mat_cache[cache_key]
	var m: BaseMaterial3D = null

	if key == "paint":
		m = mat.duplicate() as BaseMaterial3D
		if spec.has("paint"):
			m.albedo_color = spec["paint"]
			m.metallic = 0.35
			m.roughness = 0.14
			m.clearcoat_enabled = true
			m.clearcoat = 1.0
			m.clearcoat_roughness = 0.03
		else:
			m.albedo_color = Color(m.albedo_color.r, m.albedo_color.g, m.albedo_color.b, 1.0)
			m.metallic = maxf(m.metallic, 0.5)
			m.roughness = clampf(m.roughness, 0.12, 0.24)
			m.clearcoat_enabled = true
			m.clearcoat = 0.9
			m.clearcoat_roughness = 0.04
	elif key == "glass" or key.begins_with("glass_"):
		m = mat.duplicate() as BaseMaterial3D
		m.albedo_color = Color(0.016, 0.024, 0.038, 0.82)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.metallic = 0.25
		m.roughness = 0.04
		m.clearcoat_enabled = true
		m.clearcoat = 1.0
		m.clearcoat_roughness = 0.02
	elif key.begins_with("light_front"):
		m = mat.duplicate() as BaseMaterial3D
		m.albedo_color = Color(1.0, 1.0, 1.0)
		m.emission_enabled = true
		m.emission = Color(0.82, 0.92, 1.0)
		m.emission_energy_multiplier = 7.5 if hero else 3.5
		m.roughness = 0.08
	elif key.begins_with("light_rear") or key.begins_with("lamp_red"):
		m = mat.duplicate() as BaseMaterial3D
		m.albedo_color = Color(0.55, 0.04, 0.03)
		m.emission_enabled = true
		m.emission = Color(1.0, 0.07, 0.04)
		m.emission_energy_multiplier = 6.0 if hero else 3.2
		m.roughness = 0.1
	elif key == "rim_machined":
		m = mat.duplicate() as BaseMaterial3D
		m.metallic = 1.0
		m.roughness = 0.16
	elif key == "rim_paint":
		m = mat.duplicate() as BaseMaterial3D
		m.metallic = 0.95
		m.roughness = 0.24
	elif key == "screen":
		m = mat.duplicate() as BaseMaterial3D
		m.emission_enabled = true
		m.emission = Color(0.2, 0.62, 1.0)
		m.emission_energy_multiplier = 1.6
	elif key.begins_with("chrome"):
		m = mat.duplicate() as BaseMaterial3D
		m.metallic = 1.0
		m.roughness = 0.08
	elif key == "brake_disc":
		m = mat.duplicate() as BaseMaterial3D
		m.metallic = 0.9
		m.roughness = 0.42
	elif key == "roof_sign":
		m = mat.duplicate() as BaseMaterial3D
		m.emission_enabled = true
		m.emission = Color(1.0, 0.82, 0.3)
		m.emission_energy_multiplier = 2.2
	elif key == "tire":
		m = mat.duplicate() as BaseMaterial3D
		m.roughness = 0.9

	if m != null:
		_mat_cache[cache_key] = m
	return m


## 히어로 SUV 두 줄 LED 헤드램프(좌우 2줄 × 2라인) + 리어 풀폭 두 줄 LED 바.
## 모델 로컬(Z+ 앞)에서 루트(180° 회전) 로컬(Z- 앞)로 자리를 옮겨 배치한다.
static func _add_dual_led_lamps(root: Node3D, kind: String) -> void:
	var hw := 0.60
	if kind != "gv80":
		hw = 0.56
	var lamp_root := Node3D.new()
	lamp_root.name = "DualLED"
	root.add_child(lamp_root)

	var white := StandardMaterial3D.new()
	white.albedo_color = Color(1.0, 1.0, 1.0)
	white.emission_enabled = true
	white.emission = Color(0.86, 0.95, 1.0)
	white.emission_energy_multiplier = 9.0
	white.roughness = 0.05

	var red := StandardMaterial3D.new()
	red.albedo_color = Color(1.0, 0.12, 0.08)
	red.emission_enabled = true
	red.emission = Color(1.0, 0.06, 0.03)
	red.emission_energy_multiplier = 8.0
	red.roughness = 0.05

	# 프론트 — 좌우 각각 두 줄
	for sx in [-1.0, 1.0]:
		for y in [0.918, 0.950]:
			var b := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.40, 0.026, 0.05)
			b.mesh = bm
			b.material_override = white
			b.position = Vector3(sx * hw, float(y), -2.318)
			b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			lamp_root.add_child(b)
	# 리어 — 풀폭 두 줄 바 (기존 상단 스트립 y≈1.095 아래에 한 줄 더)
	for y in [1.043, 1.095]:
		var b2 := MeshInstance3D.new()
		var bm2 := BoxMesh.new()
		bm2.size = Vector3(1.72, 0.032, 0.035)
		b2.mesh = bm2
		b2.material_override = red
		b2.position = Vector3(0.0, float(y), 2.275)
		b2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lamp_root.add_child(b2)
	# 리어 코너 세로 스트립(두 줄 바 끝을 감싸는 짧은 수직 LED)
	for sx in [-1.0, 1.0]:
		var b3 := MeshInstance3D.new()
		var bm3 := BoxMesh.new()
		bm3.size = Vector3(0.035, 0.20, 0.035)
		b3.mesh = bm3
		b3.material_override = red
		b3.position = Vector3(sx * 0.86, 1.02, 2.27)
		b3.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lamp_root.add_child(b3)
	lamp_root.set_meta("led_strips", 8)


static func _add_headlight_spots(root: Node3D) -> void:
	for sx in [-1.0, 1.0]:
		var spot := SpotLight3D.new()
		spot.position = Vector3(sx * 0.62, 0.92, -2.32)
		spot.rotation_degrees = Vector3(-7.0, sx * 3.0, 0.0)
		spot.light_color = Color(0.86, 0.93, 1.0)
		spot.light_energy = 3.2
		spot.spot_range = 28.0
		spot.spot_angle = 30.0
		spot.spot_attenuation = 1.3
		spot.shadow_enabled = false
		root.add_child(spot)


static func _mesh_instances(node: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	if node is MeshInstance3D:
		out.append(node as MeshInstance3D)
	for c in node.get_children():
		out.append_array(_mesh_instances(c))
	return out


static func _apply_shadow(node: Node, enabled: bool) -> void:
	if node is GeometryInstance3D:
		(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if enabled else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child in node.get_children():
		_apply_shadow(child, enabled)


static func count_triangles(node: Node) -> int:
	var total := 0
	for mi in _mesh_instances(node):
		var mesh: Mesh = mi.mesh
		if mesh == null:
			continue
		for s in mesh.get_surface_count():
			var arrays: Array = mesh.surface_get_arrays(s)
			var verts = arrays[Mesh.ARRAY_VERTEX]
			var idx = arrays[Mesh.ARRAY_INDEX]
			if verts == null:
				continue
			if idx != null and idx.size() > 0:
				total += int(idx.size() / 3)
			else:
				total += int(verts.size() / 3)
	return total


static func _placeholder_box(kind: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(1.9, 1.6, 4.6 if is_truck(kind) else 4.2)
	mi.mesh = mesh
	mi.position = Vector3(0.0, 0.8, 0.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.92, 0.93, 0.95)
	mat.metallic = 0.4
	mat.roughness = 0.2
	mat.clearcoat_enabled = true
	mat.clearcoat = 1.0
	mi.material_override = mat
	return mi
