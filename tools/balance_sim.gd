extends SceneTree
## 150판 하드 밸런스 시뮬레이션 — 실제 SimCore 규칙을 그대로 돌린다.
## 3개 봇 × 50판 = 150판/난이도. 보통(Bot B 평균 유저) 목표:
##   평균 최고콤보 2.5~6.0 · 7콤보 도달 10~25% · 100콤보+ 0% · 연료 80%+ 잔류 사망 0%
## 실행: godot --headless --path . --script res://tools/balance_sim.gd [-- <out.json>]

const DT := 1.0 / 30.0
const MAX_SECONDS := 300.0
const RUNS_PER_BOT := 50
const QUICK_RUNS_PER_BOT := 20

const BOT_IDS := ["A", "B", "C"]
const BOT_LABELS := {"A": "초보/랜덤", "B": "평균 유저", "C": "숙련 슬라롬"}
const BOT_CFG := {
	"A": {"hz": 3.0, "delay": 0.18, "look": 14.0, "graze": 0.0, "turbo": 0.15, "jump": 0.25, "safety": 15.0},
	"B": {"hz": 12.0, "delay": 0.20, "look": 26.0, "graze": 0.70, "turbo": 0.55, "jump": 0.55, "safety": 17.0},
	"C": {"hz": 20.0, "delay": 0.0, "look": 44.0, "graze": 0.95, "turbo": 0.9, "jump": 0.85, "safety": 21.0},
}

var _total_runs: int = 0


func _initialize() -> void:
	var args: Array = OS.get_cmdline_user_args()
	var out_path: String = "res://docs/balance-v1.json" if args.is_empty() else String(args[0])
	var report := {"generated_at": Time.get_datetime_string_from_system(), "runs_per_bot_normal": RUNS_PER_BOT, "runs_per_bot_other": QUICK_RUNS_PER_BOT, "difficulties": {}}
	var ok_all := true
	for diff_id in Difficulty.ORDER:
		var diff_res := {}
		var t0: int = Time.get_ticks_msec()
		var runs_n: int = RUNS_PER_BOT if diff_id == "normal" else QUICK_RUNS_PER_BOT
		for bot_id in BOT_IDS:
			var runs: Array = []
			for i in runs_n:
				var seed_v: int = 1000 + Difficulty.ORDER.find(diff_id) * 100000 + BOT_IDS.find(bot_id) * 1000 + i
				runs.append(_run_one(diff_id, bot_id, seed_v))
				_total_runs += 1
			diff_res[bot_id] = _summarize(runs)
		report["difficulties"][diff_id] = diff_res
		print("[%s] done in %.1fs" % [diff_id, float(Time.get_ticks_msec() - t0) / 1000.0])
	# 목표 판정 (보통 · Bot B)
	var nb: Dictionary = report["difficulties"]["normal"]["B"]
	var checks := {
		"avg_best_combo_2.5_6.0": float(nb["avg_best_combo"]) >= 2.5 and float(nb["avg_best_combo"]) <= 6.0,
		"combo7_rate_10_25": float(nb["rate_combo7"]) >= 0.10 and float(nb["rate_combo7"]) <= 0.25,
		"combo100_rate_0": float(nb["rate_combo100"]) <= 0.0001,
		"fuel80_death_rate_0": float(nb["rate_death_high_fuel"]) <= 0.0001,
	}
	for k in checks.keys():
		ok_all = ok_all and bool(checks[k])
	report["checks_normal_B"] = checks
	report["all_pass"] = ok_all

	print("\n===== 150-RUN BALANCE SIM (total %d runs) =====" % _total_runs)
	for diff_id in Difficulty.ORDER:
		for bot_id in BOT_IDS:
			var s: Dictionary = report["difficulties"][diff_id][bot_id]
			print("%-6s %s(%s): bestCombo avg %.2f | c7 %.0f%% | c100 %.1f%% | highFuelDeath %.1f%% | dist %.0fm | score %.0f | %.0fs | fuelDeath %.0f%% crashDeath %.0f%% | tank %.1f sport %.1f fever %.1f | stage avg %.2f" % [
				diff_id, bot_id, BOT_LABELS[bot_id], float(s["avg_best_combo"]), float(s["rate_combo7"]) * 100.0, float(s["rate_combo100"]) * 100.0,
				float(s["rate_death_high_fuel"]) * 100.0, float(s["avg_distance"]), float(s["avg_score"]), float(s["avg_duration"]),
				float(s["fuel_death_rate"]) * 100.0, float(s["crash_death_rate"]) * 100.0, float(s["avg_tank_uses"]), float(s["avg_sport_uses"]), float(s["avg_fever"]),
				float(s["avg_top_stage"])])
	print("checks(normal/B): ", checks, " ALL PASS = ", ok_all)
	var abs_path: String = out_path
	if out_path.begins_with("res://"):
		abs_path = ProjectSettings.globalize_path(out_path)
	var f := FileAccess.open(abs_path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(report, "  "))
		print("saved -> ", abs_path)
	quit(0 if ok_all else 1)


