class_name Gv80Builder
extends RefCounted
## 주인공 화이트 제네시스 GV80 — 100% 절차적 고디테일 카툰 3D 메쉬.
## 곡면 로프트(스테이션 22개 × 링 34점) 차체 + 유리/크롬/램프/그릴/머플러/휠/레터링.
## 전면 -Z, 위 +Y, 오른쪽 +X (실차 비율: 길이 4.94m · 폭 1.97m · 높이 1.72m · 휠베이스 3.0m)

const AXLE_F := -1.52
const AXLE_R := 1.48
const WHEEL_Y := 0.385
const WHEEL_X := 0.855
const WHEEL_R := 0.385

## [z, y_bottom, y_belt, y_top, w_bottom, w_belt, w_top]
const STATIONS := [
	[-2.470, 0.48, 0.84, 1.005, 0.60, 0.81, 0.70],
	[-2.430, 0.33, 0.88, 1.045, 0.75, 0.90, 0.77],
	[-2.300, 0.285, 0.92, 1.06, 0.83, 0.955, 0.84],
	[-2.000, 0.27, 0.94, 1.07, 0.86, 0.985, 0.88],
	[-1.700, 0.27, 0.95, 1.07, 0.86, 0.995, 0.885],
	[-1.520, 0.27, 0.96, 1.075, 0.86, 1.0, 0.89],
	[-1.250, 0.27, 0.97, 1.08, 0.86, 0.995, 0.90],
	[-1.060, 0.27, 0.98, 1.085, 0.86, 0.985, 0.90],
	[-0.860, 0.27, 0.99, 1.25, 0.86, 0.985, 0.80],
	[-0.560, 0.27, 1.0, 1.44, 0.86, 0.985, 0.725],
	[-0.260, 0.27, 1.0, 1.635, 0.86, 0.985, 0.695],
	[0.020, 0.27, 1.0, 1.705, 0.86, 0.985, 0.705],
	[0.400, 0.27, 1.0, 1.725, 0.86, 0.985, 0.71],
	[0.900, 0.27, 1.0, 1.725, 0.86, 0.985, 0.71],
	[1.300, 0.27, 1.0, 1.71, 0.86, 0.99, 0.70],
	[1.650, 0.27, 1.0, 1.69, 0.86, 0.995, 0.68],
	[1.950, 0.27, 1.0, 1.665, 0.86, 0.995, 0.65],
	[2.150, 0.28, 1.0, 1.62, 0.85, 0.99, 0.66],
	[2.250, 0.29, 1.0, 1.47, 0.84, 0.985, 0.68],
	[2.360, 0.31, 1.0, 1.32, 0.83, 0.975, 0.72],
	[2.430, 0.34, 1.0, 1.21, 0.81, 0.965, 0.76],
	[2.470, 0.50, 0.96, 1.12, 0.66, 0.90, 0.80],
]

const L_STEPS := 6
const U_STEPS := 10

# ---- 팔레트 ----
const C_PAINT := Color(0.925, 0.94, 0.97)
const C_GLASS := Color(0.07, 0.12, 0.23)
const C_CHROME := Color(0.80, 0.84, 0.90)
const C_DARK := Color(0.095, 0.11, 0.145)
const C_TIRE := Color(0.07, 0.075, 0.095)
const C_RIM := Color(0.34, 0.38, 0.47)
const C_LAMP_F := Color(0.86, 0.95, 1.0)
const C_LAMP_R := Color(1.0, 0.12, 0.08)

static var _cached_mesh: ArrayMesh = null
static var _cached_wheel: ArrayMesh = null


# ------------------------------------------------------------------ 메쉬 진입점

static func build() -> Node3D:
	var root := Node3D.new()
	root.name = "GV80"
	if _cached_mesh == null:
		_cached_mesh = _build_body_mesh()
	var body := MeshInstance3D.new()
	body.name = "Body"
	body.mesh = _cached_mesh
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	root.add_child(body)

	if _cached_wheel == null:
		_cached_wheel = _build_wheel_mesh()
	var wheels := {"WheelFL": Vector3(-WHEEL_X, WHEEL_Y, AXLE_F), "WheelFR": Vector3(WHEEL_X, WHEEL_Y, AXLE_F),
		"WheelRL": Vector3(-WHEEL_X, WHEEL_Y, AXLE_R), "WheelRR": Vector3(WHEEL_X, WHEEL_Y, AXLE_R)}
	for wname in wheels.keys():
		var w := MeshInstance3D.new()
		w.name = wname
		w.mesh = _cached_wheel
		w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		var p: Vector3 = wheels[wname]
		w.position = p
		if p.x < 0.0:
			w.rotation.y = PI
		root.add_child(w)

	# 램프 글로우 (가산 빌보드 할로)
	_add_halo(root, "HeadGlowL", Vector3(-0.71, 0.945, -2.52), Vector2(0.95, 0.42), C_LAMP_F, 1.15)
	_add_halo(root, "HeadGlowR", Vector3(0.71, 0.945, -2.52), Vector2(0.95, 0.42), C_LAMP_F, 1.15)
	_add_halo(root, "TailGlowC", Vector3(0.0, 1.0, 2.53), Vector2(2.05, 0.46), Color(1.0, 0.16, 0.08), 1.05)

	# 부스트 불꽃 (기본 숨김)
	for side in [-1.0, 1.0]:
		var flame := _make_flame()
		flame.name = "BoostFlameL" if side < 0.0 else "BoostFlameR"
		flame.position = Vector3(0.62 * side, 0.43, 2.52)
		flame.visible = false
		root.add_child(flame)
	return root


static func _add_halo(root: Node3D, nm: String, pos: Vector3, size: Vector2, color: Color, energy: float) -> void:
	var q := QuadMesh.new()
	q.size = size
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = q
	mi.material_override = Mats.halo(color, energy)
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)


