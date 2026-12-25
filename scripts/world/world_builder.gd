class_name WorldBuilder
extends Node3D
## 밝고 쨍한 카툰 해안도로 월드 — 하늘·바다·모래·도로 타일·가드레일·건물·야자수·구름·산.
## 도로 타일 12개(30m)와 소품 풀(MultiMesh)을 전진 거리 s 에 맞춰 재활용한다.
## 조명: DirectionalLight 1개(그림자) + 하늘/앰비언트뿐 (OmniLight 0개).

const TILE_LEN := Road.TILE_LEN
const TILE_COUNT := Road.TILE_COUNT
const SEG := 2.5

const C_SAND_A := Color(1.0, 0.89, 0.67)
const C_SAND_B := Color(0.97, 0.82, 0.56)
const C_SAND_C := Color(0.88, 0.73, 0.48)
const C_GRASS_A := Color(0.48, 0.85, 0.36)
const C_GRASS_B := Color(0.41, 0.80, 0.31)
const C_GRASS_C := Color(0.36, 0.74, 0.28)

const BUILDING_COLORS := [
	Color(1.0, 0.56, 0.47), Color(0.32, 0.83, 0.80), Color(1.0, 0.84, 0.36), Color(0.97, 0.96, 0.92),
	Color(0.50, 0.78, 1.0), Color(0.72, 0.65, 1.0), Color(0.56, 0.90, 0.70), Color(1.0, 0.70, 0.48),
]

var env: Environment
var sky_mat: ShaderMaterial
var sun: DirectionalLight3D
var road_mat: ShaderMaterial
var ocean_mat: ShaderMaterial
var neon_mat: ShaderMaterial
var ramp_mat: ShaderMaterial
var building_mat: ShaderMaterial
var neon_mat2: ShaderMaterial

var _tiles: Array[MeshInstance3D] = []
var _tile_s: Array[float] = []
var _pools: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()
var _mats: Dictionary = {}
var _meshes: Dictionary = {}
var _combo_time: float = 0.0

const DAY_SKY_TOP := Color(0.10, 0.45, 0.95)
const DAY_SKY_MID := Color(0.27, 0.68, 1.0)
const DAY_SKY_HORIZON := Color(0.80, 0.94, 1.0)
const DAY_FOG := Color(0.74, 0.90, 1.0)
const DAY_AMBIENT := Color(0.74, 0.86, 1.0)
const DAY_SUN := Color(1.0, 0.97, 0.90)


func _ready() -> void:
	build()


func build() -> void:
	_rng.seed = 20261225
	_ensure_materials()
	_build_env()
	_build_tiles()
	_build_pools()


func _ensure_materials() -> void:
	road_mat = Mats.road()
	ocean_mat = Mats.ocean()
	ramp_mat = Mats.ramp()
	building_mat = Mats.building(0.05)
	neon_mat = Mats.neon(Color(0.15, 0.95, 1.0), 0.0)
	neon_mat2 = Mats.neon(Color(1.0, 0.25, 0.85), 0.0)
	_mats = {
		"road": road_mat,
		"line_white": Mats.toon(Color(0.98, 0.98, 0.95), 0.0, 0.0, 30.0, 0.0, 0.35),
		"line_yellow": Mats.toon(Color(1.0, 0.80, 0.12), 0.0, 0.0, 30.0, 0.0, 0.35),
		"curb_red": Mats.toon(Color(0.93, 0.24, 0.22), 0.0, 0.0, 30.0, 0.0, 0.14),
		"curb_white": Mats.toon(Color(0.97, 0.97, 0.95), 0.0, 0.0, 30.0, 0.0, 0.16),
		"rail": Mats.toon(Color(0.93, 0.95, 0.99), 0.03, 0.5, 32.0, 0.2),
		"terrain": Mats.toon(Color.WHITE, 0.0, 0.0, 30.0, 0.0, 0.0, true),
		"sea": ocean_mat,
		"neon": neon_mat,
		"neon2": neon_mat2,
	}


# ------------------------------------------------------------------ 환경

func _build_env() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = preload("res://shaders/sky.gdshader")
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = DAY_AMBIENT
	env.ambient_light_energy = 0.38
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.tonemap_exposure = 1.0
	env.fog_enabled = true
	env.fog_light_color = DAY_FOG
	env.fog_light_energy = 1.0
	env.fog_density = 0.0016
	env.fog_sky_affect = 0.0
	env.fog_aerial_perspective = 0.0
	env.glow_enabled = false
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, -32.0, 0.0)
	sun.light_color = DAY_SUN
	sun.light_energy = 0.96
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 52.0
	sun.shadow_bias = 0.08
	sun.shadow_normal_bias = 1.6
	sun.directional_shadow_fade_start = 0.85
	add_child(sun)


# ------------------------------------------------------------------ 도로 타일

func _build_tiles() -> void:
	for i in TILE_COUNT:
		var mi := MeshInstance3D.new()
		mi.name = "RoadTile%d" % i
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_tiles.append(mi)
		_tile_s.append(-9999.0)
	for i in TILE_COUNT:
		_rebuild_tile(i, float(i) * TILE_LEN - TILE_LEN)


func _rebuild_tile(idx: int, s0: float) -> void:
	_tile_s[idx] = s0
	_tiles[idx].mesh = _build_tile_mesh(s0)


