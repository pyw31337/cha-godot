class_name TrafficFactory
extends RefCounted
## 트래픽 차량 5종(세단·밴·트럭·버스·경찰차) + 아이템/램프/특수차량(탱크·스포츠카) 절차적 메쉬.
## 표면 0 = 차체(색상별 머티리얼), 표면 1 = 디테일(창문·바퀴·램프, 정점 색).

const BODY_COLORS := [
	Color(0.96, 0.30, 0.26), Color(0.22, 0.62, 0.98), Color(1.0, 0.78, 0.16), Color(0.30, 0.82, 0.52),
	Color(0.95, 0.95, 0.95), Color(0.62, 0.42, 0.95), Color(1.0, 0.55, 0.22), Color(0.20, 0.26, 0.38),
]

const C_GLASS := Color(0.10, 0.20, 0.38)
const C_GLASS_HI := Color(0.35, 0.60, 0.86)
const C_TIRE := Color(0.075, 0.08, 0.10)
const C_DARK := Color(0.14, 0.16, 0.21)
const C_CHROME := Color(0.82, 0.86, 0.92)
const C_LAMP_F := Color(1.0, 0.95, 0.62)
const C_LAMP_R := Color(1.0, 0.16, 0.10)

static var _cache: Dictionary = {}


static func clear_cache() -> void:
	_cache.clear()


static func build(kind: String, color_idx: int) -> ArrayMesh:
	var key: String = "%s_%d" % [kind, color_idx]
	if _cache.has(key):
		return _cache[key]
	var st_body := MeshKit.begin()
	var st_det := MeshKit.begin()
	match kind:
		"car":
			_build_car(st_body, st_det, false)
		"police":
			_build_car(st_body, st_det, true)
		"van":
			_build_van(st_body, st_det)
		"truck":
			_build_truck(st_body, st_det)
		"bus":
			_build_bus(st_body, st_det)
		_:
			_build_car(st_body, st_det, false)
	var col: Color = BODY_COLORS[color_idx % BODY_COLORS.size()]
	if kind == "police":
		col = Color(0.95, 0.96, 0.98)
	if kind == "bus":
		col = Color(0.98, 0.82, 0.22) if color_idx % 2 == 0 else Color(0.93, 0.42, 0.30)
	if kind == "truck":
		col = BODY_COLORS[color_idx % 4] if color_idx % 2 == 0 else Color(0.95, 0.95, 0.95)
	var mesh := ArrayMesh.new()
	MeshKit.commit(st_body, mesh, Mats.toon(col, 0.0, 0.45, 30.0, 0.18))
	MeshKit.commit(st_det, mesh, Mats.toon(Color.WHITE, 0.0, 0.0, 30.0, 0.0, 0.0, true))
	_cache[key] = mesh
	return mesh


static func _wheel(st_det: SurfaceTool, x: float, z: float, r: float, w: float) -> void:
	# 축 X 원기둥 + 밝은 허브
	MeshKit.cylinder(st_det, Vector3(x - w * 0.5, r, z), Vector3(x + w * 0.5, r, z), r, r, 10, C_TIRE, true)
	var sx: float = 1.0 if x > 0.0 else -1.0
	MeshKit.disc(st_det, Vector3(x + sx * (w * 0.5 + 0.012), r, z), Vector3(sx, 0, 0), r * 0.52, 8, Color(0.72, 0.76, 0.84))


