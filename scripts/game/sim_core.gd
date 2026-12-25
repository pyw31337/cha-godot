class_name SimCore
extends RefCounted
## 박서준 차차차 v1 — 게임 규칙 단일 엔진 (렌더/입력과 분리).
## RaceScene(실플레이)과 tools/balance_sim.gd(150판 밸런스 시뮬)이 같은 코드를 돌린다.
## 좌표: s = 전진 거리(m), x = 차로 중심 기준 좌우(m), 액터 z = 플레이어 기준 앞 거리(m, 음수=뒤)

class Actor:
	var kind: String = "car"
	var lane: int = 0
	var x: float = 0.0
	var z: float = 60.0
	var y: float = 0.0
	var alive: bool = true
	var scored: bool = false
	var passed: bool = false
	var fly: float = 0.0
	var fly_vy: float = 0.0
	var fly_vx: float = 0.0
	var fly_vz: float = 0.0
	var fly_spin: float = 0.0
	var fly_angle: float = 0.0
	var min_gap: float = 999.0
	var color: int = 0
	var variant: int = 0
	var half_w: float = 0.95
	var half_l: float = 2.15
	var bob: float = 0.0
	var base_x: float = 0.0
	# ---- 3D 히트박스(실측 치수 기반) ----
	var real_w: float = 1.82
	var real_l: float = 4.30
	var height: float = 1.53
	var hit_half_w: float = 0.79
	var hit_half_l: float = 1.87
	var clear_h: float = 1.33
	var over_air: bool = false


signal _dummy

const GRAVITY := 27.0
const JUMP_V := 10.4
const PLAYER_HALF_W := 1.0
const PLAYER_HALF_L := 2.5

## ---- 3D 충돌 판정 상수 (v1.0.1) ----
## 플레이어 GV80 실측 치수(m, gv80_builder 메시 기준)
const PLAYER_W := 1.97
const PLAYER_L := 4.94
const PLAYER_H := 1.725
## 차종별 실측 치수(m, traffic_factory 메시 기준): 폭 w · 길이 l · 지붕 높이 h
const VEHICLE_DIMS := {
	"car": {"w": 1.82, "l": 4.30, "h": 1.53},
	"police": {"w": 1.82, "l": 4.30, "h": 1.68},
	"van": {"w": 1.88, "l": 4.72, "h": 1.91},
	"truck": {"w": 2.24, "l": 5.98, "h": 3.05},
	"bus": {"w": 2.45, "l": 8.80, "h": 2.97},
}
## 공정 히트박스: 시각 메시보다 안쪽으로 축소(좌우 각 0.12m · 앞뒤 각 0.28m)
const HIT_INSET_X := 0.12
const HIT_INSET_Z := 0.28
const PLAYER_HIT_HALF_W := 0.865   # PLAYER_W * 0.5 - HIT_INSET_X
const PLAYER_HIT_HALF_L := 2.19    # PLAYER_L * 0.5 - HIT_INSET_Z
## 지붕 통과 유예: 플레이어 바닥(y)이 (차고 - 0.20m) 이상이면 지붕 위 통과로 인정
const ROOF_FORGIVE_Y := 0.20
## 공중 통과(에어 패스 / 점프 오버) 보너스 — 콤보·피버 게이지는 적립하지 않는다
const OVERHEAD_BONUS := 200
## 램프 발사 수직 속도(웹 v6 원본 16.2/17.5 기준, 저속 체공 여유 보정) — 평지 체공 ~1.23s · 배럴롤 ~1.32s
const RAMP_VY := 16.6
const RAMP_ROLL_VY := 17.8

var diff: Dictionary = {}
var diff_id: String = "normal"
var rng := RandomNumberGenerator.new()
var tuning: Dictionary = Difficulty.TUNING

var status: String = "play"
var elapsed: float = 0.0
var distance: float = 0.0
var speed: float = 24.0
var fuel: float = 100.0
var x: float = 0.0
var lane: int = 0
var y: float = 0.0
var vy: float = 0.0
var grounded: bool = true
var air_time: float = 0.0
var stun: float = 0.0
var invuln: float = 0.0
var nod: float = 0.0
var crash_shake: float = 0.0

var points: int = 0
var gold: int = 0
var passes: int = 0
var smashes: int = 0
var combo: int = 0
var combo_best: int = 0
var combo_left: float = 0.0
var combo_timer_max: float = 2.3
var combo_pulse: float = 0.0
var stage: int = 0
var stage_t: float = 0.0

var fever: bool = false
var fever_t: float = 0.0
var fever_gauge: float = 0.0
var fever_done_in_streak: bool = false
var fever_mix: float = 0.0

var turbo: int = 3
var turbo_t: float = 0.0
var boost: float = 0.0