func _build_tile_mesh(s0: float) -> ArrayMesh:
	var st_road := SurfaceTool.new()
	st_road.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_w := SurfaceTool.new()
	st_w.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_y := SurfaceTool.new()
	st_y.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_cr := SurfaceTool.new()
	st_cr.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_cw := SurfaceTool.new()
	st_cw.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_rail := SurfaceTool.new()
	st_rail.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_terr := SurfaceTool.new()
	st_terr.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_sea := SurfaceTool.new()
	st_sea.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_neon := SurfaceTool.new()
	st_neon.begin(Mesh.PRIMITIVE_TRIANGLES)

	var nseg: int = int(round(TILE_LEN / SEG))
	var half: float = 7.6

	# --- 도로면
	for i in nseg:
		var sa: float = s0 + float(i) * SEG
		var sb: float = sa + SEG
		var a := Road.point(sa, -half)
		var b := Road.point(sa, half)
		var c := Road.point(sb, half)
		var d := Road.point(sb, -half)
		_quad_uv(st_road, a, b, c, d, Vector2(0, sa), Vector2(1, sa), Vector2(1, sb), Vector2(0, sb), Vector3.UP)

	# --- 흰 차선 (점선 4줄 + 가장자리 실선 2줄)
	var dividers: Array[float] = [-3.675, -1.225, 1.225, 3.675]
	var dash_off: float = fposmod(-s0, 8.0)
	for x in dividers:
		var sd: float = s0 + dash_off - 8.0 + 8.0
		while sd < s0 + TILE_LEN:
			_line_quad(st_w, maxf(sd, s0), minf(sd + 3.2, s0 + TILE_LEN), x, 0.17, 0.022)
			sd += 8.0
	for sx in [-6.45, 6.45]:
		_solid_line(st_w, s0, TILE_LEN, sx, 0.15, 0.022)
	# --- 노란 가장자리선
	for sx2 in [-7.05, 7.05]:
		_solid_line(st_y, s0, TILE_LEN, sx2, 0.13, 0.022)

	# --- 빨강/흰 연석 (1.5m 교대)
	var block_idx: int = int(floor(s0 / 2.0))
	var sbk: float = float(block_idx) * 2.0
	while sbk < s0 + TILE_LEN:
		var e0: float = maxf(sbk, s0)
		var e1: float = minf(sbk + 2.0, s0 + TILE_LEN)
		var is_red: bool = (block_idx % 2) == 0
		for side in [-1.0, 1.0]:
			_curb_block(st_cr if is_red else st_cw, e0, e1, side)
		sbk += 2.0
		block_idx += 1

	# --- 가드레일 (양쪽: 흰 W빔)
	for side2 in [-1.0, 1.0]:
		var rail_step: float = 5.0
		var rn: int = int(round(TILE_LEN / rail_step))
		for i in rn:
			var ra: float = s0 + float(i) * rail_step
			_rail_segment(st_rail, ra, ra + rail_step, side2)
		var post_s: float = ceilf(s0 / 5.0) * 5.0
		while post_s < s0 + TILE_LEN:
			if post_s >= s0:
				_rail_post(st_rail, post_s, side2)
			post_s += 5.0

	# --- 지형: 왼쪽 모래사장 / 오른쪽 잔디
	var sand_cols: Array = [[-8.3, -0.12, C_SAND_A], [-17.0, -0.42, C_SAND_A], [-30.0, -0.95, C_SAND_B], [-44.0, -1.68, C_SAND_C]]
	var grass_cols: Array = [[8.3, 0.02, C_GRASS_A], [18.0, 0.14, C_GRASS_B], [60.0, 0.35, C_GRASS_C]]
	for i in nseg:
		var sa2: float = s0 + float(i) * SEG
		var sb2: float = sa2 + SEG
		for k in sand_cols.size() - 1:
			var c0: Array = sand_cols[k]
			var c1: Array = sand_cols[k + 1]
			_terrain_quad(st_terr, sa2, sb2, float(c0[0]), float(c0[1]), float(c1[0]), float(c1[1]), c0[2], c1[2])
		for k in grass_cols.size() - 1:
			var g0: Array = grass_cols[k]
			var g1: Array = grass_cols[k + 1]
			_terrain_quad(st_terr, sa2, sb2, float(g0[0]), float(g0[1]), float(g1[0]), float(g1[1]), g0[2], g1[2])

	# --- 바다 (해안선 ~ 먼 바다)
	var sea_cols: Array = [[-44.0, -1.70, 0.0], [-62.0, -1.72, 0.08], [-130.0, -1.74, 0.45], [-300.0, -1.75, 1.0]]
	for i in nseg:
		var sa3: float = s0 + float(i) * SEG
		var sb3: float = sa3 + SEG
		for k in sea_cols.size() - 1:
			var q0: Array = sea_cols[k]
			var q1: Array = sea_cols[k + 1]
			var a2 := Road.point(sa3, float(q0[0]), float(q0[1]))
			var b2 := Road.point(sa3, float(q1[0]), float(q1[1]))
			var c2 := Road.point(sb3, float(q1[0]), float(q1[1]))
			var d2 := Road.point(sb3, float(q0[0]), float(q0[1]))
			_quad_uv(st_sea, a2, b2, c2, d2, Vector2(float(q0[2]), sa3), Vector2(float(q1[2]), sa3), Vector2(float(q1[2]), sb3), Vector2(float(q0[2]), sb3), Vector3.UP)

	# --- 네온 피버 레일 (양쪽, 가산 합성 — 평소엔 energy 0)
	for side3 in [-1.0, 1.0]:
		for i in nseg:
			var na: float = s0 + float(i) * SEG
			var nb: float = na + SEG
			var xn: float = 8.05 * side3
			var y0 := 0.50
			var y1 := 2.05
			var p0 := Road.point(na, xn, y0)
			var p1 := Road.point(na, xn, y1)
			var p2 := Road.point(nb, xn, y1)
			var p3 := Road.point(nb, xn, y0)
			_neon_quad(st_neon, p0, p1, p2, p3, na, nb)

	var mesh := ArrayMesh.new()
	MeshKit.commit(st_road, mesh, _mats["road"])
	MeshKit.commit(st_w, mesh, _mats["line_white"])
	MeshKit.commit(st_y, mesh, _mats["line_yellow"])
	MeshKit.commit(st_cr, mesh, _mats["curb_red"])
	MeshKit.commit(st_cw, mesh, _mats["curb_white"])
	MeshKit.commit(st_rail, mesh, _mats["rail"])
	MeshKit.commit(st_terr, mesh, _mats["terrain"])
	MeshKit.commit(st_sea, mesh, _mats["sea"])
	MeshKit.commit(st_neon, mesh, _mats["neon"])
	return mesh