static func _build_car(st_body: SurfaceTool, st_det: SurfaceTool, police: bool) -> void:
	# 세단: 길이 4.3 · 폭 1.82 · 높이 1.44
	# 하부 차체
	MeshKit.box(st_body, Vector3(0, 0.70, 0.0), Vector3(1.80, 0.62, 4.25), Color.WHITE)
	# 앞 후드 경사
	MeshKit.box(st_body, Vector3(0, 0.99, -1.25), Vector3(1.70, 0.12, 1.55), Color.WHITE)
	# 캐빈 (뒤로 살짝 기울임)
	MeshKit.box(st_body, Vector3(0, 1.26, 0.18), Vector3(1.58, 0.50, 2.05), Color.WHITE)
	MeshKit.box(st_body, Vector3(0, 1.50, 0.22), Vector3(1.44, 0.05, 1.80), Color.WHITE)
	# 창문
	MeshKit.box(st_det, Vector3(0, 1.27, -0.83), Vector3(1.42, 0.36, 0.06), C_GLASS)
	MeshKit.box(st_det, Vector3(0, 1.27, 1.19), Vector3(1.42, 0.34, 0.06), C_GLASS)
	for sx in [-1.0, 1.0]:
		MeshKit.box(st_det, Vector3(sx * 0.795, 1.27, 0.16), Vector3(0.04, 0.34, 1.78), C_GLASS)
		MeshKit.box(st_det, Vector3(sx * 0.80, 1.27, -0.36), Vector3(0.045, 0.34, 0.08), Color.WHITE)
		MeshKit.box(st_det, Vector3(sx * 0.80, 1.27, 0.62), Vector3(0.045, 0.34, 0.08), Color.WHITE)
		# 헤드/테일 램프
		MeshKit.box(st_det, Vector3(sx * 0.62, 0.82, -2.135), Vector3(0.42, 0.14, 0.04), C_LAMP_F)
		MeshKit.box(st_det, Vector3(sx * 0.62, 0.82, 2.135), Vector3(0.42, 0.12, 0.04), C_LAMP_R)
		_wheel(st_det, sx * 0.82, -1.32, 0.34, 0.22)
		_wheel(st_det, sx * 0.82, 1.32, 0.34, 0.22)
	# 범퍼 + 그릴
	MeshKit.box(st_det, Vector3(0, 0.52, -2.10), Vector3(1.78, 0.20, 0.12), C_DARK)
	MeshKit.box(st_det, Vector3(0, 0.52, 2.10), Vector3(1.78, 0.20, 0.12), C_DARK)
	MeshKit.box(st_det, Vector3(0, 0.80, -2.145), Vector3(0.62, 0.20, 0.04), C_DARK)
	# 번호판
	MeshKit.box(st_det, Vector3(0, 0.60, 2.165), Vector3(0.46, 0.11, 0.02), Color(0.96, 0.96, 0.94))
	if police:
		# 경찰차: 파란 스트라이프 + 사이렌 바
		for sx2 in [-1.0, 1.0]:
			MeshKit.box(st_body, Vector3(sx2 * 0.905, 0.74, 0.0), Vector3(0.02, 0.22, 3.6), Color(0.20, 0.42, 0.92))
		MeshKit.box(st_det, Vector3(0, 1.565, 0.1), Vector3(1.0, 0.09, 0.26), Color(0.15, 0.16, 0.2))
		MeshKit.box(st_det, Vector3(-0.30, 1.63, 0.1), Vector3(0.36, 0.09, 0.22), Color(0.25, 0.55, 1.0))
		MeshKit.box(st_det, Vector3(0.30, 1.63, 0.1), Vector3(0.36, 0.09, 0.22), Color(1.0, 0.22, 0.20))


static func _build_van(st_body: SurfaceTool, st_det: SurfaceTool) -> void:
	MeshKit.box(st_body, Vector3(0, 1.12, 0.0), Vector3(1.88, 1.50, 4.7), Color.WHITE)
	MeshKit.box(st_body, Vector3(0, 1.86, 0.15), Vector3(1.78, 0.10, 4.4), Color.WHITE)
	# 앞유리 (경사)
	MeshKit.box(st_det, Vector3(0, 1.46, -2.18), Vector3(1.56, 0.56, 0.10), C_GLASS, Basis(Vector3(1, 0, 0), -0.32))
	for sx in [-1.0, 1.0]:
		MeshKit.box(st_det, Vector3(sx * 0.95, 1.48, -0.95), Vector3(0.04, 0.48, 1.10), C_GLASS)
		MeshKit.box(st_det, Vector3(sx * 0.95, 1.48, 0.85), Vector3(0.04, 0.44, 1.75), C_GLASS)
		MeshKit.box(st_det, Vector3(sx * 0.65, 0.78, -2.36), Vector3(0.40, 0.16, 0.04), C_LAMP_F)
		MeshKit.box(st_det, Vector3(sx * 0.72, 0.86, 2.36), Vector3(0.26, 0.34, 0.04), C_LAMP_R)
		_wheel(st_det, sx * 0.87, -1.48, 0.37, 0.24)
		_wheel(st_det, sx * 0.87, 1.48, 0.37, 0.24)
	MeshKit.box(st_det, Vector3(0, 0.52, -2.34), Vector3(1.86, 0.26, 0.12), C_DARK)
	MeshKit.box(st_det, Vector3(0, 0.52, 2.34), Vector3(1.86, 0.26, 0.12), C_DARK)


