extends Node
## v1.0 구조 검수 — 트라이앵글 예산(≤80k) · 메쉬 구성 · 가드레일/도로 정렬 · UI 세이프에어리어 앵커.
## 실행: godot --headless --path . res://tools/verify_v1.tscn   → docs/verification-v1.json

const OUT_PATH := "res://docs/verification-v1.json"
const TRI_BUDGET := 80000


func _ready() -> void:
	var report := {"version": "1.0.0", "generated_at": Time.get_datetime_string_from_system()}
	var checks := {}

	# ---------- GV80
	var gv := Gv80Builder.build_full()
	var body_mesh: ArrayMesh = null
	var wheels := 0
	var nodes: Array = []
	for c in gv.get_children():
		nodes.append(String(c.name))
		if c is MeshInstance3D and String(c.name) == "Body":
			body_mesh = (c as MeshInstance3D).mesh as ArrayMesh
		if String(c.name).begins_with("Wheel"):
			wheels += 1
	var gv_tris: int = _mesh_tris(body_mesh)
	var gv_surfaces: int = body_mesh.get_surface_count() if body_mesh != null else 0
	var gv_aabb: AABB = body_mesh.get_aabb() if body_mesh != null else AABB()
	report["gv80"] = {
		"tris": gv_tris, "surfaces": gv_surfaces, "wheels": wheels, "nodes": nodes,
		"aabb_size": [snappedf(gv_aabb.size.x, 0.01), snappedf(gv_aabb.size.y, 0.01), snappedf(gv_aabb.size.z, 0.01)],
	}
	checks["gv80_quad_wheels"] = wheels == 4
	checks["gv80_grille_node"] = nodes.has("Grille")
	checks["gv80_lettering"] = nodes.has("GenesisLettering") and nodes.has("Gv80Badge")
	checks["gv80_lamp_glow"] = nodes.has("HeadGlowL") and nodes.has("HeadGlowR") and nodes.has("TailGlowC")
	checks["gv80_dims_ok"] = gv_aabb.size.z > 4.85 and gv_aabb.size.z < 5.2 and gv_aabb.size.x > 1.9 and gv_aabb.size.x < 2.45 and gv_aabb.size.y > 1.68 and gv_aabb.size.y < 1.95

	# ---------- 특수 차량 / 트래픽 / 아이템
	var meshes := {
		"tank": TrafficFactory.build_tank(), "sport": TrafficFactory.build_sport(), "coin": TrafficFactory.build_coin(),
		"fuel": TrafficFactory.build_fuel_can(), "rampTank": TrafficFactory.build_pickup("tank"), "rampSport": TrafficFactory.build_pickup("sport"),
		"rampFlat": TrafficFactory.build_ramp(false), "rampRoll": TrafficFactory.build_ramp(true),
	}
	for kind in ["car", "police", "van", "truck", "bus"]:
		meshes["traffic_" + kind] = TrafficFactory.build(kind, 0)
	var mesh_tris := {}
	for k in meshes.keys():
		mesh_tris[k] = _mesh_tris(meshes[k] as ArrayMesh)
	report["meshes"] = mesh_tris
	checks["traffic_kinds_5"] = mesh_tris["traffic_car"] > 100 and mesh_tris["traffic_truck"] > 100 and mesh_tris["traffic_bus"] > 100

	# ---------- 도로 타일
	var wb := WorldBuilder.new()
	add_child(wb)
	await get_tree().process_frame
	var tile: ArrayMesh = wb._build_tile_mesh(0.0)
	var surf_tris: Array = []
	for i in tile.get_surface_count():
		var arr: Array = tile.surface_get_arrays(i)
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		var t: int = (idx.size() if idx.size() > 0 else verts.size()) / 3
		var mat: Material = tile.surface_get_material(i)
		surf_tris.append({"surface": i, "tris": t, "shader": _shader_name(mat)})
	var tile_tris: int = _mesh_tris(tile)
	report["road_tile"] = {"tris": tile_tris, "length": Road.TILE_LEN, "count": Road.TILE_COUNT, "surfaces": surf_tris}
	checks["tile_9_surfaces"] = tile.get_surface_count() == 9
	checks["road_curved"] = absf(Road.curve_x(120.0)) > 0.5 and absf(Road.lift(120.0) - 1.0) < 1.2

	# ---------- 씬 예산 (가시 트라이앵글 추정: 타일 11장 + 소품 풀 전체 + 히어로 + 트래픽 8 + 아이템)
	var pool_tris: int = 0
	var pool_info: Array = []
	for p in wb._pools:
		var mm: MultiMesh = p["mm"]
		var mt: int = _mesh_tris(mm.mesh as ArrayMesh) if mm.mesh is ArrayMesh else 12
		pool_tris += mt * int(p["count"])
		pool_info.append({"count": int(p["count"]), "gap": float(p["gap"]), "tris_each": mt, "total": mt * int(p["count"])})
	report["scenery_pools"] = pool_info
	var traffic_max: int = 10
	var traffic_worst: int = mesh_tris["traffic_bus"] * 2 + mesh_tris["traffic_truck"] * 2 + mesh_tris["traffic_car"] * 6
	var gv80_total: int = gv_tris + _mesh_tris(Gv80Builder._cached_wheel) * 4
	var estimate: int = tile_tris * 11 + pool_tris + gv80_total + traffic_worst + mesh_tris["coin"] * 8 + mesh_tris["rampRoll"] * 2
	report["budget"] = {
		"tiles_visible_11": tile_tris * 11, "scenery_all_pools": pool_tris, "gv80_with_wheels": gv80_total,
		"traffic_worst_10": traffic_worst, "items": mesh_tris["coin"] * 8 + mesh_tris["rampRoll"] * 2, "estimate_total": estimate,
		"budget": TRI_BUDGET,
	}
	checks["tri_budget_le_80k"] = estimate <= TRI_BUDGET
	checks["lights_only_sun"] = _count_lights(wb) == 1
	checks["no_omni_lights"] = _count_omni(wb) == 0

	# ---------- 세이프에어리어 / UI 앵커
	var ui_probe := _probe_ui_sizes()
	report["ui_probe"] = ui_probe
	checks["three_resolutions"] = (ui_probe["cases"] as Array).size() == 3
	checks["ui_no_overflow"] = bool(ui_probe["all_ok"])

	# ---------- 밸런스 (docs/balance-v1.json)
	var bal_path := ProjectSettings.globalize_path("res://docs/balance-v1.json")
	if FileAccess.file_exists(bal_path):
		var f := FileAccess.open(bal_path, FileAccess.READ)
		var parsed: Variant = JSON.parse_string(f.get_as_text())
		if parsed is Dictionary:
			var bd: Dictionary = parsed
			report["balance_normal_B"] = bd.get("difficulties", {}).get("normal", {}).get("B", {})
			report["balance_checks"] = bd.get("checks_normal_B", {})
			checks["balance_all_pass"] = bool(bd.get("all_pass", false))
	else:
		checks["balance_all_pass"] = false

	report["checks"] = checks
	var all_ok: bool = true
	for k in checks.keys():
		all_ok = all_ok and bool(checks[k])
	report["all_ok"] = all_ok
	var out_abs: String = ProjectSettings.globalize_path(OUT_PATH)
	DirAccess.make_dir_recursive_absolute(out_abs.get_base_dir())
	var fo := FileAccess.open(out_abs, FileAccess.WRITE)
	if fo != null:
		fo.store_string(JSON.stringify(report, "  "))
	print("VERIFY checks: ", checks)
	print("VERIFY all_ok=", all_ok, " tris_estimate=", estimate)
	print("VERIFY saved -> ", out_abs)
	get_tree().quit(0 if all_ok else 1)