func _quad_uv(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, ua: Vector2, ub: Vector2, uc: Vector2, ud: Vector2, hint: Vector3) -> void:
	# a-b-c-d 둘레, 힌트 반대 방향으로 와인딩 보정 + UV
	var cr: Vector3 = (b - a).cross(c - a)
	var flip: bool = cr.dot(hint) > 0.0
	var pts: Array = [[a, ua], [b, ub], [c, uc], [d, ud]]
	if flip:
		pts = [[a, ua], [d, ud], [c, uc], [b, ub]]
	var n: Vector3 = hint.normalized()
	for idx in [0, 1, 2, 0, 2, 3]:
		var p: Array = pts[idx]
		st.set_normal(n)
		st.set_uv(p[1])
		st.add_vertex(p[0])


func _line_quad(st: SurfaceTool, s0: float, s1: float, x: float, w: float, lift_y: float) -> void:
	if s1 - s0 < 0.1:
		return
	var mid: float = (s0 + s1) * 0.5
	_line_seg(st, s0, mid, x, w, lift_y)
	_line_seg(st, mid, s1, x, w, lift_y)


func _line_seg(st: SurfaceTool, sa: float, sb: float, x: float, w: float, lift_y: float) -> void:
	var a := Road.point(sa, x - w * 0.5, lift_y)
	var b := Road.point(sa, x + w * 0.5, lift_y)
	var c := Road.point(sb, x + w * 0.5, lift_y)
	var d := Road.point(sb, x - w * 0.5, lift_y)
	MeshKit.quad(st, a, b, c, d, Vector3.UP, Color.WHITE)


func _solid_line(st: SurfaceTool, s0: float, length: float, x: float, w: float, lift_y: float) -> void:
	var n: int = int(round(length / SEG))
	for i in n:
		_line_seg(st, s0 + float(i) * SEG, s0 + float(i + 1) * SEG, x, w, lift_y)


func _curb_block(st: SurfaceTool, s0: float, s1: float, side: float) -> void:
	var x_in: float = 7.45
	var x_out: float = 8.20
	var h: float = 0.17
	var sxs: Array = [x_in * side, x_out * side]
	var xs: Array = [sxs[0], sxs[1]]
	if side > 0.0:
		xs = [sxs[0], sxs[1]]
	else:
		xs = [sxs[1], sxs[0]]
	var x0: float = minf(x_in * side, x_out * side)
	var x1: float = maxf(x_in * side, x_out * side)
	# 윗면
	var a := Road.point(s0, x0, h)
	var b := Road.point(s0, x1, h)
	var c := Road.point(s1, x1, h)
	var d := Road.point(s1, x0, h)
	MeshKit.quad(st, a, b, c, d, Vector3.UP, Color.WHITE)
	# 도로 쪽 안쪽 면
	var xr: float = x_in * side
	var p0 := Road.point(s0, xr, 0.0)
	var p1 := Road.point(s0, xr, h)
	var p2 := Road.point(s1, xr, h)
	var p3 := Road.point(s1, xr, 0.0)
	MeshKit.quad(st, p0, p1, p2, p3, Vector3(-side, 0, 0), Color.WHITE)
	# 바깥쪽 면
	var xo: float = x_out * side
	var q0 := Road.point(s0, xo, 0.0)
	var q1 := Road.point(s0, xo, h)
	var q2 := Road.point(s1, xo, h)
	var q3 := Road.point(s1, xo, 0.0)
	MeshKit.quad(st, q0, q1, q2, q3, Vector3(side, 0, 0), Color.WHITE)


func _rail_segment(st: SurfaceTool, sa: float, sb: float, side: float) -> void:
	var x: float = 8.28 * side
	var y_lo: float = 0.58
	var y_hi: float = 0.86
	var th: float = 0.07
	var xa: float = x
	var xb: float = x + 0.07 * side
	# 안쪽 면(도로 쪽)
	var a := Road.point(sa, xa, y_lo)
	var b := Road.point(sa, xa, y_hi)
	var c := Road.point(sb, xa, y_hi)
	var d := Road.point(sb, xa, y_lo)
	MeshKit.quad(st, a, b, c, d, Vector3(-side, 0, 0), Color.WHITE)
	# 윗면
	var e := Road.point(sa, xa, y_hi)
	var f := Road.point(sa, xb, y_hi)
	var g := Road.point(sb, xb, y_hi)
	var h := Road.point(sb, xa, y_hi)
	MeshKit.quad(st, e, f, g, h, Vector3.UP, Color.WHITE)


func _rail_post(st: SurfaceTool, s: float, side: float) -> void:
	var x: float = 8.30 * side
	var p := Road.point(s, x, 0.0)
	MeshKit.box(st, p + Vector3(0, 0.46, 0), Vector3(0.13, 0.92, 0.13), Color.WHITE)


func _terrain_quad(st: SurfaceTool, sa: float, sb: float, x0: float, y0: float, x1: float, y1: float, c0: Color, c1: Color) -> void:
	var a := Road.point(sa, x0, y0)
	var b := Road.point(sa, x1, y1)
	var c := Road.point(sb, x1, y1)
	var d := Road.point(sb, x0, y0)
	# 높낮이에 따른 대략 노멀
	var hx: float = (y1 - y0) / maxf(0.001, x1 - x0)
	var n: Vector3 = Vector3(-hx, 1.0, 0.0).normalized()
	if x1 < x0:
		n = Vector3(hx, 1.0, 0.0).normalized()
	MeshKit.tri(st, a, b, c, n, c0)
	MeshKit.tri(st, a, c, d, n, c0)
	# 안쪽 줄에 c1 색을 섞기 위해 두 번째 삼각형을 c1 로
	MeshKit.tri(st, a, c, d, n, c1)