var tank_t: float = 0.0
var tank_cd_t: float = 0.0
var tank_cd_m: float = 0.0
var sport_t: float = 0.0
var sport_cd_t: float = 0.0
var sport_cd_m: float = 0.0
var cannon_cd: float = 0.0
var tank_uses: int = 0
var sport_uses: int = 0
var fuel_cans: int = 0

var stunt: String = ""
var stunt_t: float = 0.0
var stunt_dur: float = 0.0
var stunt_roll: float = 0.0
var flip: float = 0.0
var spin_yaw: float = 0.0

var jump_buffer: float = 0.0
var coyote: float = 0.0
var air_via_ramp: bool = false
var lane_change_t: float = 99.0
var pending_steer: int = 0
var steer_buffer_t: float = 0.0

var next_cp: float = 420.0
var checkpoints: int = 0
var next_spawn: float = 46.0
var next_tank_at: float = 400.0
var next_sport_at: float = 330.0
var next_ramp_at: float = 170.0
var spawn_count: int = 0

var death_reason: String = ""
var death_fuel: float = 100.0
var death_by_crash: bool = false
var fuel_burned: float = 0.0
var fuel_gained: float = 0.0
var max_speed: float = 0.0
var top_stage: int = 0
var fever_count: int = 0
var graze_count: int = 0

var actors: Array[Actor] = []
var events: Array[Dictionary] = []


func setup(difficulty_id: String, seed_value: int = 0) -> void:
	diff_id = difficulty_id
	diff = Difficulty.preset(difficulty_id)
	if seed_value != 0:
		rng.seed = seed_value
	else:
		rng.randomize()
	reset()


func reset() -> void:
	status = "play"
	elapsed = 0.0
	distance = 0.0
	speed = 24.0
	fuel = 100.0
	x = 0.0
	lane = 0
	y = 0.0
	vy = 0.0
	grounded = true
	air_time = 0.0
	stun = 0.0
	invuln = 0.0
	nod = 0.0
	crash_shake = 0.0
	points = 0
	gold = 0
	passes = 0
	smashes = 0
	combo = 0
	combo_best = 0
	combo_left = 0.0
	combo_timer_max = float(diff["combo_time"])
	combo_pulse = 0.0
	stage = 0
	stage_t = 0.0
	fever = false
	fever_t = 0.0
	fever_gauge = 0.0
	fever_done_in_streak = false
	fever_mix = 0.0
	turbo = int(tuning["turbo_max"])
	turbo_t = 0.0
	boost = 0.0
	tank_t = 0.0
	tank_cd_t = 0.0
	tank_cd_m = 0.0
	sport_t = 0.0
	sport_cd_t = 0.0
	sport_cd_m = 0.0
	cannon_cd = 0.0
	tank_uses = 0
	sport_uses = 0
	fuel_cans = 0
	stunt = ""
	stunt_t = 0.0
	stunt_dur = 0.0
	stunt_roll = 0.0
	flip = 0.0
	spin_yaw = 0.0
	jump_buffer = 0.0
	coyote = 0.0
	air_via_ramp = false
	lane_change_t = 99.0
	pending_steer = 0
	steer_buffer_t = 0.0
	next_cp = float(tuning["checkpoint_gap"])
	checkpoints = 0
	next_spawn = 46.0
	next_tank_at = 380.0 + rng.randf() * 120.0
	next_sport_at = 300.0 + rng.randf() * 100.0
	next_ramp_at = 160.0 + rng.randf() * 50.0
	spawn_count = 0
	death_reason = ""
	death_fuel = 100.0
	death_by_crash = false
	fuel_burned = 0.0
	fuel_gained = 0.0
	max_speed = speed
	top_stage = 0
	fever_count = 0
	graze_count = 0
	actors.clear()
	events.clear()


# ------------------------------------------------------------ 입력

func request_steer(dir: int) -> void:
	if dir == 0:
		return
	var next_lane: int = clampi(lane + dir, Road.LANE_MIN, Road.LANE_MAX)
	if next_lane != lane:
		lane = next_lane
		lane_change_t = 0.0
		events.append({"type": "lane", "dir": dir})
	else:
		pending_steer = dir
		steer_buffer_t = 0.16


func request_jump() -> void:
	if grounded or coyote > 0.0:
		_do_jump()
	else:
		jump_buffer = 0.14


func request_turbo() -> void:
	if turbo <= 0 or boost > 0.0 or status != "play":
		return
	_do_turbo()


func _do_jump() -> void:
	vy = JUMP_V
	grounded = false
	coyote = 0.0
	jump_buffer = 0.0
	air_via_ramp = false
	y = maxf(y, 0.02)
	events.append({"type": "jump"})


func _do_turbo() -> void:
	turbo -= 1
	boost = float(tuning["turbo_time"])
	speed = maxf(speed, 42.0)
	points += 50
	events.append({"type": "turbo"})


# ------------------------------------------------------------ 메인 스텝

