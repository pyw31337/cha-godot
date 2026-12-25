extends Node
## 검수용 스크린샷 러너 (앱 export 제외 — export_presets exclude_filter "tools/*").
## 3개 대표 해상도(1280×800 Tab S7 · 1080×900 Fold2 펼침 · 450×1000 세로)에서
## 타이틀·주행·콤보/피버·탱크·설정·결과·리더보드를 실제 렌더로 캡처한다.
## 사용: godot --path . --rendering-method gl_compatibility --rendering-driver opengl3 \
##        --script res://tools/screenshot_runner.gd -- <out_dir> [quick|full] [filter]

const RESOLUTIONS := [
	[1280, 800, "tab-s7-1280x800"],
	[1080, 900, "fold2-1080x900"],
	[450, 1000, "phone-450x1000"],
]

var out_dir: String = "/workspace/cha-godot-final-shots"
var mode: String = "quick"
var filter: String = ""
var res_filter: String = ""
var sv: SubViewport
var app: Node
var _bot_next: float = 0.0
var _bot_steer_at: float = -1.0
var _bot_steer_dir: int = 0


func _ready() -> void:
	var args: Array = OS.get_cmdline_user_args()
	if args.size() >= 1:
		out_dir = String(args[0])
	if args.size() >= 2:
		mode = String(args[1])
	if args.size() >= 3:
		filter = String(args[2])
	if args.size() >= 4:
		res_filter = String(args[3])
	DirAccess.make_dir_recursive_absolute(out_dir)
	LeaderboardClient.offline_mode = true
	_settings_low_audio()
	for r in RESOLUTIONS:
		if res_filter != "" and not String(r[2]).contains(res_filter):
			continue
		await _run_resolution(int(r[0]), int(r[1]), String(r[2]))
	get_tree().quit(0)


func _settings_low_audio() -> void:
	# 소리 없는 검수 (더미 오디오)
	SettingsStore.set_value("master", 0.0)


func _run_resolution(w: int, h: int, tag: String) -> void:
	print("== resolution %dx%d (%s)" % [w, h, tag])
	sv = SubViewport.new()
	sv.size = Vector2i(w, h)
	# 실제 앱의 적응형 논리 해상도와 동일하게: 세로는 논리 폭 720, 가로는 논리 폭 1280
	if h > w * 1.15:
		sv.size_2d_override = Vector2i(720, roundi(720.0 * float(h) / float(w)))
	else:
		sv.size_2d_override = Vector2i(1280, roundi(1280.0 * float(h) / float(w)))
	sv.size_2d_override_stretch = true
	sv.own_world_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	sv.msaa_3d = Viewport.MSAA_2X
	add_child(sv)
	app = (load("res://scenes/app.tscn") as PackedScene).instantiate()
	sv.add_child(app)
	await _wait_frames(3)

	# ---------- 1) 타이틀
	await _shot_title(tag)
	if mode == "full" or filter == "":
		pass
	# ---------- 2) 설정 / 리더보드 오버레이 (타이틀 위)
	if mode == "full":
		await _shot_overlay(tag, "settings")
		await _shot_overlay(tag, "leaderboard")
	# ---------- 3) 주행
	await _shot_race(tag)
	# ---------- 4) 결과
	await _shot_result(tag)
	if mode == "full":
		await _shot_special(tag)
		await _shot_jump_over(tag)
		await _shot_pause(tag)
		await _shot_gv80_closeup(tag)
	# 정리
	sv.queue_free()
	await _wait_frames(2)


func _wait_frames(n: int) -> void:
	for i in n:
		await RenderingServer.frame_post_draw


func _capture(name: String) -> void:
	await _wait_frames(2)
	await RenderingServer.frame_post_draw
	var img: Image = sv.get_texture().get_image()
	var path: String = "%s/%s.png" % [out_dir, name]
	var err: int = img.save_png(path)
	print("SHOT %s err=%d %dx%d" % [path, err, img.get_width(), img.get_height()])


func _drive(node: Node, seconds: float, dt: float = 1.0 / 30.0, bot: bool = true) -> void:
	for i in int(round(seconds / dt)):
		if bot:
			_bot_tick(node, dt)
		node.call("_process", dt)


