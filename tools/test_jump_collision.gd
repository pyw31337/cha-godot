extends SceneTree
## v1.0.1 — 점프·점프대 3D 충돌 판정 정밀화 자동 검증
## 실행: godot --headless --path . --script res://tools/test_jump_collision.gd [-- <out.json>]
##   → docs/jump-collision-test.json (통과 시 exit 0)
##
## 검증 항목
##  1) 점프대(ramp) — 차종 5종 × 속도 × 앞차 간격 전수: 지붕 위를 넘는 구간은 충돌 0%
##  2) 일반 점프 — 승용차(car/police/van)를 높이 충분 시 충돌 0%, 트럭·버스는 너무 낮아 충돌
##  3) 지면 정면 추돌 — 차종 5종 100% 충돌 인식 (roll=0 · 급감속 · 콤보 리셋 · 연료 피해)
##  4) 옆 차선 근접 스침 — 충돌 아님 + graze 판정 (히트박스 안쪽 보정 포함)
##  5) 공중 통과 보너스 — 'overhead' 이벤트 +200점, 콤보·피버 게이지 미적립
##  6) classify_contact 3단계 분류(정면 추돌 / 옆 스침 / 공중 통과 / 지붕 착지)
##  7) 차종별 실측 치수 · 공정 히트박스(시각 메시보다 안쪽) · 램프 차로 예약

const OUT_DEFAULT := "res://docs/jump-collision-test.json"
const SPEEDS := [24.0, 27.0, 30.0, 34.0, 38.0, 42.0, 46.0, 50.0, 54.0, 56.0]
const KINDS := ["car", "police", "van", "truck", "bus"]
const LOW_KINDS := ["car", "police", "van"]

var report: Dictionary = {}
var checks: Dictionary = {}


func _initialize() -> void:
	var args: Array = OS.get_cmdline_user_args()
	var out_path: String = OUT_DEFAULT if args.is_empty() else String(args[0])
	report["generated_at"] = Time.get_datetime_string_from_system()
	report["version"] = "1.0.1"

	_test_dims()
	_test_classify()
	_test_ramp_sweep()
	_test_jump_sweep()
	_test_ground_crash()
	_test_side_graze()
	_test_overhead_bonus()
	_test_ramp_lane_reserve()
	_test_ramp_in_flow()

	var all_ok: bool = true
	for k in checks.keys():
		all_ok = all_ok and bool(checks[k])
	report["checks"] = checks
	report["all_pass"] = all_ok

	var abs_path: String = out_path
	if out_path.begins_with("res://"):
		abs_path = ProjectSettings.globalize_path(out_path)
	var f := FileAccess.open(abs_path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(report, "  "))
	print("\n===== JUMP COLLISION TEST =====")
	for k in checks.keys():
		print("  %-38s %s" % [k, "PASS" if bool(checks[k]) else "FAIL"])
	print("ALL PASS = ", all_ok, "  saved -> ", abs_path)
	quit(0 if all_ok else 1)


# ------------------------------------------------------------ 유틸

func _make_sim(speed: float, dt: float = 1.0 / 60.0) -> SimCore:
	var sim := SimCore.new()
	sim.setup("normal", 12345)
	sim.actors.clear()
	sim.events.clear()
	sim.next_spawn = 1e9
	sim.next_cp = 1e9
	sim.next_ramp_at = 1e9
	sim.next_tank_at = 1e9
	sim.next_sport_at = 1e9
	sim.fuel = 100.0
	# cruise = min(56, 26 + distance * 0.0095) == speed 가 되는 거리
	sim.distance = clampf((speed - 26.0) / 0.0095, 0.0, 4000.0)
	sim.speed = speed
	return sim


func _add_vehicle(sim: SimCore, kind: String, z: float, dx: float = 0.0) -> SimCore.Actor:
	var a := SimCore.Actor.new()
	a.kind = kind
	a.lane = 0
	a.base_x = dx
	a.x = dx
	a.z = z
	var dims: Dictionary = SimCore.VEHICLE_DIMS.get(kind, SimCore.VEHICLE_DIMS["car"])
	a.real_w = float(dims["w"])
	a.real_l = float(dims["l"])
	a.height = float(dims["h"])
	a.hit_half_w = a.real_w * 0.5 - SimCore.HIT_INSET_X
	a.hit_half_l = a.real_l * 0.5 - SimCore.HIT_INSET_Z
	a.clear_h = a.height - SimCore.ROOF_FORGIVE_Y
	a.half_w = a.real_w * 0.5
	a.half_l = a.real_l * 0.5
	a.min_gap = absf(a.base_x - sim.x)
	sim.actors.append(a)
	return a


