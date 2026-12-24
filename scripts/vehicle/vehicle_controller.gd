class_name VehicleController
extends Node3D
## 플레이어 차량(아빠 차 화이트 GV80) 주행 물리.
## 차선 -2..+2 (5차선), 차선 폭 2.45m, 점프 중력 27, 시작 속도 24m/s.
## 원본: pyw31337/cha src/game/sim.ts 의 플레이어 step 을 Godot 4 로 이식한 Phase 0 판.

signal jumped
signal landed(air_time: float)
signal crashed
signal fuel_depleted
signal turbo_changed(active: bool)

const LANE_WIDTH := 2.45
const LANE_MIN := -2
const LANE_MAX := 2
const GRAVITY := 27.0
const JUMP_VELOCITY := 10.4
const START_SPEED := 24.0
const MAX_CRUISE := 58.0
const CRASH_BASE_FUEL := 18.0
const CRASH_STUN := 0.55
const CRASH_SPEED_FACTOR := 0.38
const TURBO_DURATION := 1.6
const TURBO_COOLDOWN := 3.0
const TURBO_FUEL_COST := 6.0
const MAX_FUEL_DEFAULT := 100.0

@export var lane_snap: float = 19.0
@export var fuel_burn_mult: float = 1.0
@export var crash_fuel_mult: float = 1.0
@export var max_fuel: float = MAX_FUEL_DEFAULT

var lane_target: int = 0
var lane: int = 0
var x: float = 0.0
var y: float = 0.0
var vy: float = 0.0
var grounded: bool = true
var air_time: float = 0.0
var speed: float = START_SPEED
var fuel: float = MAX_FUEL_DEFAULT
var distance: float = 0.0
var stun: float = 0.0
var turbo_time: float = 0.0
var turbo_cooldown: float = 0.0
var tank_time: float = 0.0
var sport_time: float = 0.0
var slip: bool = false
var active: bool = false

var _vx: float = 0.0
var _roll: float = 0.0
var _steer_yaw: float = 0.0
var _pitch: float = 0.0
var _visual: Node3D
var _was_stunned: bool = false
var _wheel_angle: float = 0.0


func _ready() -> void:
	set_physics_process(true)


func setup_visual(visual: Node3D) -> void:
	_visual = visual
	if _visual != null and _visual.get_parent() == null:
		add_child(_visual)


func configure(preset: Dictionary) -> void:
	lane_snap = float(preset.get("lane_snap", 19.0))
	fuel_burn_mult = float(preset.get("fuel_burn", 1.0))
	crash_fuel_mult = float(preset.get("crash_fuel", 1.0))


func reset() -> void:
	lane_target = 0
	lane = 0
	x = 0.0
	y = 0.0
	vy = 0.0
	grounded = true
	air_time = 0.0
	speed = START_SPEED
	fuel = max_fuel
	distance = 0.0
	stun = 0.0
	turbo_time = 0.0
	turbo_cooldown = 0.0
	tank_time = 0.0
	sport_time = 0.0
	slip = false
	_vx = 0.0
	_roll = 0.0
	_steer_yaw = 0.0
	_pitch = 0.0
	_was_stunned = false
	_wheel_angle = 0.0
	active = true
	_apply_transform()


func steer(dir: int) -> bool:
	if stun > 0.0 or not active:
		return false
	var next_lane := clampi(lane_target + dir, LANE_MIN, LANE_MAX)
	if next_lane == lane_target:
		return false
	lane_target = next_lane
	return true


func request_jump(scale_factor: float = 1.0) -> bool:
	if not grounded or stun > 0.0 or not active:
		return false
	vy = JUMP_VELOCITY * scale_factor
	grounded = false
	air_time = 0.0
	jumped.emit()
	return true


func request_turbo() -> bool:
	if stun > 0.0 or not active:
		return false
	if turbo_time > 0.0 or turbo_cooldown > 0.0:
		return false
	if fuel <= TURBO_FUEL_COST:
		return false
	turbo_time = TURBO_DURATION
	turbo_cooldown = TURBO_COOLDOWN + TURBO_DURATION
	fuel = maxf(0.0, fuel - TURBO_FUEL_COST)
	turbo_changed.emit(true)
	return true