static func _make_flame() -> MeshInstance3D:
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.11
	cone.height = 0.9
	cone.radial_segments = 10
	cone.rings = 1
	var mi := MeshInstance3D.new()
	mi.mesh = cone
	mi.material_override = Mats.emissive(Color(0.45, 0.82, 1.0), 1.8)
	mi.rotation.x = -PI / 2.0
	mi.position = Vector3(0, 0, 0.45)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


# ------------------------------------------------------------------ 로프트 수학

static func _station(z: float) -> Array:
	var n: int = STATIONS.size()
	if z <= float(STATIONS[0][0]):
		return STATIONS[0]
	if z >= float(STATIONS[n - 1][0]):
		return STATIONS[n - 1]
	for i in n - 1:
		var a: Array = STATIONS[i]
		var b: Array = STATIONS[i + 1]
		var z0: float = float(a[0])
		var z1: float = float(b[0])
		if z >= z0 and z <= z1:
			var f: float = (z - z0) / maxf(1e-6, z1 - z0)
			var out: Array = [z]
			for k in range(1, 7):
				out.append(lerpf(float(a[k]), float(b[k]), f))
			return out
	return STATIONS[n - 1]


## 윗면(어깨~루프) 호: a ∈ [0, π/2] (0 = 벨트라인, π/2 = 루프 가장자리)
static func _upper_pt(s: Array, a: float, side: float) -> Vector3:
	var y_belt: float = float(s[2])
	var y_top: float = float(s[3])
	var w_belt: float = float(s[5])
	var w_top: float = float(s[6])
	var c: float = pow(cos(a), 0.6)
	var sn: float = pow(sin(a), 0.6)
	var x: float = w_top + (w_belt - w_top) * c
	var y: float = y_belt + (y_top - y_belt) * sn
	return Vector3(x * side, y, float(s[0]))


## 아랫면(록커~벨트라인) 호: a ∈ [0, π/2] (0 = 바닥 중앙, π/2 = 벨트라인)
static func _lower_pt(s: Array, a: float, side: float) -> Vector3:
	var y_bot: float = float(s[1])
	var y_belt: float = float(s[2])
	var w_bot: float = float(s[4])
	var w_belt: float = float(s[5])
	var sn: float = pow(sin(a), 0.5)
	var cs: float = pow(cos(a), 0.5)
	var tuck: float = lerpf(w_bot / w_belt, 1.0, smoothstep(0.0, 0.62, a / (PI * 0.5)))
	var x: float = w_belt * sn * tuck
	var y: float = y_bot + (y_belt - y_bot) * (1.0 - cs)
	return Vector3(x * side, y, float(s[0]))


static func _ring(z: float) -> Array:
	var s := _station(z)
	var pts: Array = []
	# 오른쪽: 바닥 중앙 → 아랫 호 → 윗 호 → 루프 가장자리
	pts.append(Vector3(0.0, float(s[1]), z))
	for k in range(1, L_STEPS + 1):
		pts.append(_lower_pt(s, PI * 0.5 * float(k) / float(L_STEPS), 1.0))
	for k in range(1, U_STEPS + 1):
		pts.append(_upper_pt(s, PI * 0.5 * float(k) / float(U_STEPS), 1.0))
	pts.append(Vector3(0.0, float(s[3]), z))
	for k in range(U_STEPS, 0, -1):
		pts.append(_upper_pt(s, PI * 0.5 * float(k) / float(U_STEPS), -1.0))
	for k in range(L_STEPS, 0, -1):
		pts.append(_lower_pt(s, PI * 0.5 * float(k) / float(L_STEPS), -1.0))
	return pts


static func _ring_normal(rings: Array, i: int, j: int) -> Vector3:
	var nr: int = rings.size()
	var ring: Array = rings[i]
	var n_pts: int = ring.size()
	var p: Vector3 = ring[j]
	var p_prev_z: Vector3 = rings[maxi(0, i - 1)][j]
	var p_next_z: Vector3 = rings[mini(nr - 1, i + 1)][j]
	var p_prev: Vector3 = ring[(j - 1 + n_pts) % n_pts]
	var p_next: Vector3 = ring[(j + 1) % n_pts]
	# 모서리(루프/바닥 중앙)에서는 링 접선이 ±X 방향이 되도록 미러 이웃 사용
	var pz: Vector3 = (p_next_z - p_prev_z)
	if pz.length_squared() < 1e-10:
		pz = Vector3(0, 0, 1)
	var pr: Vector3 = (p_next - p_prev)
	if pr.length_squared() < 1e-10:
		pr = Vector3(1, 0, 0)
	var n: Vector3 = pz.cross(pr)
	if n.length_squared() < 1e-12:
		return Vector3(0, 1, 0)
	n = n.normalized()
	var s: Array = _station(p.z)
	var center := Vector3(0.0, (float(s[1]) + float(s[3])) * 0.5, p.z)
	if n.dot(p - center) < 0.0:
		n = -n
	return n


## 표면 위 점 + 바깥 노멀 (side patch 용): upper=true → 윗 호, false → 아랫 호
static func _surf(z: float, a: float, side: float, upper: bool = true) -> Array:
	var s := _station(z)
	var p: Vector3 = _upper_pt(s, a, side) if upper else _lower_pt(s, a, side)
	var dz: float = 0.02
	var da: float = 0.02
	var pz: Vector3 = _arc_pt(z + dz, a, side, upper) - _arc_pt(z - dz, a, side, upper)
	var pa: Vector3 = _arc_pt(z, a + da, side, upper) - _arc_pt(z, a - da, side, upper)
	var n: Vector3 = pz.cross(pa)
	if n.length_squared() < 1e-12:
		n = Vector3(side, 0, 0)
	n = n.normalized()
	var s2 := _station(z)
	var center := Vector3(0.0, (float(s2[1]) + float(s2[3])) * 0.5, z)
	if n.dot(p - center) < 0.0:
		n = -n
	return [p, n]


