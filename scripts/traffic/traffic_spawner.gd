class_name TrafficSpawner
extends Node3D
## 트래픽 생성·전진·판정·리사이클.
## 차량은 z = SPAWN_Z 에서 등장해 플레이어(z=0) 쪽으로 다가오고,
## z = RECYCLE_Z 를 완전히 통과하면 풀로 돌아가 재사용된다(화면 밖 완전 통과 후 리사이클).
## 아슬아슬 판정·충돌 폭은 pyw31337/cha src/game/sim.ts 의 considerGraze 와 동일 식.
## v0.2.0: 트래픽 6종 모두 tevy.dev 고폴리 CC0 차량(LOD1, 8.8k~15.4k tris). 점프대는 절차 셰브론 램프.

signal actor_near_miss(actor: Dictionary, tightness: float)
signal actor_crashed(actor: Dictionary)
signal ramp_triggered(actor: Dictionary)

const LANE_WIDTH := 2.45
const LANE_VALUES := [-2, -1, 0, 1, 2]
const SPAWN_Z := -170.0
const RECYCLE_Z := 18.0
const MAX_ACTORS := 10
const GRAZE_WINDOW_SCALE := 0.95
const RAMP_FIRST := 92.0
const RAMP_HALF_WIDTH := 1.35
const RAMP_LENGTH := 5.2
const RAMP_HEIGHT := 0.95

const VEHICLE_TABLE := [
	{"kind": "hatchback", "weight": 26.0},
	{"kind": "sedan", "weight": 24.0},
	{"kind": "taxi", "weight": 14.0},
	{"kind": "delivery", "weight": 12.0},
	{"kind": "pickup", "weight": 10.0},
	{"kind": "police", "weight": 5.0},
]

var preset: Dictionary = Difficulty.get_preset("normal")
var graze_width: float = 0.84
var actors: Array[Dictionary] = []
var next_spawn: float = 42.0
var next_ramp: float = RAMP_FIRST
var total_spawned: int = 0
var total_recycled: int = 0

var _rng := RandomNumberGenerator.new()
var _pool: Dictionary = {}
var _ramp_mesh: ArrayMesh
var _ramp_top_mat: ShaderMaterial
var _ramp_side_mat: StandardMaterial3D


func _ready() -> void:
	_rng.randomize()
	_build_ramp_assets()


func configure(new_preset: Dictionary) -> void:
	preset = new_preset
	graze_width = float(preset.get("graze_width", 0.84))


func reset() -> void:
	for actor in actors:
		_release(actor)
	actors.clear()
	next_spawn = 42.0
	next_ramp = (RAMP_FIRST + _rng.randf_range(0.0, 22.0)) * float(preset.get("powerup_gap", 1.0))


## 매 프레임 호출. distance 는 플레이어 주행 거리(m).
func maybe_spawn(distance: float, speed: float) -> void:
	if distance >= next_ramp:
		_spawn_ramp()
		next_ramp = distance + (150.0 + _rng.randf_range(0.0, 70.0)) * float(preset.get("powerup_gap", 1.0))
	if distance < next_spawn or actors.size() >= MAX_ACTORS:
		return
	_spawn_group(distance)
	var base := (21.0 if distance < 260.0 else 27.0) * float(preset.get("spawn_base", 1.0))
	var spacing := maxf(12.0, base - speed * 0.18)
	next_spawn = distance + spacing * _rng.randf_range(0.88, 1.12)


## 차량을 진행 방향(+z)으로 step_dist 만큼 당기고, z=0 교차 순간에 판정한다.
func advance(step_dist: float, player_x: float) -> void:
	var closing := 2.0 - float(preset.get("traffic_rel", 1.0))
	var move := step_dist * closing
	for i in range(actors.size() - 1, -1, -1):
		var actor: Dictionary = actors[i]
		var prev_z: float = float(actor["z"])
		var z := prev_z + move
		actor["z"] = z
		var node: Node3D = actor["node"]
		if is_instance_valid(node):
			node.position.z = z
		if not bool(actor["scored"]) and prev_z < 0.0 and z >= 0.0:
			_judge(actor, player_x)
		if z > RECYCLE_Z:
			_release(actor)
			actors.remove_at(i)


