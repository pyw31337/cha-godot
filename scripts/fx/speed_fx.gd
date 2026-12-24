class_name SpeedFx
extends Node
## 카메라 속도감 — 속도·터보·콤보 단계에 따라 FOV 를 키우고 충돌 흔들림을 더한다.

var camera: Camera3D
var base_fov: float = 68.0
var shake: float = 0.0
var current_fov: float = 68.0

var _shake_time: float = 0.0


func setup(cam: Camera3D, fov: float = 68.0) -> void:
	camera = cam
	base_fov = fov
	current_fov = fov
	if camera != null:
		camera.fov = fov


func add_shake(amount: float) -> void:
	shake = clampf(maxf(shake, amount), 0.0, 1.2)


func reset() -> void:
	shake = 0.0
	current_fov = base_fov
	if camera != null:
		camera.fov = base_fov
		camera.h_offset = 0.0
		camera.v_offset = 0.0


func update(delta: float, speed: float, turbo_active: bool, stage: int) -> void:
	var speed_t := clampf((speed - 20.0) / 50.0, 0.0, 1.0)
	var target := base_fov + speed_t * 12.0 + (6.0 if turbo_active else 0.0) + float(stage) * 0.6
	current_fov = lerpf(current_fov, target, 1.0 - exp(-4.0 * delta))
	shake = maxf(0.0, shake - delta * 2.2)
	_shake_time += delta * 46.0
	if camera != null:
		camera.fov = current_fov
		camera.h_offset = sin(_shake_time * 1.7) * shake * 0.16
		camera.v_offset = cos(_shake_time * 2.3) * shake * 0.12