static func _arc_pt(z: float, a: float, side: float, upper: bool) -> Vector3:
	var s := _station(z)
	var ac: float = clampf(a, 0.0, PI * 0.5)
	return _upper_pt(s, ac, side) if upper else _lower_pt(s, ac, side)


## (z, a) 곡면 패치 — a0/a1 은 z 의 정규화(0..1)에 따라 달라질 수 있다.
static func _surface_patch(st: SurfaceTool, z0: float, z1: float, a0_fn: Callable, a1_fn: Callable,
		side: float, offset: float, color: Color, upper: bool = true, nz: int = 8, na: int = 5) -> void:
	var grid: Array = []
	var ngrid: Array = []
	for i in nz + 1:
		var fz: float = float(i) / float(nz)
		var z: float = lerpf(z0, z1, fz)
		var a0: float = float(a0_fn.call(fz)) + 0.006
		var a1: float = float(a1_fn.call(fz)) - 0.006
		var row: Array = []
		var nrow: Array = []
		for j in na + 1:
			var fa: float = float(j) / float(na)
			var a: float = lerpf(a0, a1, fa)
			var sp: Array = _surf(z, a, side, upper)
			var p: Vector3 = sp[0]
			var n: Vector3 = sp[1]
			row.append(p + n * offset)
			nrow.append(n)
		grid.append(row)
		ngrid.append(nrow)
	for i in nz:
		for j in na:
			MeshKit.quad_n(st, grid[i][j], grid[i][j + 1], grid[i + 1][j + 1], grid[i + 1][j],
				ngrid[i][j], ngrid[i][j + 1], ngrid[i + 1][j + 1], ngrid[i + 1][j], color)


## 루프/후드 덱 위 평평한 윗면 패치 (u: -1..1 폭 비율)
static func _top_patch(st: SurfaceTool, z0: float, z1: float, u0: float, u1: float, offset: float,
		color: Color, nz: int = 8, nu: int = 4) -> void:
	var grid: Array = []
	var ngrid: Array = []
	for i in nz + 1:
		var fz: float = float(i) / float(nz)
		var z: float = lerpf(z0, z1, fz)
		var row: Array = []
		var nrow: Array = []
		for j in nu + 1:
			var u: float = lerpf(u0, u1, float(j) / float(nu))
			var dz: float = 0.02
			var du: float = 0.02
			var tz: Vector3 = _top_raw(z + dz, u) - _top_raw(z - dz, u)
			var tu: Vector3 = _top_raw(z, u + du) - _top_raw(z, u - du)
			var n: Vector3 = tz.cross(tu)
			if n.y < 0.0:
				n = -n
			n = n.normalized()
			var p: Vector3 = _top_pt(z, u) + n * offset
			row.append(p)
			nrow.append(n)
		grid.append(row)
		ngrid.append(nrow)
	for i in nz:
		for j in nu:
			MeshKit.quad_n(st, grid[i][j], grid[i][j + 1], grid[i + 1][j + 1], grid[i + 1][j],
				ngrid[i][j], ngrid[i][j + 1], ngrid[i + 1][j + 1], ngrid[i + 1][j], color)


static func _top_raw(z: float, u: float) -> Vector3:
	var s := _station(z)
	var w_top: float = float(s[6])
	return Vector3(u * w_top, float(s[3]), z)


static func _top_pt(z: float, u: float) -> Vector3:
	# 루프는 살짝 아치 (가운데가 1.2cm 높음)
	var p: Vector3 = _top_raw(z, u)
	p.y += (1.0 - u * u) * 0.012
	return p


# ------------------------------------------------------------------ 차체 메쉬

static func _build_body_mesh() -> ArrayMesh:
	var st_paint := MeshKit.begin()
	var st_glass := MeshKit.begin()
	var st_chrome := MeshKit.begin()
	var st_dark := MeshKit.begin()
	var st_lamp_f := MeshKit.begin()
	var st_lamp_r := MeshKit.begin()
	var st_detail := MeshKit.begin()

	_build_shell(st_paint)
	_build_glass(st_glass, st_dark)
	_build_chrome(st_chrome)
	_build_front(st_paint, st_chrome, st_dark, st_lamp_f, st_detail)
	_build_rear(st_paint, st_chrome, st_dark, st_lamp_r, st_detail)
	_build_sides(st_paint, st_chrome, st_dark, st_detail)
	_build_roof(st_paint, st_chrome, st_dark, st_detail)
	_build_interior(st_dark)

	var mesh := ArrayMesh.new()
	MeshKit.commit(st_paint, mesh, Mats.toon(C_PAINT, 0.016, 0.75, 24.0, 0.22))
	MeshKit.commit(st_glass, mesh, Mats.toon(C_GLASS, 0.0, 1.5, 55.0, 0.0, 0.04))
	MeshKit.commit(st_chrome, mesh, Mats.toon(C_CHROME, 0.0, 1.2, 65.0, 0.15))
	MeshKit.commit(st_dark, mesh, Mats.toon(C_DARK, 0.0, 0.35, 30.0))
	MeshKit.commit(st_lamp_f, mesh, Mats.emissive(C_LAMP_F, 2.2))
	MeshKit.commit(st_lamp_r, mesh, Mats.emissive(C_LAMP_R, 2.0))
	MeshKit.commit(st_detail, mesh, Mats.toon(Color.WHITE, 0.0, 0.0, 30.0, 0.0, 0.0, true))
	return mesh