func _neon_quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, sa: float, sb: float) -> void:
	# UV.x: 0(아래)~1(위) 가로, UV.y: s
	var cr: Vector3 = (b - a).cross(c - a)
	var pts: Array = [[a, Vector2(0, sa)], [b, Vector2(1, sa)], [c, Vector2(1, sb)], [d, Vector2(0, sb)]]
	if cr.length_squared() > 1e-12:
		var hint: Vector3 = (a + b + c + d) * 0.25
		hint = Vector3(-hint.x, 0.0, 0.0)
		if cr.dot(hint) > 0.0:
			pts = [[a, Vector2(0, sa)], [d, Vector2(0, sb)], [c, Vector2(1, sb)], [b, Vector2(1, sa)]]
	for idx in [0, 1, 2, 0, 2, 3]:
		var p: Array = pts[idx]
		st.set_normal(Vector3.UP)
		st.set_uv(p[1])
		st.add_vertex(p[0])


# ------------------------------------------------------------------ 소품 풀

func _build_pools() -> void:
	var cloud_mesh := _mesh_cloud()
	var palm_mesh := _mesh_palm()
	var tree_mesh := _mesh_tree()
	var umb_mesh := _mesh_umbrella()
	var rock_mesh := _mesh_rock()
	var guard_mesh := _mesh_lifeguard()
	var mountain_mesh := _mesh_mountain()
	var boat_mesh := _mesh_boat()
	var lamp_mesh := _mesh_lamp()
	var bld_mesh := _mesh_building()

	_add_pool(cloud_mesh, "prop", 9, 66.0, 80.0, Callable(self, "_spawn_cloud"), false, false, 0.05)
	_add_pool(bld_mesh, "building", 30, 13.0, 10.0, Callable(self, "_spawn_building"), false, true, 0.0)
	_add_pool(bld_mesh, "building", 9, 52.0, 34.0, Callable(self, "_spawn_tower"), false, true, 0.0)
	_add_pool(tree_mesh, "prop", 14, 19.0, 6.0, Callable(self, "_spawn_tree"), false, false, 0.06)
	_add_pool(palm_mesh, "prop", 13, 20.0, 3.0, Callable(self, "_spawn_palm"), false, false, 0.05)
	_add_pool(umb_mesh, "prop", 10, 28.0, 9.0, Callable(self, "_spawn_umbrella"), false, false, 0.05)
	_add_pool(rock_mesh, "prop", 5, 52.0, 14.0, Callable(self, "_spawn_rock"), false, false, 0.06)
	_add_pool(guard_mesh, "prop", 3, 140.0, 60.0, Callable(self, "_spawn_lifeguard"), false, false, 0.06)
	_add_pool(mountain_mesh, "prop", 4, 240.0, 100.0, Callable(self, "_spawn_mountain"), false, false, 0.0)
	_add_pool(boat_mesh, "prop", 6, 80.0, 50.0, Callable(self, "_spawn_boat"), false, false, 0.05)
	_add_pool(lamp_mesh, "prop", 12, 31.0, 12.0, Callable(self, "_spawn_lamp"), false, false, 0.05)


func _add_pool(mesh: Mesh, mat_key: String, count: int, gap: float, offset: float, spawner: Callable, cast_shadow: bool, custom_data: bool, outline: float) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = custom_data
	mm.mesh = mesh
	mm.instance_count = count
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	if mat_key == "building":
		mmi.material_override = building_mat
	else:
		mmi.material_override = Mats.toon(Color.WHITE, outline, 0.0, 30.0, 0.15, 0.0, true)
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	var ss: Array[float] = []
	for i in count:
		ss.append(offset + float(i) * gap + _rng.randf_range(-gap * 0.22, gap * 0.22))
	var pool := {"mm": mm, "count": count, "gap": gap, "s": ss, "spawner": spawner, "custom": custom_data}
	_pools.append(pool)
	for i in count:
		_place_pool_instance(pool, i, ss[i])


func _place_pool_instance(pool: Dictionary, i: int, s: float) -> void:
	var spawner: Callable = pool["spawner"]
	var info: Dictionary = spawner.call(s)
	var x: float = float(info.get("x", 0.0))
	var y: float = float(info.get("y", 0.0))
	var sc: Vector3 = info.get("scale", Vector3.ONE)
	var rot: float = float(info.get("rot", 0.0))
	var basis := Basis(Vector3.UP, rot).scaled(sc)
	var tr := Transform3D(basis, Road.point(s, x, y))
	var mm: MultiMesh = pool["mm"]
	mm.set_instance_transform(i, tr)
	if bool(pool["custom"]):
		var c: Color = info.get("color", Color.WHITE)
		mm.set_instance_custom_data(i, c)


func _spawn_cloud(s: float) -> Dictionary:
	var x: float = _rng.randf_range(-230.0, 230.0)
	var y: float = _rng.randf_range(38.0, 82.0)
	var sc_v: float = _rng.randf_range(1.6, 3.4)
	return {"x": x, "y": y, "scale": Vector3(sc_v, sc_v * 0.9, sc_v), "rot": _rng.randf_range(0.0, TAU)}