func step(dt: float) -> void:
	events.clear()
	if status != "play":
		return
	elapsed += dt
	combo_pulse = maxf(0.0, combo_pulse - dt * 3.0)
	if stun > 0.0:
		stun = maxf(0.0, stun - dt)
	if invuln > 0.0:
		invuln = maxf(0.0, invuln - dt)
	if nod > 0.0:
		nod = maxf(0.0, nod - dt * 3.2)
	if crash_shake > 0.0:
		crash_shake = maxf(0.0, crash_shake - dt)
	if steer_buffer_t > 0.0:
		steer_buffer_t -= dt
		if steer_buffer_t <= 0.0:
			pending_steer = 0
	if jump_buffer > 0.0:
		jump_buffer -= dt
		if jump_buffer <= 0.0:
			jump_buffer = 0.0
	lane_change_t += dt
	if combo_left > 0.0:
		combo_left -= dt
		if combo_left <= 0.0:
			_end_combo_streak(false)

	if boost > 0.0:
		boost = maxf(0.0, boost - dt)
	if fever:
		fever_t -= dt
		if fever_t <= 0.0:
			fever = false
			events.append({"type": "fever_end"})
	if tank_t > 0.0:
		tank_t -= dt
		if tank_t <= 0.0:
			tank_t = 0.0
			tank_cd_t = float(tuning["tank_cooldown_sec"])
			tank_cd_m = float(tuning["tank_cooldown_m"])
			events.append({"type": "tank_end"})
		cannon_cd -= dt
		if cannon_cd <= 0.0:
			cannon_cd = 0.48
			_fire_cannon()
	if tank_cd_t > 0.0:
		tank_cd_t = maxf(0.0, tank_cd_t - dt)
	if tank_cd_m > 0.0:
		tank_cd_m = maxf(0.0, tank_cd_m - speed * dt)
	if sport_t > 0.0:
		sport_t -= dt
		if sport_t <= 0.0:
			sport_t = 0.0
			sport_cd_t = float(tuning["sport_cooldown_sec"])
			sport_cd_m = float(tuning["sport_cooldown_m"])
			events.append({"type": "sport_end"})
	if sport_cd_t > 0.0:
		sport_cd_t = maxf(0.0, sport_cd_t - dt)
	if sport_cd_m > 0.0:
		sport_cd_m = maxf(0.0, sport_cd_m - speed * dt)

	# 터보 충전 (3.6초마다 1칸, 최대 3)
	if turbo < int(tuning["turbo_max"]) and boost <= 0.0:
		turbo_t += dt
		if turbo_t >= 3.6:
			turbo_t = 0.0
			turbo += 1
			events.append({"type": "turbo_charge"})

	# 스턴트 회전 진행
	if stunt != "":
		stunt_t += dt
		var p: float = clampf(stunt_t / maxf(0.01, stunt_dur), 0.0, 1.0)
		match stunt:
			"barrel":
				flip = p * TAU
			"cork":
				spin_yaw = p * TAU * 0.25
				flip = p * TAU
			"flat":
				spin_yaw = p * TAU
		if p >= 1.0 and grounded:
			finish_stunt()
	elif not grounded:
		flip = lerp_angle(flip, 0.0, 0.2) if absf(spin_yaw) < 0.01 else flip

	# 차선 추종
	var target_x: float = float(lane) * Road.LANE_W
	var snap: float = float(diff["lane_snap"])
	x += (target_x - x) * (1.0 - exp(-snap * dt))

	# 점프 물리
	if not grounded:
		vy -= GRAVITY * dt
		y += vy * dt
		air_time += dt
		if y <= 0.0:
			_land()
	else:
		coyote = 0.0
		air_time = 0.0

	# 속도
	var cruise: float = minf(56.0, 26.0 + distance * 0.0095)
	var target: float = cruise
	if fever:
		target *= float(tuning["fever_speed_mult"])
	if boost > 0.0:
		target = maxf(target, minf(66.0, cruise * float(tuning["turbo_speed_mult"])))
	if tank_t > 0.0:
		target = maxf(target, cruise * 1.16)
	if sport_t > 0.0:
		target = maxf(target, minf(68.0, cruise * 1.5))
	var accel: float = 2.9
	if boost > 0.0:
		accel = 4.4
	if sport_t > 0.0:
		accel = 5.6
	if stun > 0.0:
		target *= 0.3
		accel = 1.25
	else:
		target *= 1.0 - 0.35 * float(tuning["speed_pressure_max"]) * stage_pressure()
	speed += (target - speed) * (1.0 - exp(-accel * dt))
	max_speed = maxf(max_speed, speed)

	# 연료
	var burn_mult: float = 1.0
	if boost > 0.0:
		burn_mult = 1.55
	elif fever or tank_t > 0.0 or sport_t > 0.0:
		burn_mult = 0.62
	var burn: float = dt * (float(tuning["burn_base"]) + speed * float(tuning["burn_speed"])) * burn_mult * float(diff["fuel_burn"])
	fuel_burned += minf(fuel, burn)
	fuel -= burn
	if fuel <= 0.0:
		fuel = 0.0
		_game_over("fuel")
		return

	# 전진 + 액터 업데이트 (터널링 방지 서브스텝)
	var total: float = speed * dt
	var sub: int = maxi(1, int(ceil(total / 0.8)))
	var step_d: float = total / float(sub)
	for _i in sub:
		distance += step_d
		_update_actors(step_d, dt / float(sub))
		if status != "play":
			return

	# 체크포인트 / 픽업 / 램프 / 스폰
	if distance >= next_cp:
		_checkpoint()
	if distance >= next_tank_at:
		if tank_cd_t <= 0.0 and tank_cd_m <= 0.0 and tank_t <= 0.0 and sport_t <= 0.0:
			_spawn_pickup("tank")
			next_tank_at = distance + (700.0 + rng.randf() * 250.0) * float(diff["powerup_gap"])
		else:
			next_tank_at = distance + 40.0
	if distance >= next_sport_at:
		if sport_cd_t <= 0.0 and sport_cd_m <= 0.0 and tank_t <= 0.0 and sport_t <= 0.0:
			_spawn_pickup("sport")
			next_sport_at = distance + (380.0 + rng.randf() * 160.0) * float(diff["powerup_gap"])
		else:
			next_sport_at = distance + 40.0
	if distance >= next_ramp_at:
		_spawn_ramp()
		next_ramp_at = distance + (210.0 + rng.randf() * 90.0) * float(diff["powerup_gap"])
	if distance >= next_spawn:
		_spawn_group()
		var base: float = (21.0 if distance < 260.0 else 29.0) * float(diff["spawn_base"])
		var spacing: float = maxf(11.0, base - speed * 0.2)
		next_spawn = distance + spacing

	# 분위기 보간값
	var target_zero: float = 0.0
	if stage >= 5:
		target_zero = clampf(float(stage - 4) / 2.0, 0.0, 1.0)
	if fever:
		target_zero = maxf(target_zero, 0.85)
	fever_mix += (target_zero - fever_mix) * (1.0 - exp(-2.4 * dt))