static func _build_shell(st: SurfaceTool) -> void:
	# 스테이션 링 배열
	var zs: Array = []
	for s in STATIONS:
		zs.append(float(s[0]))
	# 앞뒤 랩 보간 (스테이션 사이 2등분 추가 → 곡면 매끈)
	var fine: Array = []
	for i in range(0, zs.size() - 1):
		fine.append(float(zs[i]))
		fine.append((float(zs[i]) + float(zs[i + 1])) * 0.5)
	fine.append(float(zs[zs.size() - 1]))
	var rings: Array = []
	for z in fine:
		rings.append(_ring(float(z)))
	var nr: int = rings.size()
	var npts: int = (rings[0] as Array).size()
	var normals: Array = []
	for i in nr:
		var row: Array = []
		for j in npts:
			row.append(_ring_normal(rings, i, j))
		normals.append(row)
	for i in nr - 1:
		for j in npts:
			var j2: int = (j + 1) % npts
			var a: Vector3 = rings[i][j]
			var b: Vector3 = rings[i][j2]
			var c: Vector3 = rings[i + 1][j2]
			var d: Vector3 = rings[i + 1][j]
			var na: Vector3 = normals[i][j]
			var nb: Vector3 = normals[i][j2]
			var nc: Vector3 = normals[i + 1][j2]
			var nd: Vector3 = normals[i + 1][j]
			var hint: Vector3 = na + nb + nc + nd
			if hint.length_squared() < 1e-8:
				continue
			# 바닥면(노멀이 아래)은 건너뜀 (보이지 않음 → 트라이 절약)
			if (na.y + nb.y + nc.y + nd.y) < -2.4 and (a.y + b.y + c.y + d.y) * 0.25 < 0.30:
				continue
			MeshKit.quad_n(st, a, b, c, d, na, nb, nc, nd, C_PAINT)
	# 앞·뒤 캡 (팬)
	_cap(st, rings[0], -Vector3(0, 0, 1))
	_cap(st, rings[nr - 1], Vector3(0, 0, 1))


static func _cap(st: SurfaceTool, ring: Array, normal: Vector3) -> void:
	var c := Vector3.ZERO
	for p in ring:
		c += p
	c /= float(ring.size())
	var n: int = ring.size()
	for j in n:
		var a: Vector3 = ring[j]
		var b: Vector3 = ring[(j + 1) % n]
		MeshKit.tri(st, c, a, b, normal, C_PAINT)


static func _build_glass(st_glass: SurfaceTool, st_dark: SurfaceTool) -> void:
	# --- 측면 유리 (앞문 / 뒷문 / 쿼터) : a ∈ [0.05, 0.86] rad 근처, 트림 여유
	for side in [1.0, -1.0]:
		# 블랙 프레임(유리보다 살짝 크게) → 유리
		_side_window(st_dark, side, -0.985, 0.365, 0.045, 0.885, 0.004)
		_side_window(st_dark, side, 0.425, 1.235, 0.045, 0.885, 0.004)
		_side_window(st_dark, side, 1.285, 2.06, 0.075, 0.86, 0.004)
		_side_window(st_glass, side, -0.955, 0.34, 0.075, 0.855, 0.011)
		_side_window(st_glass, side, 0.45, 1.21, 0.075, 0.855, 0.011)
		# 쿼터 글라스: 뒤로 갈수록 위쪽이 좁아지는 사다리꼴
		_surface_patch(st_glass, 1.30, 2.04,
			func(fz: float) -> float: return 0.10 + 0.10 * fz,
			func(fz: float) -> float: return 0.83 - 0.36 * fz, side, 0.011, Color.WHITE, true, 8, 5)
	# --- 앞 유리 (루프 덱 위) : 블랙 서라운드 + 유리
	_top_patch(st_dark, -0.885, -0.045, -1.0, 1.0, 0.012, Color.WHITE, 10, 4)
	_top_patch(st_glass, -0.845, -0.085, -0.93, 0.93, 0.022, Color.WHITE, 10, 4)
	# --- 뒷 유리
	_top_patch(st_dark, 2.105, 2.45, -1.0, 1.0, 0.012, Color.WHITE, 10, 4)
	_top_patch(st_glass, 2.15, 2.41, -0.90, 0.90, 0.022, Color.WHITE, 10, 4)


static func _side_window(st: SurfaceTool, side: float, z0: float, z1: float, a0: float, a1: float, offset: float) -> void:
	_surface_patch(st, z0, z1,
		func(_f: float) -> float: return a0,
		func(_f: float) -> float: return a1, side, offset, Color.WHITE, true, 7, 5)


static func _build_chrome(st: SurfaceTool) -> void:
	# 윈도우 벨트라인 크롬 스트립 + 루프 레일 + 쿼터 글라스 크롬 몰딩
	for side in [1.0, -1.0]:
		# 벨트라인 크롬 (창문 아래)
		_surface_patch(st, -0.985, 2.08,
			func(_f: float) -> float: return 0.0,
			func(_f: float) -> float: return 0.062, side, 0.014, C_CHROME, true, 12, 1)
		# 루프 레일 (윈도우 위 크롬 라인)
		_surface_patch(st, -0.985, 2.06,
			func(_f: float) -> float: return 0.868,
			func(_f: float) -> float: return 0.915, side, 0.013, C_CHROME, true, 12, 1)
		# B/C 필러 크롬 구분선
		_surface_patch(st, 0.375, 0.415,
			func(_f: float) -> float: return 0.05,
			func(_f: float) -> float: return 0.88, side, 0.015, C_CHROME, true, 1, 4)
		_surface_patch(st, 1.245, 1.275,
			func(_f: float) -> float: return 0.05,
			func(_f: float) -> float: return 0.88, side, 0.015, C_CHROME, true, 1, 4)
		# ? 크롬 실 (도어 하단)
		_surface_patch(st, -1.02, 1.02,
			func(_f: float) -> float: return 0.80,
			func(_f: float) -> float: return 0.86, side, 0.012, C_CHROME, false, 8, 1)
		# 루프 레일 (지붕 위 실버 바)
		var pts := PackedVector3Array()
		for k in 9:
			var z: float = lerpf(0.12, 1.92, float(k) / 8.0)
			var s := _station(z)
			pts.append(Vector3(side * (float(s[6]) - 0.075), float(s[3]) + 0.045, z))
		MeshKit.tube(st, pts, 0.018, 6, C_CHROME)
		# 레일 지지대 3개
		for zz in [0.25, 1.02, 1.80]:
			var s2 := _station(zz)
			MeshKit.box(st, Vector3(side * (float(s2[6]) - 0.075), float(s2[3]) + 0.02, zz), Vector3(0.03, 0.05, 0.12), C_CHROME)
		# 도어 핸들 2개
		for zz in [-0.22, 0.68]:
			MeshKit.box(st, Vector3(side * 0.998, 0.965, zz), Vector3(0.03, 0.036, 0.22), C_CHROME)
		# 프런트 펜더 크롬 벤트 (두 줄)
		MeshKit.box(st, Vector3(side * 0.996, 0.93, -0.92), Vector3(0.02, 0.032, 0.30), C_CHROME)
		MeshKit.box(st, Vector3(side * 0.996, 0.885, -0.92), Vector3(0.02, 0.026, 0.30), C_CHROME)
	# 테일게이트 GENESIS 크롬 레터링은 _build_rear 에서