func _spawn_building(s: float) -> Dictionary:
	var x: float = _rng.randf_range(18.0, 32.0)
	var w: float = _rng.randf_range(8.0, 13.0)
	var d: float = _rng.randf_range(8.0, 12.0)
	var h: float = _rng.randf_range(9.0, 22.0)
	var col: Color = BUILDING_COLORS[_rng.randi_range(0, BUILDING_COLORS.size() - 1)]
	var seed_c: float = _rng.randf()
	return {"x": x + w * 0.5, "y": h * 0.5, "scale": Vector3(w, h, d), "rot": 0.0, "color": Color(col.r, col.g, col.b, seed_c)}


func _spawn_tower(s: float) -> Dictionary:
	var x: float = _rng.randf_range(28.0, 42.0)
	var w: float = _rng.randf_range(12.0, 17.0)
	var d: float = _rng.randf_range(11.0, 16.0)
	var h: float = _rng.randf_range(26.0, 44.0)
	var col: Color = BUILDING_COLORS[_rng.randi_range(0, BUILDING_COLORS.size() - 1)]
	col = col.lerp(Color(0.95, 0.96, 1.0), 0.35)
	var seed_c: float = _rng.randf()
	return {"x": x + w * 0.5, "y": h * 0.5, "scale": Vector3(w, h, d), "rot": 0.0, "color": Color(col.r, col.g, col.b, seed_c)}


func _spawn_tree(s: float) -> Dictionary:
	var x: float = _rng.randf_range(10.5, 15.5)
	var sc_v: float = _rng.randf_range(0.85, 1.45)
	return {"x": x, "y": 0.05, "scale": Vector3(sc_v, sc_v, sc_v), "rot": _rng.randf_range(0.0, TAU)}


func _spawn_palm(s: float) -> Dictionary:
	var x: float = _rng.randf_range(-30.0, -11.5)
	var sc_v: float = _rng.randf_range(0.8, 1.3)
	var y: float = -0.25 if x > -20.0 else -0.6
	return {"x": x, "y": y, "scale": Vector3(sc_v, sc_v, sc_v), "rot": _rng.randf_range(0.0, TAU)}


func _spawn_umbrella(s: float) -> Dictionary:
	var x: float = _rng.randf_range(-24.0, -12.5)
	var sc_v: float = _rng.randf_range(0.85, 1.15)
	return {"x": x, "y": -0.35, "scale": Vector3(sc_v, sc_v, sc_v), "rot": _rng.randf_range(-0.4, 0.4)}


func _spawn_rock(s: float) -> Dictionary:
	var x: float = _rng.randf_range(-42.0, -30.0)
	var sc_v: float = _rng.randf_range(0.7, 1.6)
	return {"x": x, "y": -1.25, "scale": Vector3(sc_v * 1.3, sc_v * 0.8, sc_v), "rot": _rng.randf_range(0.0, TAU)}


func _spawn_lifeguard(s: float) -> Dictionary:
	return {"x": -21.0, "y": -0.55, "scale": Vector3(1.0, 1.0, 1.0), "rot": 0.0}


func _spawn_mountain(s: float) -> Dictionary:
	var x: float = _rng.randf_range(120.0, 300.0)
	var sc_v: float = _rng.randf_range(0.8, 1.7)
	return {"x": x, "y": -2.0, "scale": Vector3(sc_v, sc_v, sc_v), "rot": _rng.randf_range(-0.4, 0.4)}


func _spawn_boat(s: float) -> Dictionary:
	var x: float = _rng.randf_range(-150.0, -62.0)
	var sc_v: float = _rng.randf_range(0.8, 1.5)
	return {"x": x, "y": -1.6, "scale": Vector3(sc_v, sc_v, sc_v), "rot": _rng.randf_range(-0.5, 0.5) + PI * 0.5}


func _spawn_lamp(s: float) -> Dictionary:
	var side: float = -1.0 if _rng.randf() < 0.5 else 1.0
	return {"x": 9.1 * side, "y": 0.0, "scale": Vector3(1.0, 1.0, 1.0), "rot": 0.0 if side > 0.0 else PI}


# ------------------------------------------------------------------ 소품 메쉬

func _mesh_cloud() -> ArrayMesh:
	if _meshes.has("cloud"):
		return _meshes["cloud"]
	var st := MeshKit.begin()
	# 구름 덩어리 — 5개 puff, 단층 (트라이 절약: ~540 tris)
	var puffs: Array = [[0.0, 0.2, 0.0, 5.6], [-4.8, -0.6, 0.5, 3.8], [4.6, -0.5, -0.3, 4.1], [1.6, 1.8, 0.3, 3.2]]
	for pf in puffs:
		var c := Vector3(float(pf[0]), float(pf[1]), float(pf[2]))
		var r: float = float(pf[3])
		MeshKit.sphere(st, c, Vector3(r, r * 0.68, r * 0.85), 8, 5, Color(1.0, 1.0, 1.0))
	var m: ArrayMesh = st.commit()
	_meshes["cloud"] = m
	return m