func stage_pressure() -> float:
	return clampf(float(stage) / 7.0, 0.0, 1.0)


# ------------------------------------------------------------ 액터 업데이트

func _update_actors(step_d: float, sub_dt: float) -> void:
	var traffic_rel: float = float(diff["traffic_rel"]) * (1.0 - float(tuning["speed_pressure_max"]) * stage_pressure())
	var invincible_now: bool = tank_t > 0.0 or sport_t > 0.0 or boost > 0.0 or stunt != ""
	for a in actors:
		if not a.alive:
			continue
		if a.kind == "car" or a.kind == "truck" or a.kind == "bus" or a.kind == "van" or a.kind == "police":
			if a.fly > 0.0:
				# 맞아서 날아가는 차량
				a.fly -= sub_dt
				a.fly_vy -= 24.0 * sub_dt
				a.y += a.fly_vy * sub_dt
				a.z += a.fly_vz * sub_dt
				a.base_x += a.fly_vx * sub_dt
				a.fly_angle += a.fly_spin * sub_dt
				if a.y < 0.0 and a.fly_vy < 0.0:
					a.y = 0.0
					a.fly_vy = -a.fly_vy * 0.45
					a.fly_vx *= 0.6
					a.fly_vz *= 0.6
					a.fly_spin *= 0.7
				if a.fly <= 0.0:
					a.alive = false
				continue
			a.z -= step_d * traffic_rel
			# 근접 판정: 나란히 지나가는 동안 최소 간격 기록
			if absf(a.z) <= 2.4:
				var gap_now: float = absf(a.base_x - x)
				if gap_now < a.min_gap:
					a.min_gap = gap_now
			var z_hit: float = PLAYER_HIT_HALF_L + a.hit_half_l
			var exit_z: float = maxf(3.4, z_hit) + 0.05
			# ---- 3D 접촉 판정: 정면 추돌 / 지붕 착지 스매시 / 공중 통과(오버헤드) / 옆 스침 ----
			if not a.scored:
				var contact: String = classify_contact(a)
				if contact == "overhead":
					# 공중에서 지붕 위 통과 중 — 충돌 아님. 무적/묘기 중에만 기존처럼 스매시
					a.over_air = true
					if tank_t > 0.0 or boost > 0.0 or sport_t > 0.0:
						_handle_vehicle_contact(a, false)
					elif stunt != "":
						_handle_vehicle_contact(a, true)
				elif contact == "roof":
					# 지붕 위를 지나다 다시 내려앉음 → 점프 스매시
					_handle_vehicle_contact(a, true)
				elif contact == "crash":
					_handle_vehicle_contact(a, false)
				if status != "play":
					return
				if not a.scored and a.over_air and a.z < -z_hit:
					# 지붕 위를 완전히 벗어나 통과 → 에어 패스 / 점프 오버 보너스
					_judge_overhead_pass(a)
			# 완전히 지나간 뒤: 근접 추월 / 추월 보상
			if not a.scored and a.z < -exit_z:
				if invincible_now or (float(tuning["invincible_no_combo"]) and invincible_now):
					a.scored = true
					a.passed = true
					points += 30
					passes += 1
					events.append({"type": "pass", "x": a.base_x - x, "kind": a.kind})
				else:
					_judge_pass(a)
			if a.z < -12.0:
				a.alive = false
		elif a.kind == "coin" or a.kind == "fuel" or a.kind == "tank" or a.kind == "sport":
			a.z -= step_d
			a.bob += sub_dt
			if not a.scored and absf(a.z) < 2.2 and absf(a.base_x - x) < 1.75 and (a.kind == "coin" or true):
				if a.kind != "coin" or y < 2.2:
					_collect(a)
			if a.z < -8.0:
				a.alive = false
		elif a.kind == "ramp" or a.kind == "ramp_roll":
			a.z -= step_d
			if not a.scored and a.z <= 0.4 and a.z > -2.6 and absf(a.base_x - x) < 1.55 and grounded:
				a.scored = true
				_launch_ramp(a)
			if a.z < -8.0:
				a.alive = false


