extends SceneTree
## v0.2.0 고폴리 PBR 검수 스크립트 (헤드리스).
## 실행: godot --headless --path . --script res://tools/verify_v020.gd
## 산출: docs/verification-v0.2.0.json — 모델별 트라이앵글·바운딩박스, 가드레일 회전/정렬 검증,
##       무대 총 트라이앵글, UI·폰트·BGM 자산 존재 확인.

const TEVY_DIR := "res://assets/models/tevy/"


func _initialize() -> void:
	var report := {
		"version": "0.2.0-highpoly-pbr",
		"date": "2026-12-25",
		"models": {},
		"cars": {},
		"stage": {},
		"assets": {},
		"checks": {},
	}
	_scan_models(report)
	_check_cars(report)
	_check_stage(report)
	_check_assets(report)
	_check_source(report)
	var file := FileAccess.open("res://docs/verification-v0.2.0.json", FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(report, "  "))
		file.close()
	print("VERIFY_REPORT_BEGIN")
	print(JSON.stringify(report, "  "))
	print("VERIFY_REPORT_END")
	quit(0)


func _scan_models(report: Dictionary) -> void:
	var dir := DirAccess.open(TEVY_DIR)
	if dir == null:
		return
	var files := []
	for f in dir.get_files():
		if f.ends_with(".glb"):
			files.append(f)
	files.sort()
	for f in files:
		var path: String = TEVY_DIR + String(f)
		var ps = load(path)
		if not (ps is PackedScene):
			continue
		var inst: Node3D = (ps as PackedScene).instantiate()
		var acc := {"tris": 0, "surfaces": 0, "materials": {}, "aabb": AABB(), "first": true}
		_walk(inst, Transform3D.IDENTITY, acc)
		report["models"][f] = {
			"tris": acc["tris"],
			"surfaces": acc["surfaces"],
			"materials": (acc["materials"] as Dictionary).size(),
			"size": [snappedf((acc["aabb"] as AABB).size.x, 0.01), snappedf((acc["aabb"] as AABB).size.y, 0.01), snappedf((acc["aabb"] as AABB).size.z, 0.01)],
			"bytes": _file_size("res://assets/models/tevy/" + f),
		}
		inst.free()


func _check_cars(report: Dictionary) -> void:
	for kind in VehicleFactory.CAR_SPEC.keys():
		var car := VehicleFactory.build_car(String(kind), true, String(kind) == "gv80")
		var tris := VehicleFactory.count_triangles(car)
		var acc := {"tris": 0, "surfaces": 0, "materials": {}, "aabb": AABB(), "first": true}
		_walk(car, Transform3D.IDENTITY, acc)
		var wheels: Array = car.get_meta("wheels", [])
		var leds := 0
		var led_node := car.find_child("DualLED", true, false)
		if led_node != null:
			for c in led_node.get_children():
				if c is MeshInstance3D:
					leds += 1
		var spots := 0
		for c in car.get_children():
			if c is SpotLight3D:
				spots += 1
		report["cars"][kind] = {
			"tris_total": tris,
			"tris_model_only": acc["tris"],
			"wheels": wheels.size(),
			"led_strips": leds,
			"headlight_spots": spots,
			"materials": (acc["materials"] as Dictionary).size(),
			"size": [snappedf((acc["aabb"] as AABB).size.x, 0.01), snappedf((acc["aabb"] as AABB).size.y, 0.01), snappedf((acc["aabb"] as AABB).size.z, 0.01)],
			"front_faces_minus_z": _front_dir(car),
		}
		car.free()


func _check_stage(report: Dictionary) -> void:
	var stage := RaceStage.new()
	root.add_child(stage)
	stage.build(true)
	stage.set_emissive_boost(1.6)
	var guard := stage.verify_guardrails()
	var acc := {"tris": 0, "surfaces": 0, "materials": {}, "aabb": AABB(), "first": true}
	_walk(stage, Transform3D.IDENTITY, acc)
	# MultiMesh 인스턴스 트라이앵글 포함
	var mm_tris := 0
	var mm_instances := 0
	for c in stage.get_children():
		if c is MultiMeshInstance3D and (c as MultiMeshInstance3D).multimesh != null:
			var mm := (c as MultiMeshInstance3D).multimesh
			mm_instances += mm.instance_count
			var mesh: Mesh = mm.mesh
			var per := 0
			for s in mesh.get_surface_count():
				var arr: Array = mesh.surface_get_arrays(s)
				var idx = arr[Mesh.ARRAY_INDEX]
				per += int(idx.size() / 3) if (idx != null and idx.size() > 0) else int(arr[Mesh.ARRAY_VERTEX].size() / 3)
			mm_tris += per * mm.instance_count
	report["stage"] = {
		"guardrail": guard,
		"guardrail_multimesh_instances": mm_instances,
		"guardrail_multimesh_tris": mm_tris,
		"scenery_nodes": stage.scenery_count(),
		"static_tris": acc["tris"],
		"static_surfaces": acc["surfaces"],
		"stage_total_tris_with_guardrail": int(acc["tris"]) + mm_tris,
		"emissive_materials_tracked": stage._emissive_mats.size(),
	}
	stage.queue_free()