func _mesh_palm() -> ArrayMesh:
	if _meshes.has("palm"):
		return _meshes["palm"]
	var st := MeshKit.begin()
	var trunk_col := Color(0.72, 0.50, 0.28)
	var trunk_col2 := Color(0.62, 0.42, 0.22)
	var h: float = 6.2
	var segs: int = 5
	var prev := Vector3.ZERO
	for i in segs:
		var f0: float = float(i) / float(segs)
		var f1: float = float(i + 1) / float(segs)
		var p1 := Vector3(sin(f1 * 1.5) * 0.9, f1 * h, sin(f1 * 1.5) * 0.25)
		MeshKit.cylinder(st, prev, p1, 0.34 - 0.16 * f0, 0.34 - 0.16 * f1, 6, trunk_col if i % 2 == 0 else trunk_col2, false)
		prev = p1
	var top := prev
	var leaf_a := Color(0.30, 0.84, 0.36)
	var leaf_b := Color(0.42, 0.92, 0.44)
	for k in 7:
		var ang: float = TAU * float(k) / 7.0 + 0.2
		var dir := Vector3(cos(ang), 0.0, sin(ang))
		var side := Vector3(-sin(ang), 0.0, cos(ang))
		var len_v: float = 3.6
		var tip := top + dir * len_v + Vector3(0, -1.5, 0)
		var mid := top + dir * (len_v * 0.52) + Vector3(0, 0.55, 0)
		var w0: float = 0.14
		var w1: float = 0.78
		var w2: float = 0.10
		var col: Color = leaf_a if k % 2 == 0 else leaf_b
		# 위로 휘는 잎: 3단 쿼드
		var a0 := top - side * w0
		var a1 := top + side * w0
		var b0 := mid - side * w1
		var b1 := mid + side * w1
		var c0 := tip - side * w2
		var c1 := tip + side * w2
		MeshKit.quad(st, a0, a1, b1, b0, Vector3.UP, col)
		MeshKit.quad(st, b0, b1, c1, c0, Vector3.UP, col.darkened(0.08))
		# 잎 밑면(뒤집힘)도 살짝
		MeshKit.quad(st, a0, b0, b1, a1, Vector3.DOWN, col.darkened(0.10))
	# 코코넛
	for k2 in 2:
		var a2: float = TAU * float(k2) / 2.0
		MeshKit.sphere(st, top + Vector3(cos(a2) * 0.38, -0.38, sin(a2) * 0.38), Vector3(0.26, 0.26, 0.26), 6, 4, Color(0.45, 0.30, 0.15))
	var m: ArrayMesh = st.commit()
	_meshes["palm"] = m
	return m


func _mesh_tree() -> ArrayMesh:
	if _meshes.has("tree"):
		return _meshes["tree"]
	var st := MeshKit.begin()
	MeshKit.cylinder(st, Vector3.ZERO, Vector3(0, 2.0, 0), 0.26, 0.2, 6, Color(0.62, 0.42, 0.24), false)
	MeshKit.sphere(st, Vector3(0, 3.2, 0), Vector3(1.75, 1.55, 1.75), 10, 6, Color(0.30, 0.78, 0.32))
	MeshKit.sphere(st, Vector3(1.05, 2.55, 0.35), Vector3(1.05, 0.9, 1.05), 7, 4, Color(0.38, 0.84, 0.36))
	var m: ArrayMesh = st.commit()
	_meshes["tree"] = m
	return m


func _mesh_umbrella() -> ArrayMesh:
	if _meshes.has("umbrella"):
		return _meshes["umbrella"]
	var st := MeshKit.begin()
	MeshKit.cylinder(st, Vector3.ZERO, Vector3(0, 2.3, 0), 0.06, 0.05, 6, Color(0.95, 0.95, 0.95), false)
	# 줄무늬 콘 (8조각, 빨강/흰)
	var segs: int = 8
	var top := Vector3(0, 2.85, 0)
	for j in segs:
		var a0: float = TAU * float(j) / float(segs)
		var a1: float = TAU * float(j + 1) / float(segs)
		var b0 := Vector3(cos(a0) * 1.75, 2.15, sin(a0) * 1.75)
		var b1 := Vector3(cos(a1) * 1.75, 2.15, sin(a1) * 1.75)
		var col := Color(0.95, 0.25, 0.25) if j % 2 == 0 else Color(0.98, 0.98, 0.96)
		MeshKit.tri(st, top, b0, b1, Vector3(0, 1, 0) * 1.0 + (b0 + b1) * 0.1, col)
		MeshKit.tri(st, top, b1, b0, Vector3(0, -1, 0), col.darkened(0.3))
	var m: ArrayMesh = st.commit()
	_meshes["umbrella"] = m
	return m


func _mesh_rock() -> ArrayMesh:
	if _meshes.has("rock"):
		return _meshes["rock"]
	var st := MeshKit.begin()
	MeshKit.sphere(st, Vector3(0, 0.5, 0), Vector3(1.3, 0.9, 1.0), 9, 6, Color(0.62, 0.65, 0.72))
	MeshKit.sphere(st, Vector3(0.9, 0.3, 0.3), Vector3(0.7, 0.5, 0.6), 8, 5, Color(0.56, 0.59, 0.66))
	var m: ArrayMesh = st.commit()
	_meshes["rock"] = m
	return m


func _mesh_lifeguard() -> ArrayMesh:
	if _meshes.has("lifeguard"):
		return _meshes["lifeguard"]
	var st := MeshKit.begin()
	# 4개 지지대 + 단상 + 오두막 + 지붕
	for sx in [-1.1, 1.1]:
		for sz in [-1.1, 1.1]:
			MeshKit.box(st, Vector3(sx, 1.0, sz), Vector3(0.18, 2.0, 0.18), Color(0.95, 0.95, 0.92))
	MeshKit.box(st, Vector3(0, 2.1, 0), Vector3(2.9, 0.25, 2.9), Color(0.95, 0.80, 0.45))
	MeshKit.box(st, Vector3(0, 2.95, 0), Vector3(2.1, 1.5, 2.1), Color(0.96, 0.96, 0.94))
	MeshKit.box(st, Vector3(0, 2.95, 1.06), Vector3(1.5, 0.7, 0.06), Color(0.16, 0.42, 0.70))
	MeshKit.box(st, Vector3(0, 2.95, -1.06), Vector3(1.5, 0.7, 0.06), Color(0.16, 0.42, 0.70))
	MeshKit.box(st, Vector3(1.06, 2.95, 0), Vector3(0.06, 0.7, 1.5), Color(0.16, 0.42, 0.70))
	# 지붕 (삼각 프리즘)
	for s2 in [-1.0, 1.0]:
		var a := Vector3(-1.5, 3.7, 1.4 * s2)
		var b := Vector3(1.5, 3.7, 1.4 * s2)
		var c := Vector3(0, 4.7, 0)
		MeshKit.tri(st, a, b, c, Vector3(0, 0.3, s2), Color(0.93, 0.28, 0.24))
	for s3 in [-1.0, 1.0]:
		MeshKit.quad(st, Vector3(1.5 * s3, 3.7, -1.4), Vector3(1.5 * s3, 3.7, 1.4), Vector3(0, 4.7, 1.4), Vector3(0, 4.7, -1.4), Vector3(s3, 0.5, 0), Color(0.93, 0.28, 0.24))
	# 깃발
	MeshKit.cylinder(st, Vector3(1.3, 3.7, 0.0), Vector3(1.3, 5.6, 0.0), 0.04, 0.03, 5, Color(0.95, 0.95, 0.95), false)
	MeshKit.quad(st, Vector3(1.3, 5.6, 0), Vector3(1.3, 5.15, 0), Vector3(2.4, 5.3, 0), Vector3(2.3, 5.55, 0), Vector3(0, 0, -1), Color(1.0, 0.30, 0.25))
	var m: ArrayMesh = st.commit()
	_meshes["lifeguard"] = m
	return m