## 차량과의 3D 접촉을 XZ 히트박스(시각 메시보다 안쪽) + Y축 지붕 높이로 분류한다.
##   "none"     — 히트박스 접촉 없음
##   "graze"    — 시각 차폭만 스치는 옆 접촉(고체 히트박스는 비껴감) → 충돌 아님
##   "overhead" — 공중에서 지붕 위 통과(y ≥ 차고 - 유예) → 충돌 아님
##   "roof"     — 공중에서 내려앉아 지붕에 닿음 → 점프 스매시 (over_air 는 호출자가 세팅)
##   "crash"    — 차고보다 낮은 높이로 차체에 정면 충돌
func classify_contact(a: Actor) -> String:
	if absf(a.z) >= PLAYER_HIT_HALF_L + a.hit_half_l:
		return "none"
	var dx: float = absf(a.base_x - x)
	if dx < PLAYER_HIT_HALF_W + a.hit_half_w:
		if y >= a.clear_h:
			return "overhead"
		return "roof" if a.over_air else "crash"
	if dx < PLAYER_W * 0.5 + a.real_w * 0.5:
		return "graze"
	return "none"


## 지붕 위를 공중으로 통과한 보너스 — 콤보·피버 게이지 적립 없음
func _judge_overhead_pass(a: Actor) -> void:
	a.scored = true
	a.passed = true
	passes += 1
	points += OVERHEAD_BONUS
	events.append({"type": "overhead", "kind": a.kind, "x": a.base_x - x, "z": a.z,
		"via": "ramp" if air_via_ramp else "jump", "clear": y - a.clear_h})


func _handle_vehicle_contact(a: Actor, overhead: bool) -> void:
	var pts: int = 950 if (a.kind == "truck" or a.kind == "bus") else (750 if a.kind == "police" else 700)
	if tank_t > 0.0:
		a.scored = true
		a.passed = true
		_launch_actor(a, 1.0, true)
		smashes += 1
		points += pts + 200
		events.append({"type": "smash", "kind": "tank", "x": a.base_x - x, "z": a.z})
		_domino(a)
		return
	if boost > 0.0 or sport_t > 0.0:
		a.scored = true
		a.passed = true
		_launch_actor(a, 0.8, false)
		smashes += 1
		points += pts
		events.append({"type": "smash", "kind": "boost", "x": a.base_x - x, "z": a.z})
		return
	if overhead:
		# 공중에서 지붕으로 내려앉음 → 점프 스매시
		a.scored = true
		a.passed = true
		_launch_actor(a, 0.7, false)
		smashes += 1
		points += pts
		events.append({"type": "smash", "kind": "jump", "x": a.base_x - x, "z": a.z})
		return
	if invuln > 0.0 or stunt != "":
		return
	# ---- 정면 충돌 (내 차는 절대 구르지 않는다: roll = 0 고정) ----
	stunt = ""
	stunt_t = 0.0
	flip = 0.0
	spin_yaw = 0.0
	a.scored = true
	a.passed = true
	_launch_actor(a, 1.0, false)
	var heavy: bool = a.kind == "truck" or a.kind == "bus"
	var had_combo: bool = combo > 0
	var hit: float = (24.0 if heavy else (17.0 if a.kind == "police" else 15.0)) * float(diff["crash_fuel"]) * float(tuning["crash_fuel_scale"])
	var fuel_before: float = fuel
	fuel = maxf(0.0, fuel - hit)
	speed = maxf(4.0, speed * (0.18 if heavy else 0.16))
	stun = 0.5
	invuln = 0.62
	crash_shake = 0.5
	nod = 1.0
	grounded = true
	y = 0.0
	vy = 0.0
	spin_yaw = 0.0
	flip = 0.0
	combo = 0
	combo_left = 0.0
	stage = 0
	top_stage = maxi(top_stage, 0)
	if fever:
		fever = false
		fever_t = 0.0
	fever_gauge = 0.0
	fever_done_in_streak = false
	events.append({"type": "crash", "heavy": heavy, "x": a.base_x - x, "had_combo": had_combo, "fuel_before": fuel_before})
	if fuel <= 0.0:
		death_by_crash = true
		_game_over("crash")