func _bot_tick(node: Node, dt: float) -> void:
	var scr: RaceScreen = node as RaceScreen
	if scr == null or scr.sim == null:
		return
	var sim: SimCore = scr.sim
	if sim.status != "play":
		return
	var t: float = sim.elapsed
	if t >= _bot_next:
		_bot_next = t + 0.09
		var gap_cur: float = _lane_gap(sim, sim.lane, 26.0)
		if gap_cur < 17.0:
			var dir: int = _best_dir(sim, sim.lane, 26.0)
			if dir != 0:
				_bot_steer_dir = dir
				_bot_steer_at = t + 0.16
		elif int(fposmod(t * 10.0, 7.0)) == 0:
			# 가끔 옆 차로 근접 추월 시도
			for sign_v in [-1, 1]:
				var l: int = sim.lane + sign_v
				if l < Road.LANE_MIN or l > Road.LANE_MAX:
					continue
				if _lane_gap(sim, l, 26.0) > 15.0 and _has_passing(sim, l):
					_bot_steer_dir = sign_v
					_bot_steer_at = t + 0.1
					break
		if gap_cur < 1.2 and sim.grounded:
			sim.request_jump()
		if gap_cur > 28.0 and sim.turbo >= 2 and sim.boost <= 0.0:
			sim.request_turbo()
	if _bot_steer_at > 0.0 and t >= _bot_steer_at:
		sim.request_steer(_bot_steer_dir)
		_bot_steer_at = -1.0


func _is_vehicle(kind: String) -> bool:
	return kind == "car" or kind == "truck" or kind == "bus" or kind == "van" or kind == "police"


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


func _has_passing(sim: SimCore, lane: int) -> bool:
	var lx: float = float(lane) * Road.LANE_W
	for a in sim.actors:
		if not a.alive or a.scored or a.fly > 0.0 or not _is_vehicle(a.kind):
			continue
		if absf(a.base_x - lx) < 1.0 and a.z > 0.0 and a.z < 18.0:
			return true
	return false


func _best_dir(sim: SimCore, cur: int, look: float) -> int:
	var best_lane: int = cur
	var best_gap: float = _lane_gap(sim, cur, look)
	for dist in [1, 2]:
		for sign_v in [-1, 1]:
			var l: int = cur + sign_v * dist
			if l < Road.LANE_MIN or l > Road.LANE_MAX:
				continue
			var g: float = _lane_gap(sim, l, look)
			if g > best_gap + 5.0 or (g > best_gap and best_gap < 12.0):
				best_gap = g
				best_lane = l
	if best_lane == cur:
		return 0
	return 1 if best_lane > cur else -1


# ------------------------------------------------------------------ 각 화면

func _shot_title(tag: String) -> void:
	var ts: TitleScreen = app.get("current") as TitleScreen
	ts.set_process(false)
	_drive_title(ts, 3.2)
	await _capture("%s-01-title" % tag)


func _drive_title(ts: TitleScreen, seconds: float) -> void:
	for i in int(round(seconds / 0.033)):
		ts.call("_process", 0.033)


func _shot_overlay(tag: String, which: String) -> void:
	var ts: TitleScreen = app.get("current") as TitleScreen
	if which == "settings":
		var ov: Control = Overlays.build_settings(func() -> void: pass)
		ts.call("_open_overlay", ov)
		await _capture("%s-05-settings" % tag)
	else:
		var ov2: Control = Overlays.build_leaderboard(ts.leaderboard, func() -> void: pass)
		ts.call("_open_overlay", ov2)
		await _wait_frames(10)
		await _capture("%s-06-leaderboard" % tag)


func _shot_race(tag: String) -> void:
	app.call("goto_race")
	await _wait_frames(2)
	var rs: RaceScreen = app.get("current") as RaceScreen
	rs.set_process(false)
	# 카운트다운 스킵
	rs.state = "play"
	rs._countdown_step = 0
	rs._count_label.text = ""
	rs._count_label.modulate.a = 0.0
	_bot_next = 0.0
	_bot_steer_at = -1.0
	# 초반 주행 (트래픽·코인·모습)
	_drive(rs, 4.2)
	await _capture("%s-02-race" % tag)
	# 콤보 쌓기: 조금 더 달리며 근접 추월이 자연스레 쌓이길 기다림, 부족하면 연출 보정
	_drive(rs, 6.0)
	if rs.sim.combo < 3:
		# 연출 검수용: 콤보/스테이지 상태를 직접 세팅 (실제 규칙과 같은 값)
		rs.sim.combo = 4
		rs.sim.combo_best = maxi(rs.sim.combo_best, 4)
		rs.sim.stage = 4
		rs.sim.combo_left = rs.sim.combo_timer_max
		rs._callout_text("슈퍼차! ×4", Difficulty.stage_color(4), 0.95, 86)
		rs._update_combo_label(4)
	rs.call("_process", 0.033)
	await _capture("%s-03-combo" % tag)
	# 피버/제로의 영역: 네온 레일 + 콤보 ×7 + 피버 (앞차 정리 후 연출 캡처)
	for a in rs.sim.actors:
		if a.alive and a.z > -2.0 and _is_vehicle(a.kind):
			a.alive = false
	rs.sim.combo = 7
	rs.sim.combo_best = maxi(rs.sim.combo_best, 7)
	rs.sim.stage = 7
	rs.sim.combo_timer_max = Difficulty.combo_timer_for(7, float(rs.sim.diff["combo_time"]))
	rs.sim.combo_left = 30.0
	rs.sim.fever_gauge = 100.0
	rs.sim.fever_done_in_streak = false
	rs.sim._start_fever()
	rs._handle_events()
	rs._update_combo_label(7)
	_drive(rs, 1.6, 1.0 / 30.0, false)
	for a2 in rs.sim.actors:
		if a2.alive and a2.z > -2.0 and _is_vehicle(a2.kind):
			a2.alive = false
	rs.sim.fever = true
	rs.sim.fever_t = 4.0
	rs.sim.fever_mix = 1.0
	rs.sim.stage = 7
	rs.sim.combo = 7
	rs.sim.combo_left = 10.0
	rs._handle_events()
	_drive(rs, 0.5, 1.0 / 30.0, false)
	await _capture("%s-04-fever" % tag)


