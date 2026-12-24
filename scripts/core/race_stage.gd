class_name RaceStage
extends Node3D
## 해안도로 무대 — 도로·보도·바다·가드레일·스카이라인·야자수·가로등·해안 소품.
## v0.2.0 (2026-12-25): Kenney 로우폴리 전면 폐기 → tevy.dev 고폴리 CC0 PBR 모델 + 절차 바다 셰이더.
##   - 왼쪽: 해변(모래·파라솔·인명구조대·등대) + 바다(파도 셰이더, 노을 반사)
##   - 오른쪽: 도시(타워·아파트·네온 노래방·빌보드·LED 세로간판)
##   - 가드레일: tevy guardrail-section LOD2(440 tris, 4m W빔) MultiMesh — 도로 진행 방향(-Z)과 정확히 평행, 도로 외측 ±7.695m.
##   - 모든 소품은 +Z 로 흐르고 WRAP_LIMIT 를 넘으면 WRAP_SPAN 만큼 뒤로 되돌아간다(도로 UV 스크롤과 동기).

const LANE_WIDTH := 2.45
const ROAD_HALF := 7.375
const ROAD_WIDTH := 15.5
const ROAD_LENGTH := 260.0
const ROAD_START_Z := 14.0
const DASH_SPACING := 8.0
const DASH_LENGTH := 2.6
const DASH_BOUNDARIES := [-3.675, -1.225, 1.225, 3.675]
const SIDEWALK_WIDTH := 2.4
const SAND_WIDTH := 26.0
const GUARD_X := ROAD_HALF + 0.32
const GUARD_STEP := 4.0
const WRAP_SPAN := ROAD_LENGTH + 20.0
const WRAP_LIMIT := ROAD_START_Z + 10.0
const MODEL_DIR := "res://assets/models/tevy/"
const TEX_DIR := "res://assets/textures/polyhaven/"

const _ROAD_TILE := 8.0
const _SIDEWALK_TILE := 4.0
const _SAND_TILE := 10.0
const _CITY_TILE := 6.0

var _scenery: Array[Dictionary] = []
var _rail_mm: MultiMeshInstance3D
var _rail_mesh: Mesh
var _rail_local_xf: Transform3D = Transform3D.IDENTITY
var _rail_slots: Array[Dictionary] = []
var _road_material: StandardMaterial3D
var _sidewalk_material: StandardMaterial3D
var _sand_material: StandardMaterial3D
var _city_material: StandardMaterial3D
var _dashes: MultiMeshInstance3D
var _rng := RandomNumberGenerator.new()
var _emissive_mats: Array[Dictionary] = []


func build(showcase: bool = false) -> void:
	_rng.seed = 20261225
	_build_ground()
	_build_markings()
	_build_guardrails()
	_build_street_lights()
	_build_skyline()
	_build_coast(showcase)
	_build_palms()
	_build_cones()
	_rail_mm_update()


## 스크롤(플레이어 주행 거리 total): 도로 UV·차선·소품·가드레일을 +Z 로 흘린다.
func scroll(total: float) -> void:
	if _road_material != null:
		_road_material.uv1_offset = Vector3(0.0, fposmod(total / _ROAD_TILE, 1.0), 0.0)
	if _sidewalk_material != null:
		_sidewalk_material.uv1_offset = Vector3(0.0, fposmod(total / _SIDEWALK_TILE, 1.0), 0.0)
	if _sand_material != null:
		_sand_material.uv1_offset = Vector3(0.0, fposmod(total / _SAND_TILE, 1.0), 0.0)
	if _city_material != null:
		_city_material.uv1_offset = Vector3(0.0, fposmod(total / _CITY_TILE, 1.0), 0.0)
	if _dashes != null:
		_dashes.position.z = fposmod(total, DASH_SPACING)
	for entry in _scenery:
		var z: float = float(entry["z"]) + total
		if z > WRAP_LIMIT:
			z -= WRAP_SPAN
		entry["z"] = z
		var node: Node3D = entry["node"]
		if is_instance_valid(node):
			node.position.z = z
	for slot in _rail_slots:
		var rz: float = float(slot["z"]) + total
		if rz > WRAP_LIMIT:
			rz -= WRAP_SPAN
		slot["z"] = rz
	_rail_mm_update()