static func _build_truck(st_body: SurfaceTool, st_det: SurfaceTool) -> void:
	# 트럭: 길이 6.8 · 폭 2.2 · 높이 3.0 (앞 -Z)
	# 캐빈
	MeshKit.box(st_body, Vector3(0, 1.55, -2.25), Vector3(2.10, 1.70, 2.0), Color.WHITE)
	MeshKit.box(st_det, Vector3(0, 2.05, -3.26), Vector3(1.86, 0.72, 0.06), C_GLASS)
	for sx in [-1.0, 1.0]:
		MeshKit.box(st_det, Vector3(sx * 1.06, 2.05, -2.4), Vector3(0.04, 0.60, 1.0), C_GLASS)
		MeshKit.box(st_det, Vector3(sx * 0.72, 1.05, -3.28), Vector3(0.42, 0.20, 0.05), C_LAMP_F)
		_wheel(st_det, sx * 1.0, -2.3, 0.44, 0.30)
		_wheel(st_det, sx * 1.0, 1.55, 0.44, 0.30)
		_wheel(st_det, sx * 1.0, 2.55, 0.44, 0.30)
	# 화물함
	MeshKit.box(st_det, Vector3(0, 2.02, 0.72), Vector3(2.20, 2.05, 3.9), Color(0.93, 0.94, 0.96))
	MeshKit.box(st_det, Vector3(0, 2.02, 0.72), Vector3(2.24, 0.16, 3.94), Color(0.30, 0.55, 0.90))
	# 뒤 화물문 라인
	MeshKit.box(st_det, Vector3(0, 2.02, 2.68), Vector3(2.0, 1.85, 0.04), Color(0.86, 0.88, 0.93))
	MeshKit.box(st_det, Vector3(0, 0.62, -2.6), Vector3(2.16, 0.30, 5.2), C_DARK)
	for sx2 in [-1.0, 1.0]:
		MeshKit.box(st_det, Vector3(sx2 * 0.82, 0.95, 2.68), Vector3(0.24, 0.26, 0.04), C_LAMP_R)


static func _build_bus(st_body: SurfaceTool, st_det: SurfaceTool) -> void:
	# 버스: 길이 8.8 · 폭 2.45 · 높이 3.0
	MeshKit.box(st_body, Vector3(0, 1.72, 0.0), Vector3(2.45, 2.30, 8.8), Color.WHITE)
	MeshKit.box(st_body, Vector3(0, 2.92, 0.0), Vector3(2.30, 0.10, 8.6), Color.WHITE)
	# 창문 밴드
	MeshKit.box(st_det, Vector3(0, 2.20, -4.41), Vector3(2.16, 0.95, 0.06), C_GLASS)
	MeshKit.box(st_det, Vector3(0, 2.20, 4.41), Vector3(2.16, 0.85, 0.06), C_GLASS)
	for sx in [-1.0, 1.0]:
		MeshKit.box(st_det, Vector3(sx * 1.23, 2.22, 0.0), Vector3(0.04, 0.86, 8.0), C_GLASS)
		MeshKit.box(st_det, Vector3(sx * 1.24, 1.15, -0.2), Vector3(0.03, 0.16, 7.6), Color(0.95, 0.95, 0.95))
		MeshKit.box(st_det, Vector3(sx * 0.80, 0.86, -4.42), Vector3(0.48, 0.20, 0.05), C_LAMP_F)
		MeshKit.box(st_det, Vector3(sx * 0.92, 1.10, 4.42), Vector3(0.30, 0.36, 0.05), C_LAMP_R)
		_wheel(st_det, sx * 1.12, -2.85, 0.50, 0.32)
		_wheel(st_det, sx * 1.12, 2.65, 0.50, 0.32)
	MeshKit.box(st_det, Vector3(0, 0.54, 0.0), Vector3(2.46, 0.22, 8.6), C_DARK)