func _run_one(diff_id: String, bot_id: String, seed_value: int) -> Dictionary:
	var sim := SimCore.new()
	sim.setup(diff_id, seed_value)
	var cfg: Dictionary = BOT_CFG[bot_id]
	var hz: float = float(cfg["hz"])
	var delay: float = float(cfg["delay"])
	var look: float = float(cfg["look"])
	var graze_skill: float = float(cfg["graze"])
	var turbo_p: float = float(cfg["turbo"])
	var jump_p: float = float(cfg["jump"])
	var safety: float = float(cfg["safety"])
	var t: float = 0.0
	var next_think: float = 0.15
	var queued_time: float = -1.0
	var queued_steer: int = 0
	var queued_turbo: bool = false
	var queued_jump: bool = false
	var graze_until: float = -1.0
	var graze_lane: int = 0

	# 초반 가속 구간은 판단 없이 직진
	while sim.status == "play" and t < MAX_SECONDS:
		t += DT
		if t >= next_think:
			next_think = t + 1.0 / hz
			var gap_cur: float = _lane_gap(sim, sim.lane, look)
			var safe: float = minf(safety, 8.0 + sim.speed * 0.28)
			# 1) 위험 회피
			if gap_cur < safe:
				var best_dir: int = _best_avoid_dir(sim, sim.lane, look)
				if best_dir != 0:
					queued_steer = best_dir
					queued_time = t + delay
			elif t > graze_until and graze_skill > 0.0 and rng_chance(seed_value, sim.elapsed, graze_skill * 0.22):
				# 2) 근접 추월 시도: 옆 차로에 막 지나가는 차가 있으면 그 차로로
				var g := _graze_target(sim)
				if g != 0 and _lane_safe_now(sim, sim.lane + g):
					graze_lane = sim.lane + g
					graze_until = t + 0.55
					queued_steer = g
					queued_time = t + delay
				elif g == 0:
					# 아직 지나가는 차 쪽으로 붙어 있으면 유지
					pass
			# 3) 점프 (정면 충돌 직전)
			if gap_cur < 0.6 + sim.speed * 0.08 and sim.grounded:
				queued_jump = true
				queued_time = minf(queued_time, t + delay) if queued_time > 0.0 else t + delay
			# 4) 터보 (앞이 트여 있을 때)
			if sim.turbo >= 2 and gap_cur > 30.0 and sim.boost <= 0.0 and rng_chance(seed_value, sim.elapsed + 0.37, turbo_p * 0.35):
				queued_turbo = true
		# 대기 큐 실행
		if queued_time > 0.0 and t >= queued_time:
			if queued_steer != 0:
				sim.request_steer(queued_steer)
			if queued_jump:
				sim.request_jump()
			if queued_turbo:
				sim.request_turbo()
			queued_steer = 0
			queued_jump = false
			queued_turbo = false
			queued_time = -1.0
		sim.step(DT)

	var res := {
		"best_combo": sim.combo_best, "top_stage": sim.top_stage, "distance": sim.distance, "score": sim.score_value(),
		"duration": sim.elapsed, "fuel": sim.fuel, "death_reason": sim.death_reason, "death_fuel": sim.death_fuel,
		"death_by_crash": sim.death_by_crash, "tank_uses": sim.tank_uses, "sport_uses": sim.sport_uses,
		"fever": sim.fever_count, "graze": sim.graze_count, "passes": sim.passes, "gold": sim.gold, "max_speed": sim.max_speed,
		"timeout": sim.status == "play",
	}
	return res


func rng_chance(seed_v: int, elapsed: float, p: float) -> bool:
	if p <= 0.0:
		return false
	var v: float = fposmod(sin(float(seed_v) * 12.9898 + floor(elapsed * 10.0) * 78.233) * 43758.5453, 1.0)
	return v < p


func _is_vehicle(kind: String) -> bool:
	return kind == "car" or kind == "truck" or kind == "bus" or kind == "van" or kind == "police"


func _lane_gap(sim: SimCore, lane: int, look: float) -> float:
	var lx: float = float(lane) * Road.LANE_W
	var best: float = look
	for a in sim.actors:
		if not a.alive or a.scored or a.fly > 0.0:
			continue
		if not _is_vehicle(a.kind):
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