## 콤보 단계(노을·야경)에 맞춰 발광 재질(건물 창문·간판·가로등 렌즈)을 밝힌다.
func set_emissive_boost(mult: float) -> void:
	for item in _emissive_mats:
		var mat: BaseMaterial3D = item["mat"]
		if is_instance_valid(mat):
			mat.emission_energy_multiplier = float(item["base"]) * mult


func scenery_count() -> int:
	return _scenery.size() + _rail_slots.size()


## 가드레일 회전·정렬 검증용(검수 스크립트에서 사용). 각 면의 AABB 와 도로 방향 정렬도를 돌려준다.
func verify_guardrails() -> Dictionary:
	var out := {"slots": _rail_slots.size(), "ok": true, "bad": [], "sample": {}}
	if _rail_mesh == null:
		out["ok"] = false
		return out
	var mesh_aabb := _rail_mesh.get_aabb()
	for i in _rail_slots.size():
		var slot: Dictionary = _rail_slots[i]
		var slot_xf: Transform3D = slot["xf"]
		var xf := Transform3D(slot_xf.basis, Vector3(slot_xf.origin.x, 0.0, float(slot["z"]))) * _rail_local_xf
		var world_aabb: AABB = xf * mesh_aabb
		var side := signf(float(slot["x"]))
		var traffic_dir: Vector3 = xf.basis.z.normalized()
		var to_road := Vector3(-side, 0.0, 0.0)
		var facing: float = traffic_dir.dot(to_road)
		var long_ratio: float = world_aabb.size.z / maxf(world_aabb.size.x, 0.0001)
		var ok := long_ratio > 12.0 and facing > 0.9 and absf(world_aabb.size.z - 4.32) < 0.25 and absf(world_aabb.size.x - 0.281) < 0.08
		if not ok:
			out["ok"] = false
			if (out["bad"] as Array).size() < 5:
				(out["bad"] as Array).append({"i": i, "x": slot["x"], "z": slot["z"], "size": [world_aabb.size.x, world_aabb.size.y, world_aabb.size.z], "facing": facing})
		if i == 0 or i == _rail_slots.size() - 1:
			(out["sample"])[str(i)] = {
				"x": float(slot["x"]),
				"z": float(slot["z"]),
				"aabb_pos": [world_aabb.position.x, world_aabb.position.y, world_aabb.position.z],
				"aabb_size": [world_aabb.size.x, world_aabb.size.y, world_aabb.size.z],
				"traffic_normal": [traffic_dir.x, traffic_dir.y, traffic_dir.z],
				"facing_dot": facing,
			}
	return out


# ------------------------------------------------------------------ build

