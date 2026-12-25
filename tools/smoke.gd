extends Node
## CI 헤드리스 스모크: 타이틀 → 주행 12초(봇) → 게임오버 → 재시작 흐름을 실제 씬으로 통과시킨다.
## 실패 시 exit code 1.  실행: godot --headless --path . res://tools/smoke.tscn

var _bot_next: float = 0.0
var _steer_at: float = -1.0
var _steer_dir: int = 0


func _ready() -> void:
	LeaderboardClient.offline_mode = true
	await get_tree().process_frame
	var app := (load("res://scenes/app.tscn") as PackedScene).instantiate()
	add_child(app)
	for i in 8:
		await get_tree().process_frame
	var title: TitleScreen = app.get("current") as TitleScreen
	if title == null:
		_fail("title screen missing")
		return
	for i in 40:
		title.call("_process", 0.033)
	print("SMOKE title ok")
	app.call("goto_race")
	await get_tree().process_frame
	await get_tree().process_frame
	var rs: RaceScreen = app.get("current") as RaceScreen
	if rs == null:
		_fail("race screen missing")
		return
	rs.set_process(false)
	rs.state = "play"
	rs._countdown_step = 0
	rs._count_label.modulate.a = 0.0
	_bot_next = 0.0
	var t: float = 0.0
	var dt: float = 1.0 / 30.0
	while t < 14.0 and rs.sim.status == "play":
		t += dt
		_bot_tick(rs, dt)
		rs.call("_process", dt)
	print("SMOKE race 14s: dist=%.0fm fuel=%.0f combo=%d stage=%d score=%d actors=%d" % [rs.sim.distance, rs.sim.fuel, rs.sim.combo, rs.sim.stage, rs.sim.score_value(), rs.sim.actors.size()])
	if rs.sim.distance < 200.0:
		_fail("race did not advance")
		return
	# 게임오버 → 결과 → 재시작
	rs.sim.fuel = 0.0
	rs.sim._game_over("fuel")
	rs.call("_process", dt)
	if rs.state != "over":
		_fail("game over state not entered")
		return
	rs._over_timer = 0.0
	rs.call("_process", dt)
	if not rs._result_shown:
		_fail("result overlay not shown")
		return
	rs.call("_restart_in_place")
	if rs.state != "countdown":
		_fail("restart failed")
		return
	for i in 30:
		rs.call("_process", dt)
	print("SMOKE race restart ok, state=", rs.state)
	app.call("goto_title")
	for i in 5:
		await get_tree().process_frame
	print("SMOKE ALL OK")
	get_tree().quit(0)


func _fail(msg: String) -> void:
	print("SMOKE FAIL: ", msg)
	get_tree().quit(1)


func _is_vehicle(kind: String) -> bool:
	return kind == "car" or kind == "truck" or kind == "bus" or kind == "van" or kind == "police"


func _bot_tick(rs: RaceScreen, dt: float) -> void:
	var sim: SimCore = rs.sim
	if sim.status != "play":
		return
	if sim.elapsed >= _bot_next:
		_bot_next = sim.elapsed + 0.1
		var gap: float = _lane_gap(sim, sim.lane, 26.0)
		if gap < 16.0:
			var lx: float = float(sim.lane) * Road.LANE_W
			var best_lane: int = sim.lane
			var best_gap: float = gap
			for sgn in [-1, 1]:
				var l: int = sim.lane + sgn
				if l < Road.LANE_MIN or l > Road.LANE_MAX:
					continue
				var g: float = _lane_gap(sim, l, 26.0)
				if g > best_gap:
					best_gap = g
					best_lane = l
			if best_lane != sim.lane:
				_steer_dir = 1 if best_lane > sim.lane else -1
				_steer_at = sim.elapsed + 0.15
		if gap > 30.0 and sim.turbo >= 2 and sim.boost <= 0.0:
			sim.request_turbo()
	if _steer_at > 0.0 and sim.elapsed >= _steer_at:
		sim.request_steer(_steer_dir)
		_steer_at = -1.0


func _lane_gap(sim: SimCore, lane: int, look: float) -> float:
	var lx: float = float(lane) * Road.LANE_W
	var best: float = look
	for a in sim.actors:
		if not a.alive or a.scored or a.fly > 0.0 or not _is_vehicle(a.kind):
			continue
		if absf(a.base_x - lx) > a.half_w + 0.95:
			continue
		if a.z < -a.half_l - 0.8 or a.z > look + 4.0:
			continue
		var gap: float = a.z - a.half_l - 2.4
		if a.z < a.half_l + 2.4:
			gap = 0.0
		if gap < best:
			best = gap
	return best