## 한 번의 시나리오를 돌려 결과 문자열을 돌려준다: "overhead" | "smash" | "crash" | "pass" | "timeout"
func _run(sim: SimCore, a: SimCore.Actor, dt: float, max_t: float = 4.0) -> String:
	var t: float = 0.0
	var result: String = "timeout"
	while t < max_t and sim.status == "play" and result == "timeout":
		sim.step(dt)
		t += dt
		for ev in sim.events:
			match String(ev.get("type", "")):
				"crash":
					result = "crash"
				"smash":
					result = "smash"
				"overhead":
					result = "overhead"
		if result == "timeout" and (a.z < -9.0 or not a.alive or a.scored):
			result = "pass"
		if result == "crash" or result == "smash":
			break
	return result


func _launch_ramp(sim: SimCore) -> void:
	var r := SimCore.Actor.new()
	r.kind = "ramp"
	sim._launch_ramp(r)


## 지붕 위 통과가 물리적으로 가능한 첫 접촉 간격 구간 [lo, hi] (m). 경계엔 1m 여유를 둔다.
func _clear_band(kind: String, speed: float, vy: float) -> Array:
	var dims: Dictionary = SimCore.VEHICLE_DIMS.get(kind, SimCore.VEHICLE_DIMS["car"])
	var z_hit: float = SimCore.PLAYER_HIT_HALF_L + (float(dims["l"]) * 0.5 - SimCore.HIT_INSET_Z)
	var clear_h: float = float(dims["h"]) - SimCore.ROOF_FORGIVE_Y
	var disc: float = vy * vy - 2.0 * SimCore.GRAVITY * clear_h
	if disc <= 0.0:
		return []
	var t_up: float = (vy - sqrt(disc)) / SimCore.GRAVITY
	var t_down: float = (vy + sqrt(disc)) / SimCore.GRAVITY
	var rel: float = speed * 0.93
	return [int(ceil(z_hit + rel * t_up)) + 1, int(floor(rel * t_down - z_hit)) - 2]


func _jump_gap_band(kind: String, speed: float) -> Array:
	return _clear_band(kind, speed, SimCore.JUMP_V)


# ------------------------------------------------------------ 1) 치수·히트박스

func _test_dims() -> void:
	var d: Dictionary = {}
	var ok: bool = true
	for k in KINDS:
		var dims: Dictionary = SimCore.VEHICLE_DIMS[k]
		var hit_w: float = float(dims["w"]) * 0.5 - SimCore.HIT_INSET_X
		var hit_l: float = float(dims["l"]) * 0.5 - SimCore.HIT_INSET_Z
		d[k] = {"w": dims["w"], "l": dims["l"], "h": dims["h"], "hit_half_w": snappedf(hit_w, 0.001), "hit_half_l": snappedf(hit_l, 0.001),
			"clear_h": snappedf(float(dims["h"]) - SimCore.ROOF_FORGIVE_Y, 0.001)}
		ok = ok and hit_w < float(dims["w"]) * 0.5 and hit_l < float(dims["l"]) * 0.5
		ok = ok and float(dims["h"]) > 1.4
	d["player"] = {"w": SimCore.PLAYER_W, "l": SimCore.PLAYER_L, "h": SimCore.PLAYER_H,
		"hit_half_w": SimCore.PLAYER_HIT_HALF_W, "hit_half_l": SimCore.PLAYER_HIT_HALF_L}
	ok = ok and SimCore.PLAYER_HIT_HALF_W < SimCore.PLAYER_W * 0.5 and SimCore.PLAYER_HIT_HALF_L < SimCore.PLAYER_L * 0.5
	# 트럭·버스 지붕은 일반 점프(apex = JUMP_V²/2g)로 넘을 수 없고, 램프(apex = RAMP_VY²/2g)로는 넘을 수 있어야 한다
	var jump_apex: float = SimCore.JUMP_V * SimCore.JUMP_V / (2.0 * SimCore.GRAVITY)
	var ramp_apex: float = SimCore.RAMP_VY * SimCore.RAMP_VY / (2.0 * SimCore.GRAVITY)
	ok = ok and jump_apex > float(SimCore.VEHICLE_DIMS["car"]["h"]) - SimCore.ROOF_FORGIVE_Y
	ok = ok and jump_apex < float(SimCore.VEHICLE_DIMS["truck"]["h"]) - SimCore.ROOF_FORGIVE_Y
	ok = ok and ramp_apex > float(SimCore.VEHICLE_DIMS["truck"]["h"]) - SimCore.ROOF_FORGIVE_Y
	d["jump_apex"] = snappedf(jump_apex, 0.01)
	d["ramp_apex"] = snappedf(ramp_apex, 0.01)
	report["dimensions"] = d
	checks["dims_and_fair_hitbox"] = ok