func _build_ground() -> void:
	# 도로 — 깊은 아스팔트(Poly Haven asphalt_02 1K PBR + 어둡게 틴트)
	_road_material = _make_pbr_material("asphalt_02", ROAD_WIDTH / _ROAD_TILE, ROAD_LENGTH / _ROAD_TILE, Color(0.36, 0.38, 0.43))
	var road := _make_plane(Vector2(ROAD_WIDTH, ROAD_LENGTH), _road_material)
	road.position = Vector3(0.0, 0.0, ROAD_START_Z - ROAD_LENGTH * 0.5)
	add_child(road)

	# 보도 — 양쪽
	_sidewalk_material = _make_pbr_material("precast_stone_paving", SIDEWALK_WIDTH / _SIDEWALK_TILE, ROAD_LENGTH / _SIDEWALK_TILE, Color(0.62, 0.64, 0.68))
	for side in [-1.0, 1.0]:
		var walk := _make_plane(Vector2(SIDEWALK_WIDTH, ROAD_LENGTH), _sidewalk_material)
		walk.position = Vector3(side * (ROAD_HALF + SIDEWALK_WIDTH * 0.5), 0.14, ROAD_START_Z - ROAD_LENGTH * 0.5)
		add_child(walk)
		# 보도 연석(도로 쪽 단차) — 얇은 상자
		var kerb := MeshInstance3D.new()
		var km := BoxMesh.new()
		km.size = Vector3(0.22, 0.16, ROAD_LENGTH)
		kerb.mesh = km
		var kmat := StandardMaterial3D.new()
		kmat.albedo_color = Color(0.62, 0.64, 0.68)
		kmat.roughness = 0.7
		kerb.material_override = kmat
		kerb.position = Vector3(side * (ROAD_HALF + 0.08), 0.07, ROAD_START_Z - ROAD_LENGTH * 0.5)
		kerb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(kerb)

	# 왼쪽: 모래 해변
	_sand_material = _make_pbr_material("coast_sand_01", SAND_WIDTH / _SAND_TILE, ROAD_LENGTH / _SAND_TILE, Color(0.7, 0.64, 0.56))
	var sand := _make_plane(Vector2(SAND_WIDTH, ROAD_LENGTH), _sand_material)
	sand.position = Vector3(-(ROAD_HALF + SIDEWALK_WIDTH + SAND_WIDTH * 0.5), -0.06, ROAD_START_Z - ROAD_LENGTH * 0.5)
	add_child(sand)

	# 왼쪽: 바다(파도 셰이더)
	var sea_x := -(ROAD_HALF + SIDEWALK_WIDTH + SAND_WIDTH)
	var sea_mat := ShaderMaterial.new()
	sea_mat.shader = load("res://shaders/ocean.gdshader")
	var sea := _make_plane(Vector2(520.0, 900.0), sea_mat)
	sea.position = Vector3(sea_x - 260.0, -0.55, ROAD_START_Z - ROAD_LENGTH * 0.5 - 120.0)
	add_child(sea)
	# 파도 치는 완만한 물가(모래에서 바다로 이어지는 얕은 물)
	var foam := _make_plane(Vector2(4.0, ROAD_LENGTH + 100.0), sea_mat)
	foam.position = Vector3(sea_x - 1.6, -0.42, ROAD_START_Z - ROAD_LENGTH * 0.5 - 20.0)
	add_child(foam)

	# 오른쪽: 도시 바닥(콘크리트)
	_city_material = _make_pbr_material("concrete_floor_worn_001", 100.0 / _CITY_TILE, ROAD_LENGTH / _CITY_TILE, Color(0.3, 0.32, 0.38))
	var city := _make_plane(Vector2(100.0, ROAD_LENGTH + 60.0), _city_material)
	city.position = Vector3(ROAD_HALF + SIDEWALK_WIDTH + 50.0, -0.04, ROAD_START_Z - ROAD_LENGTH * 0.5 - 10.0)
	add_child(city)

	# 수평선 아래 원거리 바닥
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color(0.02, 0.07, 0.14)
	floor_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var ground := _make_plane(Vector2(1600.0, 1600.0), floor_mat)
	ground.position = Vector3(0.0, -1.1, -200.0)
	add_child(ground)


func _build_markings() -> void:
	# 차선 점선 (4개 경계)
	var quad := PlaneMesh.new()
	quad.size = Vector2(0.15, DASH_LENGTH)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = quad
	var per_lane := int(ceil(ROAD_LENGTH / DASH_SPACING))
	mm.instance_count = DASH_BOUNDARIES.size() * per_lane
	var idx := 0
	for bx in DASH_BOUNDARIES:
		for i in per_lane:
			var t := Transform3D(Basis.IDENTITY, Vector3(float(bx), 0.02, ROAD_START_Z - float(i) * DASH_SPACING))
			mm.set_instance_transform(idx, t)
			idx += 1
	_dashes = MultiMeshInstance3D.new()
	_dashes.multimesh = mm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.95, 0.96, 0.98)
	mat.emission_enabled = true
	mat.emission = Color(0.9, 0.92, 1.0)
	mat.emission_energy_multiplier = 0.25
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_dashes.material_override = mat
	_dashes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_dashes)

	# 도로 가장자리 실선 + 중앙 가이드라인
	var line_mat := StandardMaterial3D.new()
	line_mat.albedo_color = Color(0.92, 0.93, 0.96)
	line_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for lx in [-(ROAD_HALF - 0.38), ROAD_HALF - 0.38]:
		var line := _make_plane(Vector2(0.18, ROAD_LENGTH), line_mat)
		line.position = Vector3(float(lx), 0.021, ROAD_START_Z - ROAD_LENGTH * 0.5)
		add_child(line)