static func _build_front(st_paint: SurfaceTool, st_chrome: SurfaceTool, st_dark: SurfaceTool, st_lamp: SurfaceTool, st_detail: SurfaceTool) -> void:
	var zf: float = -2.472
	# --- 크레스트 그릴 (방패형): 윗폭 0.98 · 아랫폭 0.60 (y 0.60..1.03)
	var gz: float = zf - 0.020
	# 그릴 크롬 테두리
	var frame := _shield_outline(0.49, 0.60, 0.55, 1.02, gz - 0.008)
	MeshKit.tube(st_chrome, frame, 0.022, 8, C_CHROME)
	# 그릴 아래 크롬 가로 바
	MeshKit.box(st_chrome, Vector3(0, 0.585, gz - 0.01), Vector3(0.56, 0.022, 0.02), C_CHROME)

	# --- 쿼드 헤드램프: 좌우 × 두 줄 (발광) + 검은 하우징
	for side in [1.0, -1.0]:
		for row in 2:
			var y: float = 0.995 - float(row) * 0.082
			var x: float = side * 0.735
			MeshKit.box(st_dark, Vector3(x, y, zf + 0.022), Vector3(0.45, 0.066, 0.05), C_DARK)
			MeshKit.box(st_lamp, Vector3(x, y, zf + 0.002), Vector3(0.415, 0.038, 0.035), Color.WHITE)
		# 코너 램프 크롬/다크 마감
		MeshKit.box(st_dark, Vector3(side * 0.955, 0.955, zf + 0.09), Vector3(0.035, 0.17, 0.16), C_DARK)
		# 프런트 범퍼 사이드 인테이크 (다크)
		MeshKit.box(st_dark, Vector3(side * 0.66, 0.50, zf + 0.035), Vector3(0.30, 0.13, 0.05), C_DARK, Basis(Vector3(0, 0, 1), side * 0.16))
		# 안개등 겸 턴시그널 (앰버)
		MeshKit.box(st_lamp, Vector3(side * 0.80, 0.705, zf + 0.018), Vector3(0.12, 0.032, 0.03), Color(1.0, 0.6, 0.2))
	# --- 하부 범퍼 다크 밴드 + 센터 인테이크
	MeshKit.box(st_dark, Vector3(0, 0.475, zf + 0.030), Vector3(1.44, 0.115, 0.05), C_DARK)
	MeshKit.box(st_dark, Vector3(0, 0.585, zf + 0.020), Vector3(0.60, 0.075, 0.05), C_DARK)
	# 크롬 스키드 립
	MeshKit.box(st_chrome, Vector3(0, 0.405, zf + 0.040), Vector3(1.30, 0.032, 0.05), C_CHROME)
	# 번호판 (흰 판 + GV80)
	MeshKit.box(st_detail, Vector3(0, 0.71, zf + 0.030), Vector3(0.46, 0.115, 0.02), Color(0.97, 0.97, 0.95))
	# 후드 엠블럼
	MeshKit.sphere(st_chrome, Vector3(0, 1.064, -2.33), Vector3(0.055, 0.012, 0.075), 12, 5, C_CHROME)


static func _shield_outline(w_top: float, w_bot: float, y0: float, y1: float, z: float) -> PackedVector3Array:
	var pts := PackedVector3Array()
	var n: int = 28
	for i in n:
		var a: float = TAU * float(i) / float(n)
		# 방패: 위는 둥글고 아래는 좁아지는 초타원
		var cs: float = cos(a)
		var sn: float = sin(a)
		var wide: float = lerpf(w_bot, w_top, smoothstep(-0.9, 0.6, sn))
		# 위쪽은 평평하게 (sn > 0.6 → 뚜껑)
		var x: float = wide * signf(cs) * pow(absf(cs), 0.55)
		var y: float = lerpf(y0, y1, 0.5 + 0.5 * sn * (0.92 if sn > 0.0 else 1.0))
		if sn > 0.55:
			y = lerpf(y0, y1, 0.5 + 0.5 * 0.82) + 0.02 * (1.0 - absf(cs))
		pts.append(Vector3(x, y, z))
	pts.append(pts[0])
	return pts