# ------------------------------------------------------------ 특수 차량 (탱크 · 스포츠카)

static func build_tank() -> ArrayMesh:
	var key := "tank_mesh"
	if _cache.has(key):
		return _cache[key]
	var st_body := MeshKit.begin()
	var st_det := MeshKit.begin()
	# 차체 (육각 단면)
	MeshKit.box(st_body, Vector3(0, 0.95, 0.15), Vector3(2.55, 0.95, 4.6), Color.WHITE)
	MeshKit.box(st_body, Vector3(0, 1.48, -0.05), Vector3(1.95, 0.34, 2.6), Color.WHITE)
	# 포탑
	MeshKit.sphere(st_body, Vector3(0, 1.78, 0.05), Vector3(1.05, 0.48, 1.25), 14, 8, Color.WHITE)
	# 포신 (앞 -Z)
	var barrel_col := Color(0.30, 0.36, 0.24)
	MeshKit.cylinder(st_body, Vector3(0, 1.80, -0.9), Vector3(0, 1.82, -4.3), 0.17, 0.14, 10, barrel_col, true)
	MeshKit.cylinder(st_body, Vector3(0, 1.82, -4.05), Vector3(0, 1.825, -4.5), 0.21, 0.21, 10, barrel_col, true)
	# 해치 + 머신건
	MeshKit.cylinder(st_body, Vector3(0.35, 2.18, 0.35), Vector3(0.35, 2.30, 0.35), 0.34, 0.30, 10, barrel_col, true)
	# 궤도 (양옆 검은 박스 + 전륜/후륜/보기륜)
	for sx in [-1.0, 1.0]:
		MeshKit.box(st_det, Vector3(sx * 1.42, 0.55, 0.1), Vector3(0.62, 1.10, 5.3), Color(0.14, 0.15, 0.18))
		MeshKit.box(st_det, Vector3(sx * 1.42, 0.55, 0.1), Vector3(0.68, 0.30, 5.4), Color(0.22, 0.23, 0.27))
		for k in 5:
			var zz: float = -2.0 + float(k) * 1.02
			MeshKit.disc(st_det, Vector3(sx * 1.745, 0.50, zz), Vector3(sx, 0, 0), 0.40, 10, Color(0.34, 0.37, 0.43))
			MeshKit.disc(st_det, Vector3(sx * 1.75, 0.50, zz), Vector3(sx, 0, 0), 0.18, 8, Color(0.72, 0.76, 0.82))
		# 헤드라이트
		MeshKit.box(st_det, Vector3(sx * 0.95, 1.25, -2.33), Vector3(0.36, 0.16, 0.06), Color(1.0, 0.92, 0.55))
		# 예비 연료통/도구함
		MeshKit.box(st_det, Vector3(sx * 1.30, 1.50, 1.6), Vector3(0.24, 0.36, 1.1), Color(0.36, 0.42, 0.28))
	# 앞 타이어 가드 + 뒤 스포일러
	MeshKit.box(st_det, Vector3(0, 0.62, -2.55), Vector3(2.6, 0.42, 0.25), Color(0.30, 0.36, 0.24))
	MeshKit.box(st_det, Vector3(0, 0.55, 2.74), Vector3(2.6, 0.36, 0.22), Color(0.30, 0.36, 0.24))
	# 배기 그릴
	for k2 in 4:
		MeshKit.box(st_det, Vector3(-0.45 + 0.3 * float(k2), 1.05, 2.80), Vector3(0.16, 0.30, 0.05), Color(0.08, 0.09, 0.1))
	var mesh := ArrayMesh.new()
	MeshKit.commit(st_body, mesh, Mats.toon(Color(0.44, 0.52, 0.30), 0.05, 0.3, 26.0, 0.15))
	MeshKit.commit(st_det, mesh, Mats.toon(Color.WHITE, 0.0, 0.0, 30.0, 0.0, 0.0, true))
	_cache[key] = mesh
	return mesh