func lane_center(lane: int) -> float:
	return lane * LANE_WIDTH


func _judge(actor: Dictionary, player_x: float) -> void:
	var gap := absf(float(actor["x"]) - player_x)
	if String(actor["kind"]) == "ramp":
		if gap <= LANE_WIDTH * 0.5:
			actor["scored"] = true
			ramp_triggered.emit(actor)
		return
	var hit := float(actor["hit_hw"])
	var close := hit + LANE_WIDTH * GRAZE_WINDOW_SCALE * graze_width
	if gap <= hit:
		actor["scored"] = true
		actor_crashed.emit(actor)
	elif gap <= close:
		actor["scored"] = true
		var tightness := clampf(1.0 - (gap - hit) / maxf(close - hit, 0.0001), 0.0, 1.0)
		actor_near_miss.emit(actor, tightness)


func _spawn_group(distance: float) -> void:
	var blocked: Array[int] = []
	for actor in actors:
		if String(actor["kind"]) == "ramp":
			continue
		if float(actor["z"]) < -30.0:
			blocked.append(int(actor["lane"]))
	var free_lanes: Array[int] = []
	for lane in LANE_VALUES:
		if not blocked.has(lane):
			free_lanes.append(lane)
	if free_lanes.is_empty():
		return

	var group_size := 1
	if distance > 60.0 and _rng.randf() < float(preset.get("double_chance", 0.8)):
		group_size = 2
	if distance > 300.0 and _rng.randf() < float(preset.get("triple_chance", 0.1)):
		group_size = 3
	group_size = mini(group_size, maxi(1, free_lanes.size() - 1))
	_shuffle(free_lanes)
	for idx in group_size:
		var lane: int = free_lanes[idx]
		_spawn_vehicle(lane, SPAWN_Z - float(idx) * _rng.randf_range(4.0, 9.0))


func _spawn_vehicle(lane: int, z: float) -> void:
	var kind := _pick_kind()
	var node := _acquire(kind)
	if node == null:
		return
	var x := lane_center(lane)
	node.position = Vector3(x, 0.0, z)
	node.visible = true
	var hit_hw := VehicleFactory.half_width_for(kind, LANE_WIDTH)
	actors.append({
		"node": node,
		"lane": lane,
		"x": x,
		"z": z,
		"kind": kind,
		"hit_hw": hit_hw,
		"scored": false,
	})
	total_spawned += 1


func _spawn_ramp() -> void:
	var lane: int = LANE_VALUES[_rng.randi_range(-2, 2) + 2]
	# 같은 차선에 일반 차량이 가까이 있으면 램프는 건너뛴다.
	for actor in actors:
		if int(actor["lane"]) == lane and float(actor["z"]) < -20.0:
			return
	var node := _make_ramp_node()
	var x := lane_center(lane)
	node.position = Vector3(x, 0.0, SPAWN_Z)
	add_child(node)
	actors.append({
		"node": node,
		"lane": lane,
		"x": x,
		"z": SPAWN_Z,
		"kind": "ramp",
		"hit_hw": LANE_WIDTH * 0.55,
		"scored": false,
	})
	total_spawned += 1


func _pick_kind() -> String:
	var total := 0.0
	for entry in VEHICLE_TABLE:
		total += float(entry["weight"])
	var roll := _rng.randf() * total
	for entry in VEHICLE_TABLE:
		roll -= float(entry["weight"])
		if roll <= 0.0:
			return String(entry["kind"])
	return "hatchback"


func _acquire(kind: String) -> Node3D:
	var bucket: Array = _pool.get(kind, [])
	while not bucket.is_empty():
		var node = bucket.pop_back()
		if is_instance_valid(node):
			return node as Node3D
	var fresh := VehicleFactory.build_car(kind, true)
	add_child(fresh)
	return fresh