## 그릴/번호판 같은 "평면 패널" 메쉬 (UV 있음 — 셰이더 패턴용)
static func _panel_surface(w_top: float, y_top: float, y_bot: float, w_bot_ratio: float, z: float, bulge: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cols: int = 8
	var rows: int = 6
	var y0: float = y_bot
	var y1: float = y_top
	var wb: float = w_top * w_bot_ratio
	for i in rows:
		for j in cols:
			var u0: float = float(j) / float(cols)
			var u1: float = float(j + 1) / float(cols)
			var f0: float = float(i) / float(rows)
			var f1: float = float(i + 1) / float(rows)
			# 방패형: 아래로 갈수록 폭이 좁아짐
			var corner := [_puv(u0, f0, w_top, wb, y0, y1, z, bulge), _puv(u1, f0, w_top, wb, y0, y1, z, bulge),
				_puv(u1, f1, w_top, wb, y0, y1, z, bulge), _puv(u0, f1, w_top, wb, y0, y1, z, bulge)]
			var p0: Array = corner[0]
			var p1: Array = corner[1]
			var p2: Array = corner[2]
			var p3: Array = corner[3]
			_panel_tri(st, p0, p1, p2)
			_panel_tri(st, p0, p2, p3)
	return st.commit()


static func _puv(u: float, f: float, w_top: float, wb: float, y0: float, y1: float, z: float, bulge: float) -> Array:
	var w: float = lerpf(wb, w_top, smoothstep(0.0, 0.55, f))
	var x: float = (u - 0.5) * 2.0 * w
	var y: float = lerpf(y0, y1, f)
	# 가운데가 살짝 튀어나온(dome) 그릴
	var b: float = (1.0 - pow((u - 0.5) * 2.0, 2.0)) * (1.0 - pow((f - 0.5) * 2.0, 2.0)) * bulge
	return [Vector3(x, y, z - b), Vector2(u, f)]


static func _panel_tri(st: SurfaceTool, p0: Array, p1: Array, p2: Array) -> void:
	var a: Vector3 = p0[0]
	var b: Vector3 = p1[0]
	var c: Vector3 = p2[0]
	var hint := Vector3(0, 0, -1)
	var cr: Vector3 = (b - a).cross(c - a)
	if cr.dot(hint) > 0.0:
		var tmp: Array = p1
		p1 = p2
		p2 = tmp
		cr = -cr
	if cr.length_squared() < 1e-12:
		return
	var n: Vector3 = (-cr).normalized()
	for pk in [p0, p1, p2]:
		var pp: Array = pk
		st.set_normal(n)
		st.set_uv(pp[1])
		st.set_color(Color.WHITE)
		st.add_vertex(pp[0])


static func _build_rear(st_paint: SurfaceTool, st_chrome: SurfaceTool, st_dark: SurfaceTool, st_lamp: SurfaceTool, st_detail: SurfaceTool) -> void:
	var zr: float = 2.474
	# --- 랩어라운드 두 줄 테일램프 (전폭 발광)
	for row in 2:
		var y: float = 1.05 - float(row) * 0.078
		MeshKit.box(st_dark, Vector3(0, y, zr - 0.002), Vector3(1.84, 0.070, 0.03), C_DARK)
		MeshKit.box(st_lamp, Vector3(0, y, zr + 0.014), Vector3(1.78, 0.040, 0.03), Color.WHITE)
	# 코너 세로 램프 (옆으로 둘러싸는 랩어라운드)
	for side in [1.0, -1.0]:
		MeshKit.box(st_lamp, Vector3(side * 0.925, 1.012, zr - 0.04), Vector3(0.035, 0.155, 0.10), Color.WHITE)
		MeshKit.box(st_lamp, Vector3(side * 0.955, 1.012, zr - 0.13), Vector3(0.03, 0.12, 0.12), Color(1.0, 0.2, 0.12))
	# --- 범퍼 하단 (다크) + 크롬 가니시 + 리플렉터
	MeshKit.box(st_dark, Vector3(0, 0.50, zr - 0.02), Vector3(1.64, 0.20, 0.06), C_DARK)
	MeshKit.box(st_chrome, Vector3(0, 0.615, zr + 0.005), Vector3(1.70, 0.028, 0.035), C_CHROME)
	for side in [1.0, -1.0]:
		MeshKit.box(st_lamp, Vector3(side * 0.74, 0.47, zr + 0.02), Vector3(0.16, 0.03, 0.02), Color(1.0, 0.18, 0.1))
		# 듀얼 5각 머플러 팁
		_pentagon_tip(st_dark, Vector3(side * 0.56, 0.435, zr + 0.005))
		_pentagon_tip(st_dark, Vector3(side * 0.74, 0.435, zr + 0.005))
		# 머플러 크롬 테두리
		_pentagon_tip(st_chrome, Vector3(side * 0.56, 0.435, zr - 0.008), 1.16)
		_pentagon_tip(st_chrome, Vector3(side * 0.74, 0.435, zr - 0.008), 1.16)
	# 번호판 (뒤)
	MeshKit.box(st_detail, Vector3(0, 0.72, zr + 0.012), Vector3(0.50, 0.115, 0.02), Color(0.97, 0.97, 0.95))
	# 리어 스포일러 립 (바디 컬러)
	MeshKit.box(st_paint, Vector3(0, 1.665, 2.205), Vector3(1.30, 0.045, 0.18), C_PAINT, Basis(Vector3(1, 0, 0), -0.10))
	# 스포일러 아래 블랙
	MeshKit.box(st_dark, Vector3(0, 1.625, 2.215), Vector3(1.24, 0.018, 0.14), C_DARK)
	# 리어 와이퍼
	MeshKit.box(st_dark, Vector3(0.02, 1.185, 2.435), Vector3(0.52, 0.020, 0.02), C_DARK, Basis(Vector3(0, 0, 1), 0.16))
	# 샤크핀 안테나
	_shark_fin(st_paint, Vector3(0, 1.722, 1.78))


static func _pentagon_tip(st: SurfaceTool, pos: Vector3, scale_f: float = 1.0) -> void:
	# 앞을 향한 오각형 배기 팁 (z 쪽으로 짧은 프리즘)
	var r: float = 0.052 * scale_f
	var pts: Array = []
	for i in 5:
		var a: float = TAU * float(i) / 5.0 + PI * 0.1
		pts.append(Vector3(cos(a) * r * 1.15, sin(a) * r * 0.82, 0.0))
	var p1 := pos + Vector3(0, 0, 0.09)
	var p0 := pos
	for i in 5:
		var a: Vector3 = p0 + (pts[i] as Vector3)
		var b: Vector3 = p0 + (pts[(i + 1) % 5] as Vector3)
		var c: Vector3 = p1 + (pts[(i + 1) % 5] as Vector3)
		var d: Vector3 = p1 + (pts[i] as Vector3)
		var mid: Vector3 = (a + b + c + d) * 0.25
		var hint: Vector3 = mid - pos - Vector3(0, 0, 0.045)
		MeshKit.quad(st, a, b, c, d, Vector3(hint.x, hint.y, -hint.z * 0.6))
	# 바깥(뒤) 캡
	for i in 5:
		var a2: Vector3 = p1 + (pts[i] as Vector3)
		var b2: Vector3 = p1 + (pts[(i + 1) % 5] as Vector3)
		MeshKit.tri(st, p1 + Vector3(0, 0, 0.012), a2, b2, Vector3(0, 0, 1))


static func _shark_fin(st: SurfaceTool, pos: Vector3) -> void:
	# 샤크핀: 앞으로 비스듬히 솟은 삼각 날개 (양면)
	var a := pos + Vector3(0, 0, 0.22)
	var b := pos + Vector3(0, 0, -0.16)
	var c := pos + Vector3(0, 0.085, 0.12)
	var w := 0.022
	for side in [1.0, -1.0]:
		var o := Vector3(w * side, 0, 0)
		MeshKit.tri(st, a + o, b + o, c + o, Vector3(side, 0.2, 0), C_PAINT)
	MeshKit.quad(st, a + Vector3(w, 0, 0), a + Vector3(-w, 0, 0), c + Vector3(-w, 0, 0), c + Vector3(w, 0, 0), Vector3(0, 0, -1), C_PAINT)


static func _build_sides(st_paint: SurfaceTool, st_chrome: SurfaceTool, st_dark: SurfaceTool, st_detail: SurfaceTool) -> void:
	for side in [1.0, -1.0]:
		# 도어 하단 블랙 클래딩 (로커)
		_surface_patch(st_dark, -2.18, 2.38,
			func(_f: float) -> float: return 0.0,
			func(_f: float) -> float: return 0.80, side, 0.008, C_DARK, false, 16, 3)
		# 도어 이음선 (얇은 어두운 홈)
		for zz in [-1.04, 0.385, 1.265, 1.99]:
			_surface_patch(st_dark, zz - 0.012, zz + 0.012,
				func(_f: float) -> float: return 0.02,
				func(_f: float) -> float: return 1.32, side, 0.009, C_DARK, true, 1, 4)
		# 휠 아치: 검은 라이너 디스크 + 바디 컬러 립 (앞/뒤)
		for az in [AXLE_F, AXLE_R]:
			var cx: float = side * 1.001
			var c := Vector3(cx, WHEEL_Y, az)
			# 라이너 (부채꼴: 위쪽 반원만)
			MeshKit.disc(st_dark, c, Vector3(side, 0, 0), 0.465, 24, C_DARK, 0.0, Basis.IDENTITY)
			# 아치 립 링 (0.45..0.505)
			var ring_pts := PackedVector3Array()
			for i in 17:
				var ang: float = PI * (-0.06 + 1.12 * float(i) / 16.0)
				ring_pts.append(Vector3(cx + side * 0.012, WHEEL_Y + sin(ang) * 0.487, az - cos(ang) * 0.487))
			MeshKit.tube(st_paint, ring_pts, 0.030, 8, C_PAINT)
		# 사이드 미러 (바디 컬러 캡 + 다크 암 + 미러 글라스)
		var mz: float = -0.80
		MeshKit.box(st_dark, Vector3(side * 1.015, 1.105, mz), Vector3(0.10, 0.045, 0.07), C_DARK)
		MeshKit.sphere(st_paint, Vector3(side * 1.095, 1.155, mz - 0.01), Vector3(0.085, 0.062, 0.105), 12, 8, C_PAINT)
		MeshKit.box(st_dark, Vector3(side * 1.085, 1.152, mz + 0.085), Vector3(0.12, 0.085, 0.02), Color(0.42, 0.52, 0.66))
		# 펜더 벤트 뒤쪽 앰버 마커
		MeshKit.box(st_detail, Vector3(side * 0.995, 0.875, -1.10), Vector3(0.015, 0.022, 0.07), Color(1.0, 0.55, 0.15))


static func _build_roof(st_paint: SurfaceTool, st_chrome: SurfaceTool, st_dark: SurfaceTool, st_detail: SurfaceTool) -> void:
	# 루프 스포일러 위 크롬 몰딩 (뒷유리 상단)
	_surface_patch(st_chrome, 2.095, 2.135,
		func(_f: float) -> float: return 0.02,
		func(_f: float) -> float: return 1.45, 1.0, 0.011, C_CHROME, true, 1, 4)
	_surface_patch(st_chrome, 2.095, 2.135,
		func(_f: float) -> float: return 0.02,
		func(_f: float) -> float: return 1.45, -1.0, 0.011, C_CHROME, true, 1, 4)


static func _build_interior(st_dark: SurfaceTool) -> void:
	# 유리 안쪽이 뚫려 보이지 않게 어두운 실내 바닥 패널 (유리와 차체 사이 틈 방지)
	MeshKit.box(st_dark, Vector3(0, 0.82, 0.62), Vector3(1.62, 0.03, 2.5), Color(0.04, 0.05, 0.08))


# ------------------------------------------------------------------ 휠

static func _build_wheel_mesh() -> ArrayMesh:
	var st_tire := MeshKit.begin()
	var st_rim := MeshKit.begin()
	var st_chrome := MeshKit.begin()
	var st_dark := MeshKit.begin()
	# 축을 X 로 보내는 회전 (로컬 Y → X)
	var bx := Basis(Vector3(0, 0, 1), -PI * 0.5)
	# 타이어 (둥근 사각 단면 회전체)
	var tire_profile := [
		Vector2(0.275, -0.155), Vector2(0.335, -0.162), Vector2(0.385, -0.135), Vector2(0.40, -0.070),
		Vector2(0.40, 0.070), Vector2(0.385, 0.135), Vector2(0.335, 0.162), Vector2(0.275, 0.155),
	]
	MeshKit.lathe(st_tire, tire_profile, 20, C_TIRE, Vector3.ZERO, bx)
	# 림 배럴 (안쪽 디시)
	MeshKit.cylinder(st_rim, Vector3(0.105, 0, 0), Vector3(0.150, 0, 0), 0.285, 0.285, 16, Color(0.17, 0.19, 0.25))
	# 브레이크 디스크
	MeshKit.disc(st_dark, Vector3(0.085, 0, 0), Vector3(1, 0, 0), 0.205, 20, Color(0.30, 0.32, 0.36))
	# 5스포크 건메탈 휠 + 크롬 액센트
	for k in 5:
		var ang: float = TAU * float(k) / 5.0
		var bspoke := Basis(Vector3(1, 0, 0), ang)
		MeshKit.box(st_rim, Vector3(0.160, 0.170, 0.0), Vector3(0.055, 0.225, 0.125), C_RIM, bspoke)
		MeshKit.box(st_chrome, Vector3(0.192, 0.258, 0.0), Vector3(0.014, 0.058, 0.075), C_CHROME, bspoke)
		MeshKit.box(st_rim, Vector3(0.190, 0.11, 0.0), Vector3(0.02, 0.075, 0.05), Color(0.24, 0.27, 0.34), bspoke)
	# 허브 캡
	MeshKit.cylinder(st_rim, Vector3(0.14, 0, 0), Vector3(0.196, 0, 0), 0.088, 0.070, 16, C_RIM)
	MeshKit.disc(st_chrome, Vector3(0.198, 0, 0), Vector3(1, 0, 0), 0.042, 12, C_CHROME)
	# 림 립 (크롬 링)
	MeshKit.disc(st_chrome, Vector3(0.160, 0, 0), Vector3(1, 0, 0), 0.288, 16, C_CHROME, 0.252)
	# 타이어 밑동 마감
	MeshKit.disc(st_tire, Vector3(-0.155, 0, 0), Vector3(-1, 0, 0), 0.275, 20, C_TIRE)

	var mesh := ArrayMesh.new()
	MeshKit.commit(st_tire, mesh, Mats.toon(C_TIRE, 0.006, 0.1, 20.0))
	MeshKit.commit(st_rim, mesh, Mats.toon(Color.WHITE, 0.0, 0.8, 40.0, 0.0, 0.0, true))
	mesh.surface_set_material(mesh.get_surface_count() - 1, Mats.toon(Color(0.62, 0.67, 0.78), 0.0, 0.9, 40.0, 0.2, 0.0, true))
	MeshKit.commit(st_chrome, mesh, Mats.toon(C_CHROME, 0.0, 1.2, 60.0, 0.1))
	MeshKit.commit(st_dark, mesh, Mats.toon(Color(0.30, 0.32, 0.36), 0.0, 0.5, 30.0))
	return mesh


## 차체 메쉬에 그릴 별도 패널을 붙인 완성 노드 (Gv80Builder.build 대체 진입점)
static func build_full() -> Node3D:
	var root := build()
	# 그릴 패널 (전용 셰이더 머티리얼)
	var grille := MeshInstance3D.new()
	grille.name = "Grille"
	grille.mesh = _panel_surface(0.49, 1.02, 0.55, 0.60, -2.472 - 0.020, 0.035)
	grille.material_override = Mats.grille()
	grille.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(grille)
	# GENESIS 레터링 (테일게이트) + GV80 배지 + 후면 번호판 글자
	var font: Font = load("res://assets/fonts/NanumGothic-Bold.ttf")
	if font != null:
		var tm := TextMesh.new()
		tm.text = "GENESIS"
		tm.font = font
		tm.font_size = 48
		tm.pixel_size = 0.0033
		tm.depth = 0.02
		tm.curve_step = 5.0
		var lbl := MeshInstance3D.new()
		lbl.name = "GenesisLettering"
		lbl.mesh = tm
		lbl.material_override = Mats.toon(Color(0.23, 0.27, 0.36), 0.0, 1.0, 50.0)
		lbl.position = Vector3(0, 0.845, 2.492)
		lbl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(lbl)

		var tm2 := TextMesh.new()
		tm2.text = "GV80"
		tm2.font = font
		tm2.font_size = 40
		tm2.pixel_size = 0.0027
		tm2.depth = 0.018
		tm2.curve_step = 5.0
		var lbl2 := MeshInstance3D.new()
		lbl2.name = "Gv80Badge"
		lbl2.mesh = tm2
		lbl2.material_override = Mats.toon(Color(0.55, 0.60, 0.70), 0.0, 1.0, 50.0)
		lbl2.position = Vector3(0.62, 0.83, 2.492)
		lbl2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(lbl2)

		var tm3 := TextMesh.new()
		tm3.text = "GV80"
		tm3.font = font
		tm3.font_size = 44
		tm3.pixel_size = 0.0019
		tm3.depth = 0.01
		tm3.curve_step = 5.0
		var lbl3 := MeshInstance3D.new()
		lbl3.name = "PlateTextRear"
		lbl3.mesh = tm3
		lbl3.material_override = Mats.toon(Color(0.12, 0.14, 0.2))
		lbl3.position = Vector3(0, 0.705, 2.492)
		lbl3.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(lbl3)
		var lbl4 := MeshInstance3D.new()
		lbl4.name = "PlateTextFront"
		lbl4.mesh = tm3
		lbl4.material_override = Mats.toon(Color(0.12, 0.14, 0.2))
		lbl4.position = Vector3(0, 0.705, -2.505)
		lbl4.rotation.y = PI
		lbl4.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(lbl4)
	return root