func _shot_result(tag: String) -> void:
	var rs: RaceScreen = app.get("current") as RaceScreen
	if rs == null or rs.sim == null:
		return
	rs.sim.distance = maxf(rs.sim.distance, 1280.0)
	rs.sim.fuel = 0.0
	rs.sim.death_reason = "fuel"
	rs.sim.status = "over"
	rs.set_process(false)
	rs._enter_over()
	rs._over_timer = 0.0
	rs._result_shown = false
	rs.call("_process", 0.033)
	for i in 30:
		rs.call("_update_hud", 0.033)
	await _wait_frames(3)
	await _capture("%s-07-result" % tag)


func _shot_special(tag: String) -> void:
	var rs: RaceScreen = app.get("current") as RaceScreen
	if rs == null:
		return
	# 결과 오버레이 닫고 새 판
	for c in rs._overlay_root.get_children():
		c.queue_free()
	rs.call("_restart_in_place")
	rs.set_process(false)
	rs.state = "play"
	rs._countdown_step = 0
	rs._count_label.modulate.a = 0.0
	_bot_next = 0.0
	_drive(rs, 3.0)
	# 탱크 변신 연출
	rs.sim.tank_t = 5.0
	rs.sim.sport_t = 0.0
	for a in rs.sim.actors:
		if _is_vehicle(a.kind) and a.z > 3.0 and a.z < 30.0 and absf(a.base_x - rs.sim.x) < 3.0:
			a.scored = true
			rs.sim._launch_actor(a, 1.3, true)
			break
	rs._callout_text("탱크 변신!", Color(0.7, 0.95, 0.4), 1.1, 88)
	_drive(rs, 0.7, 1.0 / 30.0, false)
	await _capture("%s-08-tank" % tag)
	# 점프대 + 공중 묘기
	rs.sim.tank_t = 0.0
	rs.sim.y = 2.4
	rs.sim.vy = 3.0
	rs.sim.grounded = false
	rs.sim.stunt = "barrel"
	rs.sim.stunt_t = 0.35
	rs.sim.stunt_dur = 0.95
	rs._callout_text("배럴롤!", Color(0.45, 0.95, 1.0), 0.9, 76)
	_drive(rs, 0.25, 1.0 / 30.0, false)
	await _capture("%s-09-jump-stunt" % tag)


func _shot_gv80_closeup(tag: String) -> void:
	# 주인공 GV80 근접 검수 (후면 3/4 · 측면) — 별도 서브뷰포트
	var sv2 := SubViewport.new()
	sv2.size = Vector2i(1000, 700)
	sv2.own_world_3d = true
	sv2.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(sv2)
	var w := WorldBuilder.new()
	sv2.add_child(w)
	var car := Gv80Builder.build_full()
	sv2.add_child(car)
	var cam := Camera3D.new()
	cam.fov = 36.0
	sv2.add_child(cam)
	cam.current = true
	var ps: float = 120.0
	car.position = Road.point(ps, 0.0, 0.04)
	car.rotation = Vector3(0.0, Road.yaw(ps), 0.0)
	var views := [["rear34", Vector3(-4.3, 1.85, 6.0), Vector3(0.0, 0.9, 0.3)], ["front34", Vector3(4.3, 1.85, -6.0), Vector3(0.0, 0.9, -0.2)],
		["rear", Vector3(0.0, 1.5, 7.2), Vector3(0.0, 0.95, 0.4)], ["side", Vector3(7.6, 1.4, 0.1), Vector3(0.0, 0.9, 0.0)]]
	for v in views:
		var off: Vector3 = v[1]
		var tgt: Vector3 = v[2]
		var world_tgt: Vector3 = car.position + tgt - Vector3(0, 0.04, 0)
		# 도로 방향(요) 고려: 로컬 오프셋을 도로 요로 회전
		var yaw: float = Road.yaw(ps)
		var cam_off: Vector3 = Basis(Vector3.UP, yaw) * off
		var cam_pos: Vector3 = car.position + cam_off
		cam.look_at_from_position(cam_pos, world_tgt, Vector3.UP)
		await _wait_frames(3)
		await RenderingServer.frame_post_draw
		var img: Image = sv2.get_texture().get_image()
		img.save_png("%s/%s-11-gv80-%s.png" % [out_dir, tag, String(v[0])])
		print("SHOT %s/%s-11-gv80-%s.png" % [out_dir, tag, String(v[0])])
	sv2.queue_free()
	await _wait_frames(2)