# ------------------------------------------------------------ 2) classify_contact 3단계

func _test_classify() -> void:
	var sim := _make_sim(30.0)
	sim.x = 0.0
	sim.y = 0.0
	var out := {}
	var ok: bool = true
	# 기준 차량(세단): half 0.79 / 1.87, clear 1.33
	var a := _add_vehicle(sim, "car", 30.0)
	out["far"] = sim.classify_contact(a)
	a.z = 3.0
	sim.y = 0.0
	out["ground_front"] = sim.classify_contact(a)
	a.over_air = false
	sim.y = 1.5
	out["air_above"] = sim.classify_contact(a)
	a.over_air = true
	sim.y = 0.9
	out["air_to_roof"] = sim.classify_contact(a)
	a.over_air = false
	sim.y = 0.0
	a.base_x = 1.75   # 히트박스(0.865+0.79=1.655) 밖 · 시각 폭(0.985+0.91=1.895) 안
	out["side_brush"] = sim.classify_contact(a)
	a.base_x = 2.45   # 옆 차선
	out["adjacent_lane"] = sim.classify_contact(a)
	a.base_x = 1.60   # 히트박스 안쪽
	out["hit_edge"] = sim.classify_contact(a)
	ok = out["far"] == "none" and out["ground_front"] == "crash" and out["air_above"] == "overhead" \
		and out["air_to_roof"] == "roof" and out["side_brush"] == "graze" and out["adjacent_lane"] == "none" and out["hit_edge"] == "crash"
	report["classify"] = out
	checks["classify_3tier"] = ok


# ------------------------------------------------------------ 3) 점프대 전수 스윕

func _test_ramp_sweep() -> void:
	var dt: float = 1.0 / 60.0
	var total_cases: int = 0
	var crash_in_band: int = 0
	var overhead: int = 0
	var smash: int = 0
	var per_kind := {}
	for kind in KINDS:
		var k_over: int = 0
		var k_smash: int = 0
		var k_crash_band: int = 0
		var k_cases: int = 0
		for speed in SPEEDS:
			var band: Array = _clear_band(kind, speed, SimCore.RAMP_VY)
			if band.is_empty():
				continue
			for zi in range(int(band[0]), int(band[1]) + 1):
				var sim := _make_sim(speed, dt)
				var a := _add_vehicle(sim, kind, float(zi))
				_launch_ramp(sim)
				var res: String = _run(sim, a, dt)
				k_cases += 1
				total_cases += 1
				if res == "crash":
					k_crash_band += 1
					crash_in_band += 1
				elif res == "overhead":
					k_over += 1
					overhead += 1
				elif res == "smash":
					k_smash += 1
					smash += 1
		per_kind[kind] = {"cases": k_cases, "crash_in_clearable_band": k_crash_band, "overhead": k_over, "roof_smash": k_smash}
	report["ramp_sweep"] = {"dt": dt, "speeds": SPEEDS, "total_cases": total_cases,
		"crash_in_clearable_band": crash_in_band, "overhead": overhead, "roof_smash": smash, "per_kind": per_kind}
	checks["ramp_clear_band_zero_crash"] = crash_in_band == 0
	checks["ramp_overhead_bonus_fires"] = overhead >= 100
	# 30fps(시뮬 기본) 에서도 대표 구간 재확인
	var crash30: int = 0
	var dt30: float = 1.0 / 30.0
	for kind in KINDS:
		for speed in [26.0, 34.0, 44.0, 56.0]:
			var band2: Array = _clear_band(kind, speed, SimCore.RAMP_VY)
			if band2.is_empty():
				continue
			for zi in range(int(band2[0]), int(band2[1]) + 1, 2):
				var sim := _make_sim(speed, dt30)
				var a := _add_vehicle(sim, kind, float(zi))
				_launch_ramp(sim)
				if _run(sim, a, dt30) == "crash":
					crash30 += 1
	report["ramp_sweep"]["dt30_crash_in_band"] = crash30
	checks["ramp_clear_band_zero_crash_dt30"] = crash30 == 0
	# 무지 높게 발사 직후 앞차 범퍼에 바로 박는 케이스(간격 3~4m)는 충돌로 구분되어야 한다
	var too_close_crash: int = 0
	var too_close_cases: int = 0
	for speed in [26.0, 40.0, 56.0]:
		for zi in [3, 4]:
			var sim := _make_sim(speed, dt)
			var a := _add_vehicle(sim, "car", float(zi))
			_launch_ramp(sim)
			too_close_cases += 1
			if _run(sim, a, dt) == "crash":
				too_close_crash += 1
	report["ramp_sweep"]["too_close_crash"] = "%d/%d" % [too_close_crash, too_close_cases]
	checks["ramp_too_low_bumper_hit_is_crash"] = too_close_crash == too_close_cases


