class_name VehicleFactory
extends RefCounted
## Kenney Car Kit(GL B, CC0) 모델을 불러 차량 노드로 만든다.
## 모델이 없으면(에셋 누락·CI 미임포트) 절차적 박스카로 대체해 게임이 멈추지 않는다.
## Kenney 모델은 1타일=1유닛 기준이라 실차 크기로 scale 을 곱한다.

const CAR_MODELS := {
	"gv80": "kenney_car_kit/suv-luxury.glb",
	"suv": "kenney_car_kit/suv.glb",
	"sedan": "kenney_car_kit/sedan.glb",
	"sedan_sports": "kenney_car_kit/sedan-sports.glb",
	"hatchback": "kenney_car_kit/hatchback-sports.glb",
	"sport": "kenney_car_kit/race-future.glb",
	"race": "kenney_car_kit/race.glb",
	"truck": "kenney_car_kit/truck.glb",
	"truck_flat": "kenney_car_kit/truck-flat.glb",
	"delivery": "kenney_car_kit/delivery.glb",
	"van": "kenney_car_kit/van.glb",
	"taxi": "kenney_car_kit/taxi.glb",
	"police": "kenney_car_kit/police.glb",
	"ambulance": "kenney_car_kit/ambulance.glb",
	"firetruck": "kenney_car_kit/firetruck.glb",
	"garbage": "kenney_car_kit/garbage-truck.glb",
	"tractor": "kenney_car_kit/tractor.glb",
}

## 차량 종류별 실차 느낌의 축척 — suv-luxury(2.85유닛) * 1.72 ≈ 4.9m (GV80 급).
const CAR_SCALE := {
	"gv80": 1.72,
	"suv": 1.72,
	"sedan": 1.72,
	"sedan_sports": 1.64,
	"hatchback": 1.68,
	"sport": 1.74,
	"race": 1.7,
	"truck": 1.78,
	"truck_flat": 1.78,
	"delivery": 1.74,
	"van": 1.72,
	"taxi": 1.72,
	"police": 1.72,
	"ambulance": 1.78,
	"firetruck": 1.78,
	"garbage": 1.74,
	"tractor": 1.66,
}

## 충돌 판정 반폭 배수(차선 폭 대비) — sim.ts 와 동일: 트럭 0.62, 일반 0.48.
const TRUCK_KINDS := ["truck", "truck_flat", "delivery", "van", "garbage", "firetruck", "ambulance"]

const MODEL_ROOT := "res://assets/models/"


static func model_path(kind: String) -> String:
	if CAR_MODELS.has(kind):
		return MODEL_ROOT + String(CAR_MODELS[kind])
	return ""


static func is_truck(kind: String) -> bool:
	return kind in TRUCK_KINDS


static func half_width_for(kind: String, lane_width: float) -> float:
	return lane_width * (0.62 if is_truck(kind) else 0.48)


## 차량 한 대를 Node3D 로 만든다. 원점은 차량 발밑 중앙, 앞은 -Z(카메라 반대편).
static func build_car(kind: String, with_shadow: bool = true) -> Node3D:
	var root := Node3D.new()
	root.name = "Car_%s" % kind
	var scale_factor: float = float(CAR_SCALE.get(kind, 1.7))
	var path := model_path(kind)
	var added := false
	if path != "" and ResourceLoader.exists(path):
		var res = load(path)
		if res is PackedScene:
			var inst = res.instantiate()
			if inst is Node3D:
				inst.scale = Vector3.ONE * scale_factor
				_apply_shadow(inst, with_shadow)
				root.add_child(inst)
				added = true
	if not added:
		var box := _placeholder_box(kind, scale_factor)
		root.add_child(box)
	return root


static func _apply_shadow(node: Node, enabled: bool) -> void:
	if node is GeometryInstance3D:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if enabled else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child in node.get_children():
		_apply_shadow(child, enabled)


static func _placeholder_box(kind: String, scale_factor: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	var w := 1.5 * scale_factor
	var h := 1.4 * scale_factor
	var l := (2.9 if is_truck(kind) else 2.6) * scale_factor
	mesh.size = Vector3(w, h, l)
	mi.mesh = mesh
	mi.position = Vector3(0.0, h * 0.5, 0.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.9, 0.92, 0.96) if kind != "police" else Color(0.2, 0.35, 0.9)
	mat.roughness = 0.35
	mi.material_override = mat
	return mi
