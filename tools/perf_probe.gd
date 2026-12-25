extends Node
## 실렌더 성능 프로브 (cage/gl_compatibility): 주행 8초 후 프레임당 프리미티브/드로우콜/오브젝트 수 측정.
## 실행: godot --path . --rendering-method gl_compatibility --rendering-driver opengl3 res://tools/perf_probe.tscn

func _tris(mesh: ArrayMesh) -> int:
	if mesh == null:
		return 0
	var total: int = 0
	for i in mesh.get_surface_count():
		var arr: Array = mesh.surface_get_arrays(i)
		total += (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
	return total


func _ready() -> void:
	var sv := SubViewport.new()
	sv.size = Vector2i(1280, 800)
	sv.size_2d_override = Vector2i(1280, 800)
	sv.size_2d_override_stretch = true
	sv.own_world_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(sv)
	var app := (load("res://scenes/app.tscn") as PackedScene).instantiate()
	sv.add_child(app)
	await get_tree().process_frame
	await get_tree().process_frame
	app.call("goto_race")
	await get_tree().process_frame
	await get_tree().process_frame
	var rs: RaceScreen = app.get("current") as RaceScreen
	rs.set_process(false)
	rs.state = "play"
	rs._countdown_step = 0
	rs._count_label.modulate.a = 0.0
	for i in 420:
		rs.call("_process", 1.0 / 30.0)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var prims: int = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	var calls: int = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var objs: int = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)
	# 진단: 그림자 끄고 1회 재측정(참고용)
	rs.world.sun.shadow_enabled = false
	rs.call("_process", 1.0 / 30.0)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var prims_noshadow: int = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	rs.world.sun.shadow_enabled = true
	print("PERF prims=%d noshadow=%d drawcalls=%d" % [prims, prims_noshadow, calls])
	var report := {
		"resolution": "1280x800", "renderer": "gl_compatibility (llvmpipe, 검수용)",
		"primitives_in_frame": prims, "draw_calls_in_frame": calls, "objects_in_frame": objs,
		"budget_primitives": 80000, "ok": prims <= 80000,
		"actors": rs.sim.actors.size(), "distance": snappedf(rs.sim.distance, 1.0),
		"primitives_no_shadow": prims_noshadow,
	}
	print("PERF ", JSON.stringify(report))
	var f := FileAccess.open(ProjectSettings.globalize_path("res://docs/perf-v1.json"), FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(report, "  "))
	get_tree().quit(0 if prims <= 80000 else 1)