func _shot_pause(tag: String) -> void:
	var rs: RaceScreen = app.get("current") as RaceScreen
	if rs == null:
		return
	rs.sim.grounded = true
	rs.sim.y = 0.0
	rs.sim.stunt = ""
	rs.state = "play"
	rs._show_pause()
	await _wait_frames(2)
	await _capture("%s-10-pause" % tag)


## 점프대 도약으로 앞차 지붕 위를 통과하는 순간 컷 (v1.0.1 판정 검수용)
func _shot_jump_over(tag: String) -> void:
	var rs: RaceScreen = app.get("current") as RaceScreen
	if rs == null or rs.sim == null:
		return
	for c in rs._overlay_root.get_children():
		c.queue_free()
	rs.call("_restart_in_place")
	rs.set_process(false)
	rs.state = "play"
	rs._countdown_step = 0
	rs._count_label.modulate.a = 0.0
	_bot_next = 0.0
	_bot_steer_at = -1.0
	_drive(rs, 2.4)
	var sim: SimCore = rs.sim
	# 기존 차량·램프 정리 후 같은 차로에 앞차 1대 + 램프 배치
	for a in sim.actors:
		if a.alive and (_is_vehicle(a.kind) or a.kind == "ramp" or a.kind == "ramp_roll"):
			a.alive = false
	var lane_x: float = float(sim.lane) * Road.LANE_W
	var car := SimCore.Actor.new()
	car.kind = "car"
	car.lane = sim.lane
	car.base_x = lane_x
	car.x = lane_x
	car.z = 21.0
	_set_actor_dims(car, "car")
	sim.actors.append(car)
	var ramp := SimCore.Actor.new()
	ramp.kind = "ramp"
	ramp.lane = sim.lane
	ramp.base_x = lane_x
	ramp.x = lane_x
	ramp.z = 1.6
	ramp.half_w = 1.45
	ramp.half_l = 2.2
	sim.actors.append(ramp)
	# 1) 발사 후 앞차 바로 위를 지나는 순간
	var dt: float = 1.0 / 30.0
	var over: bool = false
	for i in 120:
		rs.call("_process", dt)
		if not sim.grounded and car.alive and car.z < 2.6 and car.z > 0.2:
			break
	print("JUMP_OVER frame: y=%.2f vy=%.2f car.z=%.2f" % [sim.y, sim.vy, car.z])
	await _capture("%s-12-jump-over" % tag)
	# 2) 앞차를 완전히 넘어 '에어 패스!' 보너스 이벤트가 실제로 뜼 순간
	for i in 60:
		rs.call("_process", dt)
		for ev in sim.events:
			if String(ev.get("type", "")) == "overhead":
				over = true
		if over:
			break
	print("JUMP_OVER pass frame: over=%s y=%.2f car.z=%.2f points=%d" % [str(over), sim.y, car.z, sim.points])
	await _capture("%s-13-air-pass" % tag)


func _set_actor_dims(a: SimCore.Actor, kind: String) -> void:
	var dims: Dictionary = SimCore.VEHICLE_DIMS.get(kind, SimCore.VEHICLE_DIMS["car"])
	a.real_w = float(dims["w"])
	a.real_l = float(dims["l"])
	a.height = float(dims["h"])
	a.hit_half_w = a.real_w * 0.5 - SimCore.HIT_INSET_X
	a.hit_half_l = a.real_l * 0.5 - SimCore.HIT_INSET_Z
	a.clear_h = a.height - SimCore.ROOF_FORGIVE_Y
	a.half_w = a.real_w * 0.5
	a.half_l = a.real_l * 0.5
	a.min_gap = absf(a.base_x - a.x)