static func build_sport() -> ArrayMesh:
	var key := "sport_mesh"
	if _cache.has(key):
		return _cache[key]
	var st_body := MeshKit.begin()
	var st_det := MeshKit.begin()
	# 낮고 넓은 쐐기형 스포츠카 (앞 -Z)
	MeshKit.box(st_body, Vector3(0, 0.56, 0.0), Vector3(1.96, 0.42, 4.25), Color.WHITE)
	MeshKit.box(st_body, Vector3(0, 0.80, -1.2), Vector3(1.80, 0.16, 1.6), Color.WHITE)
	MeshKit.box(st_body, Vector3(0, 0.82, 0.45), Vector3(1.55, 0.42, 1.75), Color.WHITE)
	MeshKit.box(st_body, Vector3(0, 1.04, 0.55), Vector3(1.28, 0.06, 1.25), Color.WHITE)
	# 스트라이프
	MeshKit.box(st_det, Vector3(0, 0.89, 0.45), Vector3(0.28, 0.02, 4.1), Color(1.0, 0.95, 0.85))
	# 유리
	MeshKit.box(st_det, Vector3(0, 0.86, -0.45), Vector3(1.36, 0.32, 0.06), C_GLASS)
	MeshKit.box(st_det, Vector3(0, 0.86, 1.34), Vector3(1.36, 0.30, 0.06), C_GLASS)
	for sx in [-1.0, 1.0]:
		MeshKit.box(st_det, Vector3(sx * 0.785, 0.86, 0.45), Vector3(0.04, 0.28, 1.5), C_GLASS)
		MeshKit.box(st_det, Vector3(sx * 0.80, 0.62, -2.0), Vector3(0.40, 0.12, 0.10), C_LAMP_F)
		MeshKit.box(st_det, Vector3(sx * 0.68, 0.66, 2.13), Vector3(0.42, 0.10, 0.05), C_LAMP_R)
		_wheel(st_det, sx * 0.86, -1.40, 0.36, 0.28)
		_wheel(st_det, sx * 0.86, 1.30, 0.38, 0.30)
	# 리어 윙 + 디퓨저
	MeshKit.box(st_body, Vector3(0, 1.10, 2.02), Vector3(1.90, 0.06, 0.42), Color.WHITE)
	for sx2 in [-1.0, 1.0]:
		MeshKit.box(st_body, Vector3(sx2 * 0.78, 0.96, 2.02), Vector3(0.08, 0.30, 0.16), Color.WHITE)
		MeshKit.box(st_det, Vector3(sx2 * 0.42, 0.42, 2.16), Vector3(0.26, 0.12, 0.06), C_DARK)
	MeshKit.box(st_det, Vector3(0, 0.42, 2.14), Vector3(1.7, 0.14, 0.06), C_DARK)
	var mesh := ArrayMesh.new()
	MeshKit.commit(st_body, mesh, Mats.toon(Color(1.0, 0.20, 0.16), 0.04, 0.8, 34.0, 0.2))
	MeshKit.commit(st_det, mesh, Mats.toon(Color.WHITE, 0.0, 0.0, 30.0, 0.0, 0.0, true))
	_cache[key] = mesh
	return mesh


# ------------------------------------------------------------ 아이템 / 램프

static func build_coin() -> ArrayMesh:
	var key := "coin_mesh"
	if _cache.has(key):
		return _cache[key]
	var st := MeshKit.begin()
	var gold := Color(1.0, 0.82, 0.18)
	var gold_d := Color(0.92, 0.62, 0.10)
	MeshKit.cylinder(st, Vector3(0, -0.07, 0), Vector3(0, 0.07, 0), 0.58, 0.58, 10, gold, true)
	MeshKit.cylinder(st, Vector3(0, 0.07, 0), Vector3(0, 0.09, 0), 0.40, 0.36, 10, gold_d, true)
	MeshKit.cylinder(st, Vector3(0, -0.09, 0), Vector3(0, -0.07, 0), 0.36, 0.40, 10, gold_d, true)
	var mesh: ArrayMesh = st.commit()
	mesh.surface_set_material(0, null)
	var out := ArrayMesh.new()
	var st2 := MeshKit.begin()
	MeshKit.cylinder(st2, Vector3(0, -0.07, 0), Vector3(0, 0.07, 0), 0.58, 0.58, 10, Color.WHITE, true)
	MeshKit.cylinder(st2, Vector3(0, 0.07, 0), Vector3(0, 0.09, 0), 0.40, 0.36, 10, Color.WHITE, true)
	MeshKit.cylinder(st2, Vector3(0, -0.09, 0), Vector3(0, -0.07, 0), 0.36, 0.40, 10, Color.WHITE, true)
	MeshKit.commit(st2, out, Mats.toon(gold, 0.04, 0.9, 38.0, 0.3, 0.35, false))
	_cache[key] = out
	return out