func _mesh_mountain() -> ArrayMesh:
	if _meshes.has("mountain"):
		return _meshes["mountain"]
	var st := MeshKit.begin()
	# 큰 봉우리 2개 + 앞 봉우리 (부드러운 원뿔)
	_cone_hill(st, Vector3(0, 0, 0), 62.0, 52.0, Color(0.42, 0.62, 0.90))
	_cone_hill(st, Vector3(-40, 0, 18), 44.0, 36.0, Color(0.50, 0.70, 0.94))
	_cone_hill(st, Vector3(36, 0, -22), 38.0, 28.0, Color(0.55, 0.76, 0.93))
	var m: ArrayMesh = st.commit()
	_meshes["mountain"] = m
	return m


func _cone_hill(st: SurfaceTool, base: Vector3, radius: float, height: float, col: Color) -> void:
	var segs: int = 10
	var rings: int = 4
	for i in rings:
		for j in segs:
			var f0: float = float(i) / float(rings)
			var f1: float = float(i + 1) / float(rings)
			var r0: float = radius * (1.0 - f0)
			var r1: float = radius * (1.0 - f1)
			var a0: float = TAU * float(j) / float(segs)
			var a1: float = TAU * float(j + 1) / float(segs)
			var p0 := base + Vector3(cos(a0) * r0, height * f0, sin(a0) * r0)
			var p1 := base + Vector3(cos(a1) * r0, height * f0, sin(a1) * r0)
			var p2 := base + Vector3(cos(a1) * r1, height * f1, sin(a1) * r1)
			var p3 := base + Vector3(cos(a0) * r1, height * f1, sin(a0) * r1)
			var hint := Vector3(cos((a0 + a1) * 0.5), 0.5, sin((a0 + a1) * 0.5))
			MeshKit.quad(st, p0, p1, p2, p3, hint, col)


func _mesh_boat() -> ArrayMesh:
	if _meshes.has("boat"):
		return _meshes["boat"]
	var st := MeshKit.begin()
	# 선체 (앞뾰족)
	var hull_col := Color(0.96, 0.96, 0.95)
	var a := Vector3(-3.0, 0.2, -1.0)
	var b := Vector3(-3.0, 0.2, 1.0)
	var c := Vector3(3.4, 0.2, 0.0)
	var d := Vector3(-3.0, 1.1, -1.0)
	var e := Vector3(-3.0, 1.1, 1.0)
	MeshKit.tri(st, a, b, c, Vector3.UP, hull_col)
	MeshKit.quad(st, a, c, Vector3(3.4, 1.0, 0.0), d, Vector3(0, 0.3, -1), hull_col)
	MeshKit.quad(st, b, e, Vector3(3.4, 1.0, 0.0), c, Vector3(0, 0.3, 1), hull_col)
	MeshKit.quad(st, d, Vector3(3.4, 1.0, 0.0), e, Vector3(-3.0, 1.1, 1.0), Vector3.UP, Color(0.93, 0.36, 0.30))
	# 돛대 + 돛
	MeshKit.cylinder(st, Vector3(0, 1.0, 0), Vector3(0, 7.0, 0), 0.09, 0.06, 6, Color(0.85, 0.85, 0.88), false)
	MeshKit.tri(st, Vector3(0.1, 6.6, 0), Vector3(0.1, 1.8, 0), Vector3(2.8, 1.9, 0), Vector3(0, 0, -1), Color(1.0, 1.0, 0.97))
	MeshKit.tri(st, Vector3(-0.1, 6.2, 0), Vector3(-2.4, 2.0, 0), Vector3(-0.1, 2.0, 0), Vector3(0, 0, -1), Color(1.0, 0.62, 0.30))
	MeshKit.tri(st, Vector3(0.1, 6.6, 0), Vector3(2.8, 1.9, 0), Vector3(0.1, 1.8, 0), Vector3(0, 0, 1), Color(0.95, 0.95, 0.92))
	var m: ArrayMesh = st.commit()
	_meshes["boat"] = m
	return m


func _mesh_lamp() -> ArrayMesh:
	if _meshes.has("lamp"):
		return _meshes["lamp"]
	var st := MeshKit.begin()
	MeshKit.cylinder(st, Vector3.ZERO, Vector3(0, 7.2, 0), 0.13, 0.09, 6, Color(0.82, 0.86, 0.92), false)
	MeshKit.cylinder(st, Vector3(0, 7.2, 0), Vector3(1.8, 7.5, 0), 0.07, 0.06, 6, Color(0.82, 0.86, 0.92), false)
	MeshKit.box(st, Vector3(1.9, 7.45, 0), Vector3(0.75, 0.16, 0.32), Color(0.98, 0.90, 0.55))
	MeshKit.box(st, Vector3(1.9, 7.54, 0), Vector3(0.55, 0.05, 0.22), Color(1.0, 1.0, 0.9))
	var m: ArrayMesh = st.commit()
	_meshes["lamp"] = m
	return m