func _launch_actor(a: Actor, power: float, chain: bool) -> void:
	a.fly = 1.15 + rng.randf() * 0.3
	a.fly_vy = (9.2 + rng.randf() * 3.6 + minf(4.0, speed * 0.07)) * power
	a.fly_vz = (14.0 + speed * 0.30 + rng.randf() * 7.0) * power
	var dir_x: float = 1.0 if a.base_x >= x else -1.0
	a.fly_vx = dir_x * (5.0 + rng.randf() * 5.0) * power
	a.fly_spin = (1.0 if rng.randf() < 0.5 else -1.0) * (9.0 + rng.randf() * 5.0) * power
	a.y = 0.15
	if chain:
		events.append({"type": "launch", "x": a.base_x - x, "z": a.z, "big": power > 1.2})


func _domino(center: Actor) -> void:
	for b in actors:
		if b == center or not b.alive or b.fly > 0.0:
			continue
		if not (b.kind == "car" or b.kind == "truck" or b.kind == "bus" or b.kind == "van" or b.kind == "police"):
			continue
		if b.scored:
			continue
		if absf(b.base_x - center.base_x) < 3.4 and absf(b.z - center.z) < 5.5:
			b.scored = true
			b.passed = true
			_launch_actor(b, 1.3, true)
			smashes += 1
			points += 400
	events.append({"type": "domino", "x": center.base_x - x, "z": center.z})


func _fire_cannon() -> void:
	# 같은 차로(또는 가장 가까운 차로) 앞차를 향해 포탄 → 맞으면 도미노 비산 (콤보 미적립)
	var best: Actor = null
	var best_z: float = 90.0
	for a in actors:
		if not a.alive or a.scored or a.fly > 0.0:
			continue
		if not (a.kind == "car" or a.kind == "truck" or a.kind == "bus" or a.kind == "van" or a.kind == "police"):
			continue
		if absf(a.base_x - x) > 1.8:
			continue
		if a.z > 1.0 and a.z < best_z:
			best_z = a.z
			best = a
	events.append({"type": "cannon"})
	if best != null:
		best.scored = true
		best.passed = true
		_launch_actor(best, 1.4, true)
		smashes += 1
		points += 600
		_domino(best)
		events.append({"type": "explode", "x": best.base_x - x, "z": best.z})


func _judge_pass(a: Actor) -> void:
	a.scored = true
	a.passed = true
	passes += 1
	var gap: float = a.min_gap
	var hit: float = Road.LANE_W * (0.62 if (a.kind == "truck" or a.kind == "bus") else 0.48)
	var combo_scale: float = float(tuning["graze_combo_scale"][Difficulty.combo_bracket(combo)])
	var close: float = hit + Road.LANE_W * float(tuning["graze_factor"]) * float(diff["graze_width"]) * combo_scale
	if gap <= hit or gap > close:
		points += 30
		events.append({"type": "pass", "x": a.base_x - x, "kind": a.kind})
		return
	# 근접 추월 (아슬아슬!)
	var tightness: float = clampf(1.0 - (gap - hit) / maxf(0.01, close - hit), 0.0, 1.0)
	graze_count += 1
	points += 100
	var razor: bool = tightness >= 0.68
	if razor:
		points += 120
	var slice: bool = combo <= 4 and lane_change_t <= 0.5
	if slice:
		points += 80
	events.append({"type": "graze", "x": a.base_x - x, "tightness": tightness, "razor": razor, "slice": slice})
	_add_combo(tightness)


func _add_combo(tightness: float) -> void:
	combo += 1
	combo_pulse = 1.0
	combo_best = maxi(combo_best, combo)
	combo_timer_max = Difficulty.combo_timer_for(combo, float(diff["combo_time"]))
	combo_left = combo_timer_max
	var new_stage: int = Difficulty.stage_for_combo(combo)
	if new_stage != stage:
		stage = new_stage
		top_stage = maxi(top_stage, stage)
		events.append({"type": "stage", "stage": stage, "combo": combo})
	events.append({"type": "combo", "combo": combo, "tightness": tightness})
	if not fever:
		fever_gauge = minf(100.0, fever_gauge + float(tuning["fever_gain_base"]) + tightness * float(tuning["fever_gain_tight"]))
		if combo >= int(tuning["fever_arm"]) and not fever_done_in_streak:
			_start_fever()
		elif fever_gauge >= 100.0 and not fever_done_in_streak:
			_start_fever()