func _build_guardrails() -> void:
	# tevy guardrail-section LOD1 (1,330 tris, 4.0m W빔 + 시그마 포스트 2개) — MultiMesh 1 드로우콜
	var extracted := _extract_first_mesh(MODEL_DIR + "guardrail_section.glb")
	if extracted.is_empty():
		push_warning("RaceStage: guardrail_section.glb 없음")
		return
	_rail_mesh = extracted["mesh"]
	_rail_local_xf = extracted["xf"]
	var per_side := int(ceil(WRAP_SPAN / GUARD_STEP))
	for side in [-1.0, 1.0]:
		# 모델: +X 로 4.0m 진행, 교통면(볼트·W빔 앞면)은 로컬 +Z.
		# 왼쪽(side<0): +Z → +X(도로 쪽) 이 되도록 yaw=+90°, 로컬 +X → 월드 -Z.
		# 오른쪽(side>0): +Z → -X(도로 쪽) 이 되도록 yaw=-90°, 로컬 +X → 월드 +Z.
		var yaw := PI * 0.5 if side < 0.0 else -PI * 0.5
		var rot_basis := Basis(Vector3.UP, yaw)
		for i in per_side:
			var z := ROAD_START_Z - float(i) * GUARD_STEP if side < 0.0 else ROAD_START_Z - GUARD_STEP - float(i) * GUARD_STEP
			var xf := Transform3D(rot_basis, Vector3(side * GUARD_X, 0.0, z))
			_rail_slots.append({"x": side * GUARD_X, "z": z, "xf": xf})
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _rail_mesh
	mm.instance_count = _rail_slots.size()
	_rail_mm = MultiMeshInstance3D.new()
	_rail_mm.name = "GuardrailMultiMesh"
	_rail_mm.multimesh = mm
	_rail_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_rail_mm)
	_track_emissive_from_mesh(_rail_mesh, 1.0)


func _rail_mm_update() -> void:
	if _rail_mm == null:
		return
	var mm := _rail_mm.multimesh
	for i in _rail_slots.size():
		var slot: Dictionary = _rail_slots[i]
		var xf: Transform3D = slot["xf"]
		var pos := Vector3(xf.origin.x, 0.0, float(slot["z"]))
		mm.set_instance_transform(i, Transform3D(xf.basis, pos) * _rail_local_xf)


func _build_street_lights() -> void:
	var light_scene := _instantiate_scene(MODEL_DIR + "highway_street_light.glb")
	if light_scene == null:
		return
	var shadow_on := false
	for side in [-1.0, 1.0]:
		var z := -6.0 + (22.0 if side > 0.0 else 0.0)
		while z > -ROAD_LENGTH:
			var lamp: Node3D = light_scene.duplicate() as Node3D
			add_child(lamp)
			lamp.position = Vector3(side * (ROAD_HALF + SIDEWALK_WIDTH - 0.5), 0.0, z)
			lamp.rotation_degrees = Vector3(0.0, 0.0 if side < 0.0 else 180.0, 0.0)
			_apply_shadow(lamp, shadow_on)
			_track_emissive_tree(lamp, 1.0)
			# 가로등 아래 은은한 점광(노을·야경에 도로를 물들인다)
			var omni := OmniLight3D.new()
			omni.position = Vector3(0.0, 11.6, 0.0)
			omni.light_color = Color(1.0, 0.82, 0.58)
			omni.light_energy = 1.4
			omni.omni_range = 22.0
			omni.omni_attenuation = 1.4
			omni.shadow_enabled = false
			lamp.add_child(omni)
			_register_scenery(lamp, z)
			z -= 44.0
	light_scene.queue_free()


