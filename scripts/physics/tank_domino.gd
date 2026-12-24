class_name TankDomino
extends Node3D
## Phase 2 스캐폴드 — 탱크 돌진으로 앞차들이 도미노처럼 연쇄 비산하는 물리 체인.
## RigidBody3D(Jolt) + BoxShape3D. 앞차가 기울면 다음 차에 충격을 넘겨 연쇄가 이어진다.
## 실제 비산 연출·타격감 수치는 Phase 2 에서 조정한다.

signal domino_toppled(index: int, points: int)

const TOPPLE_TILT_DOT := 0.62
const TOPPLE_POINTS := 150
const CHAIN_IMPULSE := 3.2

var bodies: Array[RigidBody3D] = []
var toppled: Array[bool] = []
var total_toppled: int = 0
var _built := false


func build(count: int = 6, spacing: float = 3.6, lane_width: float = 2.45) -> void:
	clear()
	for i in count:
		var body := RigidBody3D.new()
		body.name = "Domino%d" % i
		body.mass = 800.0
		body.freeze = false
		body.sleeping = true
		body.position = Vector3(0.0, 0.9, -spacing * float(i + 1))
		body.linear_damp = 0.35
		body.angular_damp = 0.6

		var collision := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(lane_width * 0.72, 1.8, 4.0)
		collision.shape = box
		body.add_child(collision)

		var mesh := MeshInstance3D.new()
		var box_mesh := BoxMesh.new()
		box_mesh.size = box.size
		mesh.mesh = box_mesh
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.92, 0.94, 0.98)
		mat.roughness = 0.45
		mesh.material_override = mat
		body.add_child(mesh)

		add_child(body)
		bodies.append(body)
		toppled.append(false)
	_built = true


func clear() -> void:
	for body in bodies:
		if is_instance_valid(body):
			body.queue_free()
	bodies.clear()
	toppled.clear()
	total_toppled = 0
	_built = false


## 탱크 돌진 충격. origin 근처의 차체에 충격을 주고 맞은 수를 돌려준다.
func smash(origin: Vector3, direction: Vector3, radius: float = 5.0, force: float = 3.0) -> int:
	var hits := 0
	var dir := Vector3(direction.x, 0.0, direction.z)
	if dir.length() < 0.001:
		dir = Vector3(0.0, 0.0, -1.0)
	dir = dir.normalized()
	for body in bodies:
		if not is_instance_valid(body):
			continue
		var delta: Vector3 = body.global_position - origin
		if delta.length() <= radius:
			body.sleeping = false
			body.apply_impulse(dir * force * body.mass * 0.05 + Vector3.UP * 0.8 * body.mass * 0.05, Vector3(0.0, 0.7, 0.0))
			hits += 1
	return hits


func _physics_process(_delta: float) -> void:
	if not _built or bodies.is_empty():
		return
	for i in bodies.size():
		if toppled[i]:
			continue
		var body := bodies[i]
		if not is_instance_valid(body):
			continue
		var up_dot: float = body.global_transform.basis.y.normalized().dot(Vector3.UP)
		if up_dot < TOPPLE_TILT_DOT:
			toppled[i] = true
			total_toppled += 1
			domino_toppled.emit(i, TOPPLE_POINTS)
			if i + 1 < bodies.size() and not toppled[i + 1]:
				var next_body := bodies[i + 1]
				next_body.sleeping = false
				next_body.apply_impulse(Vector3(0.0, 0.35, -1.0) * CHAIN_IMPULSE * next_body.mass * 0.05, Vector3(0.4, 0.5, 0.0))