# ------------------------------------------------------------ 4) 일반 점프 스윕

func _test_jump_sweep() -> void:
	var dt: float = 1.0 / 60.0
	var per_kind := {}
	var crash_low: int = 0
	var overhead: int = 0
	var cases: int = 0
	for kind in LOW_KINDS:
		var k_crash: int = 0
		var k_over: int = 0
		var k_cases: int = 0
		for speed in SPEEDS:
			var band: Array = _jump_gap_band(kind, speed)
			if band.is_empty():
				continue
			for zi in range(int(band[0]), int(band[1]) + 1):
				var sim := _make_sim(speed, dt)
				var a := _add_vehicle(sim, kind, float(zi))
				sim.request_jump()
				var res: String = _run(sim, a, dt)
				k_cases += 1
				cases += 1
				if res == "crash":
					k_crash += 1
					crash_low += 1
				elif res == "overhead":
					k_over += 1
					overhead += 1
		per_kind[kind] = {"cases": k_cases, "crash": k_crash, "overhead": k_over}
	# 트럭·버스는 일반 점프 높이(apex 2.0m)로 지붕을 못 넘는다 → 지면 추돌로 판정되어야 한다
	for kind in ["truck", "bus"]:
		var k_crash: int = 0
		for speed in [26.0, 40.0, 56.0]:
			for zi in [10, 16, 22, 28]:
				var sim := _make_sim(speed, dt)
				var a := _add_vehicle(sim, kind, float(zi))
				sim.request_jump()
				if _run(sim, a, dt) == "crash":
					k_crash += 1
		per_kind[kind] = {"too_high_crash_cases": k_crash, "expected": 12, "crash": k_crash}
	report["jump_sweep"] = {"dt": dt, "low_kinds_cases": cases, "low_kinds_crash": crash_low, "low_kinds_overhead": overhead, "per_kind": per_kind}
	checks["jump_over_low_car_zero_crash"] = crash_low == 0 and cases > 100
	checks["jump_overhead_bonus_fires"] = overhead >= 20
	checks["jump_into_truck_bus_is_crash"] = int(per_kind["truck"]["too_high_crash_cases"]) == 12 and int(per_kind["bus"]["too_high_crash_cases"]) == 12


# ------------------------------------------------------------ 5) 지면 정면 추돌 100%