func _build_skyline() -> void:
	# tevy 고폴리 PBR 건물(CC0). 오른쪽(x+) 도시 스카이라인 + 먼 줄(row) 두 겹.
	# [model, x, z, yaw_deg, scale]
	var near_rows := [
		["office_tower_near.glb", 40.0, 2.0, 90.0, 0.95],
		["korean_apartment_tower.glb", 34.0, -36.0, 90.0, 0.95],
		["apartment_block.glb", 31.0, -74.0, 0.0, 1.0],
		["office_tower.glb", 42.0, -110.0, 90.0, 1.1],
		["korean_apartment_tower.glb", 36.0, -148.0, 90.0, 1.05],
		["office_tower.glb", 40.0, -186.0, 90.0, 0.9],
		["korean_apartment_tower.glb", 35.0, -222.0, 90.0, 1.0],
		["apartment_block.glb", 30.0, -252.0, 0.0, 0.95],
		# 2열(원경 스카이라인)
		["office_tower.glb", 78.0, -20.0, 90.0, 1.25],
		["korean_apartment_tower.glb", 74.0, -74.0, 90.0, 1.2],
		["office_tower.glb", 80.0, -140.0, 90.0, 1.3],
		["korean_apartment_tower.glb", 74.0, -196.0, 90.0, 1.15],
		["office_tower.glb", 78.0, -246.0, 90.0, 1.15],
	]
	for row in near_rows:
		var b := _instantiate_scene(MODEL_DIR + String(row[0]))
		if b == null:
			continue
		add_child(b)
		b.position = Vector3(float(row[1]), 0.0, float(row[2]))
		b.rotation_degrees = Vector3(0.0, float(row[3]), 0.0)
		var s := float(row[4])
		b.scale = Vector3(s, s, s)
		_apply_shadow(b, false)
		_track_emissive_tree(b, 1.0)
		_register_scenery(b, float(row[2]))

	# 네온 노래방(발광 간판·LED 프레임) — 도로 가까이 두 채
	for spec in [[18.5, -18.0, -90.0, 1.1], [19.5, -168.0, -90.0, 1.15]]:
		var k := _instantiate_scene(MODEL_DIR + "karaoke_building.glb")
		if k == null:
			continue
		add_child(k)
		k.position = Vector3(float(spec[0]), 0.0, float(spec[1]))
		k.rotation_degrees = Vector3(0.0, float(spec[2]), 0.0)
		k.scale = Vector3.ONE * float(spec[3])
		_apply_shadow(k, false)
		_track_emissive_tree(k, 1.0)
		_register_scenery(k, float(spec[1]))

	# LED 세로 간판(발광) — 노래방 옆
	for spec in [[13.6, -8.0, 0.0], [14.2, -158.0, 0.0], [15.0, -92.0, 0.0]]:
		var sg := _instantiate_scene(MODEL_DIR + "vertical_sign_tower_led.glb")
		if sg == null:
			continue
		add_child(sg)
		sg.position = Vector3(float(spec[0]), 5.2, float(spec[1]))
		sg.rotation_degrees = Vector3(0.0, float(spec[2]), 0.0)
		sg.scale = Vector3.ONE * 1.25
		_track_emissive_tree(sg, 1.0)
		_register_scenery(sg, float(spec[1]))

	# 하이웨이 빌보드(발광 floodlight 포함)
	var bb := _instantiate_scene(MODEL_DIR + "billboard_tower.glb")
	if bb != null:
		add_child(bb)
		bb.position = Vector3(21.0, 0.0, -56.0)
		bb.rotation_degrees = Vector3(0.0, 90.0, 0.0)
		bb.scale = Vector3.ONE * 0.85
		_track_emissive_tree(bb, 1.0)
		_register_scenery(bb, -56.0)


func _build_coast(_showcase: bool) -> void:
	# 왼쪽 해변: 파라솔·인명구조대·등대
	for spec in [[-15.5, -12.0, 1.0], [-19.0, -84.0, 1.0], [-16.0, -150.0, 1.0]]:
		var u := _instantiate_scene(MODEL_DIR + "beach_umbrella.glb")
		if u != null:
			add_child(u)
			u.position = Vector3(float(spec[0]), -0.05, float(spec[1]))
			u.rotation_degrees = Vector3(0.0, _rng.randf_range(0.0, 360.0), 0.0)
			u.scale = Vector3.ONE * float(spec[2])
			_register_scenery(u, float(spec[1]))
	for spec in [[-24.0, -48.0, 0.0], [-26.0, -190.0, 20.0]]:
		var lg := _instantiate_scene(MODEL_DIR + "lifeguard_tower.glb")
		if lg != null:
			add_child(lg)
			lg.position = Vector3(float(spec[0]), -0.05, float(spec[1]))
			lg.rotation_degrees = Vector3(0.0, 90.0 + float(spec[2]), 0.0)
			_register_scenery(lg, float(spec[1]))
	var lh := _instantiate_scene(MODEL_DIR + "lighthouse.glb")
	if lh != null:
		add_child(lh)
		lh.position = Vector3(-52.0, -0.4, -136.0)
		lh.rotation_degrees = Vector3(0.0, 25.0, 0.0)
		lh.scale = Vector3.ONE * 1.15
		_track_emissive_tree(lh, 1.0)
		_register_scenery(lh, -136.0)