func _mesh_building() -> Mesh:
	if _meshes.has("building"):
		return _meshes["building"]
	var bm := BoxMesh.new()
	bm.size = Vector3(1, 1, 1)
	bm.subdivide_width = 0
	bm.subdivide_height = 0
	bm.subdivide_depth = 0
	_meshes["building"] = bm
	return bm


# ------------------------------------------------------------------ 매 프레임 업데이트

## 새 판 시작(월드 리셋): 타일·소품 풀을 player_s 기준으로 다시 깔아 준다.
func reset_world(player_s: float) -> void:
	_rng.seed = 20261225
	for i in TILE_COUNT:
		_rebuild_tile(i, player_s - TILE_LEN + float(i) * TILE_LEN)
	for pool in _pools:
		var ss: Array[float] = pool["s"]
		var count: int = int(pool["count"])
		var gap: float = float(pool["gap"])
		for i in count:
			ss[i] = player_s + float(i) * gap + _rng.randf_range(-gap * 0.2, gap * 0.2)
			_place_pool_instance(pool, i, ss[i])


func update_world(player_s: float, delta: float) -> void:
	_combo_time += delta
	# 타일 재활용
	for i in TILE_COUNT:
		if _tile_s[i] + TILE_LEN < player_s - TILE_LEN:
			_rebuild_tile(i, _tile_s[i] + float(TILE_COUNT) * TILE_LEN)
	# 소품 풀 재활용
	for pool in _pools:
		var ss: Array[float] = pool["s"]
		var count: int = int(pool["count"])
		var gap: float = float(pool["gap"])
		for i in count:
			if ss[i] < player_s - 40.0:
				ss[i] += gap * float(count)
				_place_pool_instance(pool, i, ss[i])


## 콤보 단계에 따른 분위기 전환 — 눈부시지 않고 선명한 제로의 영역 / 네온 피버.
## fever_mix: 0(밝은 낮) → 1(네온), stage_index: 5(제로),7(하이퍼),8(오메가),10(인피니티),15(갓차)
func apply_mood(fever_mix: float, stage_idx: int, time_s: float) -> void:
	var pal: Color = _mood_palette(stage_idx, time_s)
	var navy := Color(0.045, 0.035, 0.16)
	var night_zenith: Color = navy.lerp(pal.darkened(0.55), 0.25)
	var night_mid: Color = pal.darkened(0.62).lerp(navy, 0.30)
	var night_horizon: Color = pal.lightened(0.12).lerp(Color(1.0, 0.96, 1.0), 0.10)
	sky_mat.set_shader_parameter("zenith_fever", night_zenith)
	sky_mat.set_shader_parameter("mid_fever", night_mid)
	sky_mat.set_shader_parameter("horizon_fever", night_horizon)
	sky_mat.set_shader_parameter("sun_fever", pal.lightened(0.55))
	sky_mat.set_shader_parameter("fever_mix", fever_mix)
	var fog_col: Color = DAY_FOG.lerp(night_horizon.lerp(Color(0.5, 0.25, 0.75), 0.5), fever_mix * 0.85)
	env.fog_light_color = fog_col
	env.ambient_light_color = DAY_AMBIENT.lerp(Color(0.62, 0.52, 0.95), fever_mix)
	env.ambient_light_energy = lerpf(0.38, 0.40, fever_mix)
	sun.light_color = DAY_SUN.lerp(pal.lightened(0.55), fever_mix * 0.75)
	sun.light_energy = lerpf(0.96, 0.80, fever_mix)
	road_mat.set_shader_parameter("fever_mix", fever_mix)
	road_mat.set_shader_parameter("neon_color", pal)
	road_mat.set_shader_parameter("fog_color", fog_col)
	ocean_mat.set_shader_parameter("fever_mix", fever_mix)
	ocean_mat.set_shader_parameter("neon_tint", pal)
	ocean_mat.set_shader_parameter("fog_color", fog_col)
	building_mat.set_shader_parameter("night_mix", fever_mix)
	ramp_mat.set_shader_parameter("fever_mix", fever_mix * 0.9)
	neon_mat.set_shader_parameter("neon_color", pal)
	neon_mat.set_shader_parameter("energy", fever_mix * 2.4)
	# 네온 레일 두 번째 색 (보색)
	neon_mat2.set_shader_parameter("neon_color", pal.lerp(Color(1.0, 1.0, 1.0), 0.35))
	neon_mat2.set_shader_parameter("energy", fever_mix * 1.6)
	env.glow_enabled = false


func _mood_palette(stage_idx: int, time_s: float) -> Color:
	var s: int = Difficulty.normalize_stage(stage_idx)
	match s:
		15:
			# 갓차: 오로라 사이클 (적→청→금→보라)
			var cols := [Color(1.0, 0.16, 0.29), Color(0.13, 0.90, 1.0), Color(1.0, 0.82, 0.29), Color(0.71, 0.29, 1.0)]
			var ph: float = time_s * 1.15
			var i0: int = int(floor(ph)) % 4
			var f: float = ph - floor(ph)
			return (cols[i0] as Color).lerp(cols[(i0 + 1) % 4] as Color, f)
		8:
			return Color(0.69, 0.15, 1.0)
		10:
			return Color(1.0, 0.78, 0.22)
		7:
			return Color(1.0, 0.17, 0.36)
		5, 6:
			return Color(0.55, 0.22, 1.0)
		_:
			return Color(0.55, 0.22, 1.0)