static func build_fuel_can() -> ArrayMesh:
	var key := "fuel_mesh"
	if _cache.has(key):
		return _cache[key]
	var st_b := MeshKit.begin()
	var st_d := MeshKit.begin()
	MeshKit.box(st_b, Vector3(0, 0.5, 0), Vector3(0.8, 0.95, 0.36), Color.WHITE)
	MeshKit.box(st_b, Vector3(0.18, 1.04, 0), Vector3(0.22, 0.16, 0.22), Color.WHITE)
	MeshKit.box(st_b, Vector3(-0.24, 1.0, 0), Vector3(0.30, 0.14, 0.12), Color.WHITE)
	MeshKit.box(st_d, Vector3(0, 0.5, 0.19), Vector3(0.46, 0.50, 0.02), Color(0.98, 0.98, 0.96))
	MeshKit.box(st_d, Vector3(0, 0.5, -0.19), Vector3(0.46, 0.50, 0.02), Color(0.98, 0.98, 0.96))
	MeshKit.box(st_d, Vector3(0, 0.50, 0), Vector3(0.10, 0.36, 0.06), Color(0.98, 0.98, 0.96))
	var mesh := ArrayMesh.new()
	MeshKit.commit(st_b, mesh, Mats.toon(Color(0.95, 0.26, 0.22), 0.04, 0.5, 30.0, 0.2))
	MeshKit.commit(st_d, mesh, Mats.toon(Color.WHITE, 0.0, 0.0, 30.0, 0.0, 0.0, true))
	_cache[key] = mesh
	return mesh


static func build_pickup(kind: String) -> ArrayMesh:
	# 탱크/스포츠 변신 아이템 상자 (회전하는 아이콘 배지)
	var key := "pickup_" + kind
	if _cache.has(key):
		return _cache[key]
	var st := MeshKit.begin()
	var c_main: Color = Color(0.34, 0.62, 0.30) if kind == "tank" else Color(1.0, 0.25, 0.20)
	var c_trim: Color = Color(1.0, 0.86, 0.25) if kind == "tank" else Color(1.0, 0.86, 0.25)
	MeshKit.box(st, Vector3(0, 0.85, 0), Vector3(1.5, 1.5, 1.5), c_main, Basis(Vector3(0, 1, 0), PI * 0.25))
	MeshKit.box(st, Vector3(0, 0.85, 0), Vector3(1.62, 0.30, 1.62), c_trim, Basis(Vector3(0, 1, 0), PI * 0.25))
	if kind == "tank":
		MeshKit.box(st, Vector3(0, 0.85, 0), Vector3(0.86, 0.86, 2.0), Color(0.20, 0.24, 0.18), Basis(Vector3(0, 1, 0), PI * 0.25))
	else:
		MeshKit.box(st, Vector3(0, 0.85, 0), Vector3(1.7, 0.30, 0.5), Color(0.98, 0.98, 0.95), Basis(Vector3(0, 1, 0), PI * 0.25))
	var mesh: ArrayMesh = st.commit()
	var out := ArrayMesh.new()
	var st2 := MeshKit.begin()
	MeshKit.box(st2, Vector3(0, 0.85, 0), Vector3(1.5, 1.5, 1.5), Color.WHITE, Basis(Vector3(0, 1, 0), PI * 0.25))
	MeshKit.box(st2, Vector3(0, 0.85, 0), Vector3(1.62, 0.30, 1.62), Color.WHITE, Basis(Vector3(0, 1, 0), PI * 0.25))
	if kind == "tank":
		MeshKit.box(st2, Vector3(0, 0.85, 0), Vector3(0.86, 0.86, 2.0), Color.WHITE, Basis(Vector3(0, 1, 0), PI * 0.25))
	else:
		MeshKit.box(st2, Vector3(0, 0.85, 0), Vector3(1.7, 0.30, 0.5), Color.WHITE, Basis(Vector3(0, 1, 0), PI * 0.25))
	MeshKit.commit(st2, out, Mats.toon(c_main, 0.05, 0.6, 30.0, 0.3, 0.25))
	_cache[key] = out
	return out