func _release(actor: Dictionary) -> void:
	var node = actor.get("node")
	if not is_instance_valid(node):
		return
	var kind := String(actor["kind"])
	node.visible = false
	if kind == "ramp":
		node.queue_free()
		total_recycled += 1
		return
	var bucket: Array = _pool.get(kind, [])
	bucket.append(node)
	_pool[kind] = bucket
	total_recycled += 1


func _shuffle(arr: Array[int]) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var tmp := arr[i]
		arr[i] = arr[j]
		arr[j] = tmp


# ---------------------------------------------------------------- 절차 점프대

func _build_ramp_assets() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hw := RAMP_HALF_WIDTH
	var hz := RAMP_LENGTH * 0.5
	var h := RAMP_HEIGHT
	# 상판(경사면) — UV.y: 가까운 쪽 0 → 먼 쪽 1
	var p0 := Vector3(-hw, 0.0, hz)
	var p1 := Vector3(hw, 0.0, hz)
	var p2 := Vector3(hw, h, -hz)
	var p3 := Vector3(-hw, h, -hz)
	var n_top := Vector3(0.0, hz, h).normalized()
	_add_quad(st, p0, p1, p2, p3, n_top, Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1))
	_ramp_mesh = st.commit()
	# 옆면·뒷면(단색 주황)
	var st2 := SurfaceTool.new()
	st2.begin(Mesh.PRIMITIVE_TRIANGLES)
	var side_orange := Color(0.95, 0.42, 0.08)
	var f0 := Vector3(-hw, 0.0, -hz)
	var f1 := Vector3(hw, 0.0, -hz)
	# 왼쪽 삼각형
	_add_tri(st2, p0, f0, p3, Vector3(-1, 0, 0), side_orange)
	# 오른쪽 삼각형
	_add_tri(st2, p1, p2, f1, Vector3(1, 0, 0), side_orange)
	# 뒤쪽 수직면
	_add_quad(st2, f0, f1, p2, p3, Vector3(0, 0, -1), Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1))
	st2.commit(_ramp_mesh)
	_ramp_top_mat = ShaderMaterial.new()
	_ramp_top_mat.shader = load("res://shaders/ramp_chevron.gdshader")
	_ramp_mesh.surface_set_material(0, _ramp_top_mat)
	_ramp_side_mat = StandardMaterial3D.new()
	_ramp_side_mat.albedo_color = Color(0.95, 0.42, 0.08)
	_ramp_side_mat.emission_enabled = true
	_ramp_side_mat.emission = Color(1.0, 0.45, 0.08)
	_ramp_side_mat.emission_energy_multiplier = 0.5
	_ramp_side_mat.roughness = 0.45
	_ramp_side_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_ramp_mesh.surface_set_material(1, _ramp_side_mat)


func _make_ramp_node() -> Node3D:
	var n := Node3D.new()
	n.name = "Ramp"
	var mi := MeshInstance3D.new()
	# 상판(서피스 0)과 옆면(서피스 1)이 한 ArrayMesh 에 들어 있어 MeshInstance 하나로 그린다.
	if _ramp_mesh == null:
		_build_ramp_assets()
	mi.mesh = _ramp_mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	n.add_child(mi)
	return n


func _add_quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, ua: Vector2, ub: Vector2, uc: Vector2, ud: Vector2) -> void:
	# a-b-c-d 반시계(위에서 볼 때) → 두 삼각형
	st.set_normal(n)
	st.set_uv(ua)
	st.add_vertex(a)
	st.set_normal(n)
	st.set_uv(ub)
	st.add_vertex(b)
	st.set_normal(n)
	st.set_uv(uc)
	st.add_vertex(c)
	st.set_normal(n)
	st.set_uv(ua)
	st.add_vertex(a)
	st.set_normal(n)
	st.set_uv(uc)
	st.add_vertex(c)
	st.set_normal(n)
	st.set_uv(ud)
	st.add_vertex(d)


func _add_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3, col: Color) -> void:
	for v in [a, b, c]:
		st.set_normal(n)
		st.set_color(col)
		st.set_uv(Vector2(0.5, 0.5))
		st.add_vertex(v)