func _start_fever() -> void:
	fever = true
	fever_t = float(tuning["fever_max_dur"])
	fever_done_in_streak = true
	fever_count += 1
	points += 300
	events.append({"type": "fever_start"})


func _end_combo_streak(by_crash: bool) -> void:
	var had: int = combo
	combo = 0
	combo_left = 0.0
	stage = 0
	fever_done_in_streak = false
	if fever:
		fever = false
		fever_t = 0.0
		events.append({"type": "fever_end"})
	if had > 0:
		events.append({"type": "combo_end", "by_crash": by_crash, "combo": had})


func _collect(a: Actor) -> void:
	a.scored = true
	a.alive = false
	match a.kind:
		"coin":
			gold += 1
			points += 60
			events.append({"type": "coin", "x": a.base_x - x, "z": a.z})
		"fuel":
			var before: float = fuel
			fuel = minf(100.0, fuel + float(tuning["fuel_can_amount"]))
			fuel_gained += fuel - before
			fuel_cans += 1
			events.append({"type": "fuel", "x": a.base_x - x})
		"tank":
			tank_t = float(tuning["tank_time"])
			tank_uses += 1
			turbo = mini(int(tuning["turbo_max"]), turbo + 1)
			events.append({"type": "pickup_tank"})
		"sport":
			sport_t = float(tuning["sport_time"])
			sport_uses += 1
			events.append({"type": "pickup_sport"})


func _launch_ramp(a: Actor) -> void:
	var roll: bool = a.kind == "ramp_roll"
	vy = RAMP_ROLL_VY if roll else RAMP_VY
	grounded = false
	y = maxf(y, 0.05)
	air_time = 0.0
	air_via_ramp = true
	points += 150
	events.append({"type": "ramp", "roll": roll})
	if roll:
		stunt = "barrel"
		stunt_t = 0.0
		stunt_dur = maxf(0.95, 2.0 * vy / GRAVITY)
		events.append({"type": "stunt_start", "kind": "barrel"})


func _land() -> void:
	grounded = true
	y = 0.0
	vy = 0.0
	points += 40
	events.append({"type": "land"})
	if stunt != "":
		finish_stunt()


func finish_stunt() -> void:
	var nm: String = stunt
	if nm == "":
		return
	stunt = ""
	stunt_t = 0.0
	stunt_roll = 0.0
	flip = 0.0
	spin_yaw = 0.0
	points += 400
	events.append({"type": "stunt", "kind": nm})


func _checkpoint() -> void:
	checkpoints += 1
	next_cp += float(tuning["checkpoint_gap"])
	var before: float = fuel
	fuel = minf(100.0, fuel + float(tuning["checkpoint_fuel"]))
	fuel_gained += fuel - before
	turbo = mini(int(tuning["turbo_max"]), turbo + 1)
	points += 800
	events.append({"type": "checkpoint"})


func _game_over(reason: String) -> void:
	status = "over"
	death_reason = reason
	death_fuel = fuel if reason == "fuel" else maxf(0.0, fuel)
	if reason == "fuel":
		fuel = 0.0
	events.append({"type": "game_over", "reason": reason})


# ------------------------------------------------------------ 스폰

## 램프가 앞에 있는 차로는 램프를 타기 전까지 새 차량을 스폰하지 않는다
## (램프 착륙 지점에 차가 겹쳐 "뛰어넘은 뒤 추돌"이 나지 않게).
func _ramp_reserved_lanes() -> Array[int]:
	var out: Array[int] = []
	for a in actors:
		if a.alive and not a.scored and (a.kind == "ramp" or a.kind == "ramp_roll") and a.z > 38.0:
			out.append(a.lane)
	return out


func _free_lanes() -> Array[int]:
	var blocked := {}
	for a in actors:
		if not a.alive or a.scored:
			continue
		if a.kind == "car" or a.kind == "truck" or a.kind == "bus" or a.kind == "van" or a.kind == "police":
			if a.z > -8.0 and a.z < 60.0:
				blocked[a.lane] = true
	var out: Array[int] = []
	for l in range(Road.LANE_MIN, Road.LANE_MAX + 1):
		if not blocked.has(l):
			out.append(l)
	return out