func _test_ground_crash() -> void:
	var dt: float = 1.0 / 60.0
	var rows := {}
	var ok: bool = true
	for kind in KINDS:
		var n: int = 0
		var hits: int = 0
		var roll_ok: bool = true
		var decel_ok: bool = true
		var combo_ok: bool = true
		var fuel_ok: bool = true
		for speed in [26.0, 34.0, 44.0, 56.0]:
			for zi in [10, 18, 26, 34, 44]:
				var sim := _make_sim(speed, dt)
				sim.combo = 2
				sim.combo_left = 2.0
				sim.speed = speed
				var a := _add_vehicle(sim, kind, float(zi))
				var res: String = _run(sim, a, dt)
				n += 1
				if res == "crash":
					hits += 1
					if absf(sim.flip) > 1e-5 or absf(sim.spin_yaw) > 1e-5 or sim.stunt != "":
						roll_ok = false
					if sim.speed > speed * 0.2:
						decel_ok = false
					if sim.combo != 0:
						combo_ok = false
					if sim.fuel >= 100.0:
						fuel_ok = false
		rows[kind] = {"cases": n, "crash": hits, "rate": snappedf(float(hits) / float(n), 0.001), "roll_zero": roll_ok,
			"hard_decel": decel_ok, "combo_reset": combo_ok, "fuel_damage": fuel_ok}
		ok = ok and hits == n and roll_ok and decel_ok and combo_ok and fuel_ok
	report["ground_crash"] = rows
	checks["ground_front_crash_100pct"] = ok


# ------------------------------------------------------------ 6) 옆 차선 근접 스침

func _test_side_graze() -> void:
	var dt: float = 1.0 / 60.0
	var res_counts := {}
	var ok: bool = true
	for kind in ["car", "van", "truck", "bus"]:
		for side in [-1.0, 1.0]:
			for speed in [26.0, 36.0, 50.0]:
				var sim := _make_sim(speed, dt)
				var a := _add_vehicle(sim, kind, 26.0, side * Road.LANE_W)
				var crash: bool = false
				var graze: bool = false
				var t: float = 0.0
				while t < 3.0 and sim.status == "play":
					sim.step(dt)
					t += dt
					for ev in sim.events:
						if String(ev.get("type", "")) == "crash":
							crash = true
						elif String(ev.get("type", "")) == "graze":
							graze = true
					if a.z < -9.0 or not a.alive:
						break
				var key: String = "%s_%s" % [kind, "L" if side < 0.0 else "R"]
				var prev: Dictionary = res_counts.get(key, {"cases": 0, "crash": 0, "graze": 0})
				prev["cases"] = int(prev["cases"]) + 1
				if crash:
					prev["crash"] = int(prev["crash"]) + 1
				if graze:
					prev["graze"] = int(prev["graze"]) + 1
				res_counts[key] = prev
				ok = ok and (not crash) and graze
	# 옆으로 비껴 스치는 접촉(히트박스 밖·시각 폭 안)은 충돌 아님
	var sim2 := _make_sim(30.0, dt)
	var b := _add_vehicle(sim2, "car", 12.0, 1.75)
	sim2.x = 0.0
	var res2: String = _run(sim2, b, dt)
	ok = ok and res2 != "crash"
	report["side_graze"] = {"lane_offset": Road.LANE_W, "cases": res_counts, "brush_offset_1.75": res2}
	checks["adjacent_lane_no_crash_graze"] = ok


# ------------------------------------------------------------ 7) 공중 통과 보너스 (콤보 미적립)

func _test_overhead_bonus() -> void:
	var dt: float = 1.0 / 60.0
	var sim := _make_sim(40.0, dt)
	sim.combo = 3
	sim.combo_left = 2.5
	sim.stage = 3
	sim.fever_gauge = 20.0
	var gauge_before: float = sim.fever_gauge
	var pts_before: int = sim.points
	var a := _add_vehicle(sim, "car", 14.0)
	sim.request_jump()
	var t: float = 0.0
	var got_overhead: Dictionary = {}
	while t < 2.0 and sim.status == "play":
		sim.step(dt)
		t += dt
		for ev in sim.events:
			if String(ev.get("type", "")) == "overhead":
				got_overhead = ev
		if not got_overhead.is_empty():
			break
	var ok: bool = not got_overhead.is_empty()
	if ok:
		ok = ok and int(sim.points - pts_before) == SimCore.OVERHEAD_BONUS
		ok = ok and sim.combo == 3 and absf(sim.fever_gauge - gauge_before) < 1e-4
		ok = ok and String(got_overhead.get("via", "")) == "jump"
	# 램프로 넘으면 via == "ramp"
	var sim2 := _make_sim(36.0, dt)
	var b := _add_vehicle(sim2, "car", 16.0)
	_launch_ramp(sim2)
	var over2: Dictionary = {}
	t = 0.0
	while t < 2.0 and sim2.status == "play" and over2.is_empty():
		sim2.step(dt)
		t += dt
		for ev in sim2.events:
			if String(ev.get("type", "")) == "overhead":
				over2 = ev
	ok = ok and String(over2.get("via", "")) == "ramp"
	report["overhead_bonus"] = {"event": got_overhead, "ramp_event": over2, "bonus": SimCore.OVERHEAD_BONUS,
		"combo_after": sim.combo, "fever_gauge_delta": snappedf(sim.fever_gauge - gauge_before, 0.001)}
	checks["overhead_bonus_no_combo_inflation"] = ok