func _build_palms() -> void:
	# mint.gg CC0 야자수(경량화 3.7k tris) — 양쪽 보도 밖. 1.9m 원본 → 3.4~4.6배 스케일.
	var models := ["palm_tree.glb", "coconut_palm_tree.glb"]
	var idx := 0
	for side in [-1.0, 1.0]:
		var z := 4.0 - (10.0 if side > 0.0 else 0.0)
		while z > -ROAD_LENGTH:
			var path := MODEL_DIR + String(models[(idx + (0 if side < 0.0 else 1)) % models.size()])
			var p := _instantiate_scene(path)
			if p != null:
				add_child(p)
				var sc := _rng.randf_range(3.5, 4.7)
				p.scale = Vector3(sc, sc, sc)
				p.rotation_degrees = Vector3(0.0, _rng.randf_range(0.0, 360.0), 0.0)
				var px: float = float(side) * (ROAD_HALF + SIDEWALK_WIDTH + _rng.randf_range(1.2, 4.5))
				p.position = Vector3(px, -0.02, z)
				_apply_shadow(p, false)
				_register_scenery(p, z)
			z -= 44.0
			idx += 1


func _build_cones() -> void:
	for spec in [[8.15, -26.0], [8.25, -30.0], [8.2, -98.0], [8.3, -102.0], [-8.2, -66.0]]:
		var c := _instantiate_scene(MODEL_DIR + "traffic_cone.glb")
		if c != null:
			add_child(c)
			c.position = Vector3(float(spec[0]), 0.14, float(spec[1]))
			_register_scenery(c, float(spec[1]))


# ------------------------------------------------------------------ helpers

func _register_scenery(node: Node3D, z: float) -> void:
	node.position.z = z
	_scenery.append({"node": node, "z": z})


func _make_plane(size: Vector2, material: Material) -> MeshInstance3D:
	var mesh := PlaneMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _make_pbr_material(base_name: String, tile_x: float, tile_y: float, tint: Color = Color.WHITE) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.albedo_texture = _load_texture(TEX_DIR + base_name + "_diffuse_1k.jpg")
	mat.normal_enabled = true
	mat.normal_texture = _load_texture(TEX_DIR + base_name + "_nor_gl_1k.jpg")
	mat.normal_scale = 1.0
	var arm := _load_texture(TEX_DIR + base_name + "_arm_1k.jpg")
	if arm != null:
		mat.ao_enabled = true
		mat.ao_texture = arm
		mat.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
		mat.roughness_texture = arm
		mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		mat.roughness = 1.0
	mat.uv1_scale = Vector3(tile_x, tile_y, 1.0)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return mat


func _load_texture(path: String) -> Texture2D:
	if not ResourceLoader.exists(path):
		return null
	var res = load(path)
	if res is Texture2D:
		return res
	return null


func _instantiate_scene(path: String) -> Node3D:
	if not ResourceLoader.exists(path):
		return null
	var res = load(path)
	if res is PackedScene:
		return (res as PackedScene).instantiate() as Node3D
	return null


## 씬에서 첫 MeshInstance3D 의 메시와 루트 기준 누적 변환을 꺼낸다(MultiMesh 용).
func _extract_first_mesh(path: String) -> Dictionary:
	var root := _instantiate_scene(path)
	if root == null:
		return {}
	var result := {}
	_find_first_mesh(root, Transform3D.IDENTITY, result)
	root.free()
	return result


func _find_first_mesh(node: Node, xf: Transform3D, result: Dictionary) -> void:
	if not result.is_empty():
		return
	var x := xf
	if node is Node3D:
		x = xf * (node as Node3D).transform
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		result["mesh"] = (node as MeshInstance3D).mesh
		result["xf"] = x
		return
	for c in node.get_children():
		_find_first_mesh(c, x, result)


func _apply_shadow(node: Node, enabled: bool) -> void:
	if node is GeometryInstance3D:
		(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if enabled else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in node.get_children():
		_apply_shadow(c, enabled)


func _track_emissive_tree(node: Node, boost: float) -> void:
	if node is MeshInstance3D:
		_track_emissive_from_mesh((node as MeshInstance3D).mesh, boost)
	for c in node.get_children():
		_track_emissive_tree(c, boost)


func _track_emissive_from_mesh(mesh: Mesh, boost: float) -> void:
	if mesh == null:
		return
	for s in mesh.get_surface_count():
		var mat = mesh.surface_get_material(s)
		if mat is BaseMaterial3D:
			var b: BaseMaterial3D = mat
			if b.emission_enabled:
				_track_mat(b, boost)


func _track_mat(mat: BaseMaterial3D, boost: float) -> void:
	for item in _emissive_mats:
		if item["mat"] == mat:
			return
	_emissive_mats.append({"mat": mat, "base": mat.emission_energy_multiplier * boost})