func _lane_safe_now(sim: SimCore, lane: int) -> bool:
	if lane < Road.LANE_MIN or lane > Road.LANE_MAX:
		return false
	return _lane_gap(sim, lane, 26.0) > 13.0


func _best_avoid_dir(sim: SimCore, cur: int, look: float) -> int:
	var best_lane: int = cur
	var best_gap: float = _lane_gap(sim, cur, look)
	for dist in [1, 2]:
		for sign_v in [-1, 1]:
			var l: int = cur + sign_v * dist
			if l < Road.LANE_MIN or l > Road.LANE_MAX:
				continue
			# 경유 차로가 지금 막혀 있으면 스킵
			var path_ok: bool = true
			for k in range(1, dist):
				if _lane_gap(sim, cur + sign_v * k, 8.0) < 3.0:
					path_ok = false
			if not path_ok:
				continue
			var g: float = _lane_gap(sim, l, look)
			if g > best_gap + 5.0 or (g > best_gap and best_gap < 12.0):
				best_gap = g
				best_lane = l
	if best_lane == cur:
		return 0
	return 1 if best_lane > cur else -1


## 옆 차로에서 지금 막 지나가는/지나갈 차량이 있으면 그 방향(-1/0/1)
func _graze_target(sim: SimCore) -> int:
	for sign_v in [-1, 1]:
		var l: int = sim.lane + sign_v
		if l < Road.LANE_MIN or l > Road.LANE_MAX:
			continue
		var lx: float = float(l) * Road.LANE_W
		for a in sim.actors:
			if not a.alive or a.scored or a.fly > 0.0 or not _is_vehicle(a.kind):
				continue
			if absf(a.base_x - lx) > 1.0:
				continue
			if a.z > 2.0 and a.z < 16.0:
				return sign_v
	return 0


func _summarize(runs: Array) -> Dictionary:
	var n: int = runs.size()
	var sum_combo: float = 0.0
	var sum_dist: float = 0.0
	var sum_score: float = 0.0
	var sum_dur: float = 0.0
	var sum_stage: float = 0.0
	var sum_tank: float = 0.0
	var sum_sport: float = 0.0
	var sum_fever: float = 0.0
	var sum_gold: float = 0.0
	var c7: int = 0
	var c100: int = 0
	var high_fuel_death: int = 0
	var fuel_death: int = 0
	var crash_death: int = 0
	var max_combo: int = 0
	var timeouts: int = 0
	for r in runs:
		var rr: Dictionary = r
		sum_combo += float(rr["best_combo"])
		sum_dist += float(rr["distance"])
		sum_score += float(rr["score"])
		sum_dur += float(rr["duration"])
		sum_stage += float(rr["top_stage"])
		sum_tank += float(rr["tank_uses"])
		sum_sport += float(rr["sport_uses"])
		sum_fever += float(rr["fever"])
		sum_gold += float(rr["gold"])
		max_combo = maxi(max_combo, int(rr["best_combo"]))
		if int(rr["best_combo"]) >= 7:
			c7 += 1
		if int(rr["best_combo"]) >= 100:
			c100 += 1
		var ended: bool = not bool(rr["timeout"])
		if ended and String(rr["death_reason"]) == "fuel":
			fuel_death += 1
		elif ended and String(rr["death_reason"]) == "crash":
			crash_death += 1
		if ended and float(rr["death_fuel"]) > 80.0:
			high_fuel_death += 1
		if not ended:
			timeouts += 1
	return {
		"runs": n,
		"avg_best_combo": snappedf(sum_combo / float(n), 0.01),
		"max_best_combo": max_combo,
		"rate_combo7": snappedf(float(c7) / float(n), 0.001),
		"rate_combo100": snappedf(float(c100) / float(n), 0.001),
		"rate_death_high_fuel": snappedf(float(high_fuel_death) / float(n), 0.001),
		"fuel_death_rate": snappedf(float(fuel_death) / float(n), 0.001),
		"crash_death_rate": snappedf(float(crash_death) / float(n), 0.001),
		"avg_distance": roundf(sum_dist / float(n)),
		"avg_score": roundf(sum_score / float(n)),
		"avg_duration": roundf(sum_dur / float(n)),
		"avg_top_stage": snappedf(sum_stage / float(n), 0.01),
		"avg_tank_uses": snappedf(sum_tank / float(n), 0.01),
		"avg_sport_uses": snappedf(sum_sport / float(n), 0.01),
		"avg_fever": snappedf(sum_fever / float(n), 0.01),
		"avg_gold": snappedf(sum_gold / float(n), 0.1),
		"rate_timeout": snappedf(float(timeouts) / float(n), 0.001),
	}