# ------------------------------------------------------------ 8) 램프 차로 스폰 예약

func _clear_vehicles(sim: SimCore) -> void:
	var keep: Array[SimCore.Actor] = []
	for a in sim.actors:
		if not (a.kind == "car" or a.kind == "truck" or a.kind == "bus" or a.kind == "van" or a.kind == "police"):
			keep.append(a)
	sim.actors = keep


func _test_ramp_lane_reserve() -> void:
	var sim := _make_sim(30.0)
	sim.actors.clear()
	sim.next_spawn = 1e9
	var r := SimCore.Actor.new()
	r.kind = "ramp"
	r.lane = 0
	r.base_x = 0.0
	r.x = 0.0
	r.z = 110.0
	r.half_w = 1.45
	r.half_l = 2.2
	sim.actors.append(r)
	var lane0_spawned: int = 0
	var others_spawned: int = 0
	for i in 30:
		_clear_vehicles(sim)
		sim._spawn_group()
		for a in sim.actors:
			if a.kind == "car" or a.kind == "truck" or a.kind == "bus" or a.kind == "van" or a.kind == "police":
				if a.lane == 0:
					lane0_spawned += 1
				else:
					others_spawned += 1
	var ok: bool = lane0_spawned == 0 and others_spawned > 10
	# 램프를 탄 뒤(발사)에는 다시 차로가 풀린다 — 실제 흐름과 같이 scored 처리 후 발사
	r.scored = true
	sim._launch_ramp(r)
	var lane0_after: int = 0
	for i in 30:
		_clear_vehicles(sim)
		sim._spawn_group()
		for a in sim.actors:
			if (a.kind == "car" or a.kind == "truck" or a.kind == "bus" or a.kind == "van" or a.kind == "police") and a.lane == 0:
				lane0_after += 1
	ok = ok and lane0_after > 0
	report["ramp_lane_reserve"] = {"lane0_spawned_while_ramp_ahead": lane0_spawned, "other_lanes_spawned": others_spawned, "lane0_after_launch": lane0_after}
	checks["ramp_lane_reserved_until_launch"] = ok


# ------------------------------------------------------------ 9) 실제 램프 액터 흐름 (ramp 상승→정점→하강)

func _test_ramp_in_flow() -> void:
	var dt: float = 1.0 / 60.0
	var outcomes := {}
	var crashes: int = 0
	var cases: int = 0
	for speed in [26.0, 30.0, 34.0, 40.0, 48.0, 56.0]:
		for gap in [12.0, 18.0, 24.0, 28.0]:
			var sim := _make_sim(speed, dt)
			var a := _add_vehicle(sim, "car", gap + 2.0)   # 램프는 z=1.2 에서 발사된다
			var r := SimCore.Actor.new()
			r.kind = "ramp"
			r.lane = 0
			r.base_x = 0.0
			r.x = 0.0
			r.z = 1.2
			r.half_w = 1.45
			r.half_l = 2.2
			sim.actors.append(r)
			var res: String = _run(sim, a, dt, 3.0)
			cases += 1
			outcomes[res] = int(outcomes.get(res, 0)) + 1
			if res == "crash":
				crashes += 1
	report["ramp_in_flow"] = {"cases": cases, "crash": crashes, "outcomes": outcomes}
	checks["ramp_actor_flow_zero_crash"] = crashes == 0 and cases == 24