func _check_assets(report: Dictionary) -> void:
	var ui := ["btn-left.png", "btn-right.png", "btn-turbo.png", "btn-jump.png", "btn-cannon.png", "btn-settings.png", "btn-pause.png", "btn-sound.png", "btn-mute.png", "icon-coin.png", "icon-fuel.png", "btn-go.png", "btn-blue.png", "panel-glass.png", "panel-light.png"]
	var ui_ok := 0
	for n in ui:
		if ResourceLoader.exists("res://assets/ui/" + String(n)):
			ui_ok += 1
	var fonts := ["Jua-Regular.ttf", "NanumGothic-Bold.ttf", "NanumGothic-Regular.ttf"]
	var fonts_ok := 0
	for n in fonts:
		if ResourceLoader.exists("res://assets/fonts/" + String(n)):
			fonts_ok += 1
	var bgm := ["bgm-race.mp3", "bgm-fever.mp3"]
	var bgm_ok := 0
	var bgm_bytes := 0
	for n in bgm:
		var p: String = "res://assets/audio/bgm/" + String(n)
		if ResourceLoader.exists(p):
			bgm_ok += 1
			bgm_bytes += _file_size(p)
	var voices := 0
	for d in ["res://assets/audio/voice/", "res://assets/audio/combo/"]:
		var da := DirAccess.open(d)
		if da != null:
			for f in da.get_files():
				if f.ends_with(".mp3"):
					voices += 1
	report["assets"] = {
		"ui_assets_expected": ui.size(),
		"ui_assets_present": ui_ok,
		"fonts_present": fonts_ok,
		"bgm_present": bgm_ok,
		"bgm_bytes": bgm_bytes,
		"voice_mp3_count": voices,
		"knney_lowpoly_remaining": _count_kenney(),
	}


func _check_source(report: Dictionary) -> void:
	var rw := _read("res://scripts/core/race_world.gd")
	var ct := _read("res://scripts/ui/title_screen.gd")
	var ab := _read("res://scripts/audio/audio_bus_manager.gd")
	var hud := _read("res://scripts/ui/hud.gd")
	var tw := _read("res://scripts/ui/title_screen.gd")
	report["checks"] = {
		"race_aces_tonemap": rw.contains("TONE_MAPPER_ACES"),
		"title_aces_tonemap": ct.contains("TONE_MAPPER_ACES"),
		"race_glow": rw.contains("glow_enabled = true"),
		"title_glow": ct.contains("glow_enabled = true"),
		"race_exposure_1_0": rw.contains("tonemap_exposure = 1.0"),
		"title_exposure": ct.contains("tonemap_exposure"),
		"bgm_loop": ab.contains("loop = true"),
		"bgm_fever_crossfade": ab.contains("func set_fever") and ab.contains("BGM_FEVER_PATH"),
		"title_no_dev_footer": not tw.contains("Godot 4") and not tw.contains("무료 오픈소스"),
		"hud_custom_icon_buttons": hud.contains("btn-turbo.png") and hud.contains("btn-left.png") and hud.contains("btn-jump.png") and hud.contains("btn-right.png"),
		"hud_segment_fuel": hud.contains("make_segment_bar(12"),
		"hud_tilted_speedo": hud.contains("rotation_degrees = -6.0"),
		"hero_dual_led": _read("res://scripts/vehicle/vehicle_factory.gd").contains("_add_dual_led_lamps"),
		"hero_pearl_clearcoat": _read("res://scripts/vehicle/vehicle_factory.gd").contains("clearcoat = 1.0"),
		"guardrail_multimesh": _read("res://scripts/core/race_stage.gd").contains("GuardrailMultiMesh"),
		"no_kenney_refs": not (_read("res://scripts/core/race_stage.gd").contains("kenney") or _read("res://scripts/vehicle/vehicle_factory.gd").contains("kenney")),
	}


func _count_kenney() -> int:
	var n := 0
	for d in ["res://assets/models/kenney_car_kit", "res://assets/models/kenney_city_commercial", "res://assets/models/kenney_city_roads", "res://assets/models/kenney_city_suburban", "res://assets/models/kenney_nature_kit", "res://assets/models/kenney_racing_kit"]:
		if DirAccess.dir_exists_absolute(d):
			n += 1
	return n


func _front_dir(car: Node3D) -> Array:
	# LED 스트립 위치로 앞 방향 확인(-Z 에 헤드램프, +Z 에 리어 LED)
	var led := car.find_child("DualLED", true, false)
	if led == null:
		return []
	var front_z := 0.0
	var rear_z := 0.0
	for c in led.get_children():
		if c is MeshInstance3D:
			var z: float = (c as MeshInstance3D).position.z
			front_z = minf(front_z, z)
			rear_z = maxf(rear_z, z)
	return [snappedf(front_z, 0.001), snappedf(rear_z, 0.001)]


func _walk(n: Node, xf: Transform3D, acc: Dictionary) -> void:
	var x := xf
	if n is Node3D:
		x = xf * (n as Node3D).transform
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		var m: Mesh = mi.mesh
		if m != null:
			for s in m.get_surface_count():
				acc["surfaces"] += 1
				var arr: Array = m.surface_get_arrays(s)
				var verts = arr[Mesh.ARRAY_VERTEX]
				var idx = arr[Mesh.ARRAY_INDEX]
				if verts != null:
					acc["tris"] += int(idx.size() / 3) if (idx != null and idx.size() > 0) else int(verts.size() / 3)
				var mat = m.surface_get_material(s)
				if mat != null:
					var nm := String(mat.resource_name)
					if nm == "":
						nm = mat.get_class()
					acc["materials"][nm] = true
			var box: AABB = x * m.get_aabb()
			if acc["first"]:
				acc["aabb"] = box
				acc["first"] = false
			else:
				acc["aabb"] = (acc["aabb"] as AABB).merge(box)
	for c in n.get_children():
		_walk(c, x, acc)


func _file_size(path: String) -> int:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return 0
	var n := f.get_length()
	f.close()
	return n


func _read(path: String) -> String:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return ""
	var s := f.get_as_text()
	f.close()
	return s