func _spawn_group() -> void:
	spawn_count += 1
	var d: float = distance
	var max_block: int = 1
	if d >= float(diff["density_ramp"]) * 500.0:
		var r: float = rng.randf()
		if r < float(diff["triple_chance"]):
			max_block = 3
		elif r < float(diff["triple_chance"]) + float(diff["double_chance"]):
			max_block = 2
	var lanes_pool: Array[int] = []
	var reserved: Array[int] = _ramp_reserved_lanes()
	for l0 in range(Road.LANE_MIN, Road.LANE_MAX + 1):
		if not reserved.has(l0):
			lanes_pool.append(l0)
	# 셔플
	for i in range(lanes_pool.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: int = lanes_pool[i]
		lanes_pool[i] = lanes_pool[j]
		lanes_pool[j] = tmp
	var used: Array[int] = []
	for i in mini(max_block, 3):
		var lane_i: int = lanes_pool[i]
		# 3대가 5차로를 막아도 최소 2차로는 비워 둔다
		if used.size() >= 3:
			break
		used.append(lane_i)
		var r2: float = rng.randf()
		var kind: String = "car"
		if r2 < 0.14:
			kind = "truck"
		elif r2 < 0.24:
			kind = "van"
		elif r2 < 0.32:
			kind = "police"
		elif r2 < 0.42:
			kind = "bus"
		_spawn_vehicle(kind, lane_i, 150.0 + rng.randf() * 10.0)
	# 코인/연료 캔 (자유 차로)
	var free: Array[int] = []
	for l in range(Road.LANE_MIN, Road.LANE_MAX + 1):
		if not used.has(l):
			free.append(l)
	if free.size() > 0:
		var fl: int = free[rng.randi_range(0, free.size() - 1)]
		if rng.randf() < float(tuning["fuel_can_chance"]):
			_spawn_pickup_at("fuel", fl, 120.0)
		elif rng.randf() < 0.62:
			var n: int = rng.randi_range(3, 6)
			for k in n:
				var c := Actor.new()
				c.kind = "coin"
				c.lane = fl
				c.base_x = float(fl) * Road.LANE_W
				c.x = c.base_x
				c.z = 132.0 + float(k) * 3.2
				c.half_w = 0.5
				c.half_l = 0.5
				actors.append(c)


func _spawn_vehicle(kind: String, lane_i: int, z: float) -> void:
	var a := Actor.new()
	a.kind = kind
	a.lane = lane_i
	a.base_x = float(lane_i) * Road.LANE_W
	a.x = a.base_x
	a.z = z
	a.color = rng.randi_range(0, 7)
	a.variant = rng.randi_range(0, 2)
	var dims: Dictionary = VEHICLE_DIMS.get(kind, VEHICLE_DIMS["car"])
	a.real_w = float(dims["w"])
	a.real_l = float(dims["l"])
	a.height = float(dims["h"])
	a.hit_half_w = a.real_w * 0.5 - HIT_INSET_X
	a.hit_half_l = a.real_l * 0.5 - HIT_INSET_Z
	a.clear_h = a.height - ROOF_FORGIVE_Y
	# 반폭/반길이(봇 전방 예측·간격 계산용) — 종전 추정치 유지
	match kind:
		"truck", "bus":
			a.half_w = 1.28
			a.half_l = 3.4
		"van":
			a.half_w = 1.0
			a.half_l = 2.4
		_:
			a.half_w = 0.95
			a.half_l = 2.15
	a.min_gap = absf(a.base_x - x)
	actors.append(a)


func _spawn_pickup(kind: String) -> void:
	var free: Array[int] = _free_lanes()
	var lane_i: int = 0
	if free.size() > 0:
		lane_i = free[rng.randi_range(0, free.size() - 1)]
	else:
		lane_i = rng.randi_range(Road.LANE_MIN, Road.LANE_MAX)
	_spawn_pickup_at(kind, lane_i, 130.0)


func _spawn_pickup_at(kind: String, lane_i: int, z: float) -> void:
	var a := Actor.new()
	a.kind = kind
	a.lane = lane_i
	a.base_x = float(lane_i) * Road.LANE_W
	a.x = a.base_x
	a.z = z
	a.half_w = 0.8
	a.half_l = 0.8
	actors.append(a)


func _spawn_ramp() -> void:
	var free: Array[int] = _free_lanes()
	var lane_i: int = 0
	if free.size() > 0:
		lane_i = free[rng.randi_range(0, free.size() - 1)]
	else:
		lane_i = rng.randi_range(Road.LANE_MIN, Road.LANE_MAX)
	var a := Actor.new()
	a.kind = "ramp_roll" if rng.randf() < 0.45 else "ramp"
	a.lane = lane_i
	a.base_x = float(lane_i) * Road.LANE_W
	a.x = a.base_x
	a.z = 128.0
	a.half_w = 1.45
	a.half_l = 2.2
	actors.append(a)


# ------------------------------------------------------------ 점수

func score_value() -> int:
	return int(floor((floor(distance * 18.0) + float(points)) * float(diff["score_mult"])))


func km_value() -> float:
	return distance / 320.0


func combo_multiplier() -> float:
	var cm: float = minf(float(tuning["score_combo_cap"]), 1.0 + 0.35 * float(combo))
	var fm: float = float(tuning["fever_score_mult"]) if fever else 1.0
	return minf(float(tuning["score_fever_cap"]), cm * fm)


func is_invincible() -> bool:
	return tank_t > 0.0 or sport_t > 0.0 or boost > 0.0 or stunt != "" or invuln > 0.0