static func build_ramp(roll: bool) -> ArrayMesh:
	var key := "ramp_mesh_" + ("roll" if roll else "flat")
	if _cache.has(key):
		return _cache[key]
	# 상판(램프 셰이더) + 옆면/뒷면(짙은 색) — 3m 폭, 4.2m 길이, 1.15m 높이
	var st_top := SurfaceTool.new()
	st_top.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_side := MeshKit.begin()
	var w: float = 1.55
	var length: float = 4.4
	var h: float = 1.25
	var z0: float = 2.2   # 뒤(낮은 쪽, 플레이어 접근)
	var z1: float = -2.2  # 앞(높은 쪽)
	var a := Vector3(-w, 0.02, z0)
	var b := Vector3(w, 0.02, z0)
	var c := Vector3(w, h, z1)
	var d := Vector3(-w, h, z1)
	# 상판 UV: x 0..1, y 0(아래)..1(꼭대기)
	var pts: Array = [[a, Vector2(0, 0)], [b, Vector2(1, 0)], [c, Vector2(1, 1)], [d, Vector2(0, 1)]]
	# 앞면(위)이 +Y 를 향하도록 와인딩
	var cr: Vector3 = (b - a).cross(c - a)
	if cr.dot(Vector3.UP) > 0.0:
		pts = [[a, Vector2(0, 0)], [d, Vector2(0, 1)], [c, Vector2(1, 1)], [b, Vector2(1, 0)]]
	for idx in [0, 2, 1, 0, 3, 2]:
		var p: Array = pts[idx]
		st_top.set_normal(Vector3(0, 1, 0))
		st_top.set_uv(p[1])
		st_top.add_vertex(p[0])
	# 옆 삼각/뒤 면 (짙은 네이비)
	var side_col := Color(0.13, 0.15, 0.22)
	var tri_l := [a, d, Vector3(-w, 0.02, z1)]
	var tri_r := [b, Vector3(w, 0.02, z1), c]
	MeshKit.tri(st_side, a, d, Vector3(-w, 0.02, z1), Vector3(-1, 0.2, 0), side_col)
	MeshKit.tri(st_side, b, Vector3(w, 0.02, z1), c, Vector3(1, 0.2, 0), side_col)
	MeshKit.quad(st_side, c, d, Vector3(-w, 0.02, z1), Vector3(w, 0.02, z1), Vector3(0, 0, -1), side_col)
	MeshKit.quad(st_side, a, b, c, d, Vector3(0, -0.4, 0), side_col)
	if roll:
		# 롤 램프: 좌우에 청록 기둥 + 별 장식
		for sx in [-1.0, 1.0]:
			MeshKit.box(st_side, Vector3(sx * (w + 0.14), h * 0.55, z1 + 0.5), Vector3(0.22, h * 1.1 + 0.3, 0.30), Color(0.15, 0.85, 0.95))
			MeshKit.box(st_side, Vector3(sx * (w + 0.14), h * 1.12, z1 + 0.5), Vector3(0.34, 0.18, 0.42), Color(1.0, 0.90, 0.30))
	var mesh := ArrayMesh.new()
	MeshKit.commit(st_top, mesh, Mats.ramp())
	MeshKit.commit(st_side, mesh, Mats.toon(Color.WHITE, 0.0, 0.3, 30.0, 0.0, 0.0, true))
	_cache[key] = mesh
	return mesh