func apply_crash(base_fuel_damage: float = CRASH_BASE_FUEL) -> void:
	if stun > 0.0 or not active:
		return
	fuel = maxf(0.0, fuel - base_fuel_damage * crash_fuel_mult)
	stun = CRASH_STUN
	speed *= CRASH_SPEED_FACTOR
	turbo_time = 0.0
	turbo_changed.emit(false)
	crashed.emit()
	if fuel <= 0.0:
		active = false
		fuel_depleted.emit()


func speed_kmh() -> float:
	return speed * 3.6


func _physics_process(delta: float) -> void:
	if not active:
		return
	_handle_input()
	_step(delta)


func _handle_input() -> void:
	if stun <= 0.0:
		if Input.is_action_just_pressed("steer_left"):
			steer(-1)
		if Input.is_action_just_pressed("steer_right"):
			steer(1)
	if Input.is_action_just_pressed("jump"):
		request_jump()
	if Input.is_action_just_pressed("turbo"):
		request_turbo()


func _step(delta: float) -> void:
	stun = maxf(0.0, stun - delta)
	if turbo_time > 0.0:
		turbo_time = maxf(0.0, turbo_time - delta)
		if turbo_time <= 0.0:
			turbo_changed.emit(false)
	turbo_cooldown = maxf(0.0, turbo_cooldown - delta)

	# 차선 이동(지수 추종)과 차체 롤·요
	var before := x
	x += (lane_target * LANE_WIDTH - x) * (1.0 - exp(-lane_snap * delta))
	_vx = (x - before) / maxf(delta, 0.0001)
	lane = clampi(int(round(x / LANE_WIDTH)), LANE_MIN, LANE_MAX)
	var snap: float = 22.0 if stun > 0.0 else 11.0
	var roll_target := 0.0 if stun > 0.0 else clampf(-_vx * 0.03, -0.34, 0.34)
	_roll = lerpf(_roll, roll_target, 1.0 - exp(-snap * delta))
	var yaw_target := clampf(-_vx * 0.024, -0.42, 0.42)
	_steer_yaw = lerpf(_steer_yaw, yaw_target, 1.0 - exp(-16.0 * delta))

	# 점프
	vy -= GRAVITY * delta
	y += vy * delta
	if not grounded:
		air_time += delta
	if y <= 0.0:
		y = 0.0
		vy = 0.0
		if not grounded:
			grounded = true
			var landed_air := air_time
			air_time = 0.0
			if landed_air > 0.16:
				landed.emit(landed_air)

	# 속도
	var cruise := minf(MAX_CRUISE, 34.0 + distance * 0.0075)
	var target := cruise
	if slip:
		target *= 1.13
	if turbo_time > 0.0:
		target = maxf(target * 1.2, minf(72.0, cruise * 1.36))
	if tank_time > 0.0:
		target = maxf(target, cruise * 1.22)
	if sport_time > 0.0:
		target = maxf(target, minf(86.0, cruise * 1.55))
	var accel := 4.4 if turbo_time > 0.0 else 2.9
	if sport_time > 0.0:
		accel = maxf(accel, 6.2)
	if stun > 0.0:
		target *= 0.32
		accel = 1.15
	elif _was_stunned:
		accel = 3.4
	_was_stunned = stun > 0.0
	speed += (target - speed) * (1.0 - exp(-accel * delta))

	# 연료
	var burn := 1.0
	if turbo_time > 0.0:
		burn = 1.55
	elif tank_time > 0.0 or sport_time > 0.0:
		burn = 0.62
	elif slip:
		burn = 0.78
	fuel -= delta * (1.15 + speed * 0.026) * burn * fuel_burn_mult
	if fuel <= 0.0:
		fuel = 0.0
		active = false
		fuel_depleted.emit()

	distance += speed * delta
	_wheel_angle += speed * delta / VehicleFactory.WHEEL_RADIUS
	_apply_transform(delta)


func _apply_transform(delta: float = 0.0) -> void:
	position = Vector3(x, y, 0.0)
	rotation = Vector3(0.0, _steer_yaw, _roll)
	var pitch_target := clampf(-vy * 0.022, -0.3, 0.3) if not grounded else 0.0
	_pitch = lerpf(_pitch, pitch_target, 1.0 - exp(-12.0 * delta)) if delta > 0.0 else pitch_target
	if _visual != null:
		_visual.rotation.x = _pitch
		VehicleFactory.spin_wheels(_visual, _wheel_angle)