func _probe_ui_sizes() -> Dictionary:
	# 세 논리 해상도(앵커 레이아웃)에서 핵심 UI 가 화면 안에 들어오는지: 라벨/버튼 rect 검사
	var sizes := [Vector2(1280, 800), Vector2(1280, 1067), Vector2(720, 1600)]
	var out := {"all_ok": true, "cases": []}
	for sz in sizes:
		var sv := SubViewport.new()
		sv.size = Vector2i(int(sz.x), int(sz.y))
		sv.size_2d_override = Vector2i(int(sz.x), int(sz.y))
		add_child(sv)
		# 타이틀 화면은 3D 월드 없이 UI 검증이 어렵기 때문에 오버레이(설정) 크기 검사로 대표 검증
		var ov: Control = Overlays.build_settings(func() -> void: pass)
		sv.add_child(ov)
		var ok: bool = _rects_within(sv, Rect2(0, 0, sz.x, sz.y))
		out["cases"].append({"logical": [sz.x, sz.y], "ok": ok})
		out["all_ok"] = bool(out["all_ok"]) and ok
		sv.queue_free()
	return out


func _rects_within(node: Node, bounds: Rect2) -> bool:
	if node is Control:
		var c: Control = node
		if c.is_visible_in_tree() and c.size.x > 1 and c.size.y > 1 and c.get_global_rect().size.x < bounds.size.x * 1.4:
			var r: Rect2 = c.get_global_rect()
			if r.position.x < -2.0 or r.position.y < -2.0 or r.end.x > bounds.size.x + 2.0 or r.end.y > bounds.size.y + 2.0:
				if not (c is ScrollContainer or c.get_parent() is ScrollContainer):
					print("UI overflow: ", c.name, " rect=", r, " bounds=", bounds)
					return false
	for ch in node.get_children():
		if not _rects_within(ch, bounds):
			return false
	return true


func _mesh_tris(mesh: ArrayMesh) -> int:
	if mesh == null:
		return 0
	var total: int = 0
	for i in mesh.get_surface_count():
		var arr: Array = mesh.surface_get_arrays(i)
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx: Variant = arr[Mesh.ARRAY_INDEX]
		if idx != null and (idx as PackedInt32Array).size() > 0:
			total += (idx as PackedInt32Array).size() / 3
		else:
			total += verts.size() / 3
	return total


func _shader_name(mat: Material) -> String:
	if mat is ShaderMaterial:
		var sm: ShaderMaterial = mat
		if sm.shader != null:
			return sm.shader.resource_path.get_file()
		return "ShaderMaterial"
	if mat != null:
		return mat.get_class()
	return "null"


func _count_lights(node: Node) -> int:
	var n: int = 0
	for c in node.get_children():
		if c is Light3D:
			n += 1
		n += _count_lights(c)
	return n


func _count_omni(node: Node) -> int:
	var n: int = 0
	for c in node.get_children():
		if c is OmniLight3D or c is SpotLight3D:
			n += 1
		n += _count_omni(c)
	return n
