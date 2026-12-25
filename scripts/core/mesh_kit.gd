class_name MeshKit
extends RefCounted
## 절차적 메쉬 조립 키트 — SurfaceTool 기반. 모든 삼각형은 "바깥 힌트"를 향하도록 와인딩을 보정한다.
## (Godot 4 프론트 페이스 = 시계 방향 → cross(v1-v0, v2-v0) 가 힌트 반대를 향해야 앞면)

const WHITE := Color(1, 1, 1, 1)


static func begin() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


static func tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, hint: Vector3, color: Color = WHITE) -> void:
	var cr: Vector3 = (b - a).cross(c - a)
	if cr.length_squared() < 1e-14:
		return
	if cr.dot(hint) > 0.0:
		var tmp := b
		b = c
		c = tmp
		cr = -cr
	var n: Vector3 = (-cr).normalized()
	st.set_color(color)
	st.set_normal(n)
	st.add_vertex(a)
	st.set_color(color)
	st.set_normal(n)
	st.add_vertex(b)
	st.set_color(color)
	st.set_normal(n)
	st.add_vertex(c)


static func tri_n(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3, color: Color, hint: Vector3) -> void:
	var cr: Vector3 = (b - a).cross(c - a)
	if cr.length_squared() < 1e-14:
		return
	if cr.dot(hint) > 0.0:
		var tmp := b
		b = c
		c = tmp
		var tn := nb
		nb = nc
		nc = tn
	st.set_color(color)
	st.set_normal(na)
	st.add_vertex(a)
	st.set_color(color)
	st.set_normal(nb)
	st.add_vertex(b)
	st.set_color(color)
	st.set_normal(nc)
	st.add_vertex(c)


## 네 점이 둘레 순서(a-b-c-d)일 때 두 삼각형으로 나눠 추가 (평면 법선)
static func quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, hint: Vector3, color: Color = WHITE) -> void:
	tri(st, a, b, c, hint, color)
	tri(st, a, c, d, hint, color)


## 네 점 + 각 정점 노멀 (부드러운 곡면)
static func quad_n(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, na: Vector3, nb: Vector3, nc: Vector3, nd: Vector3, color: Color = WHITE) -> void:
	var hint: Vector3 = na + nb + nc + nd
	tri_n(st, a, b, c, na, nb, nc, color, hint)
	tri_n(st, a, c, d, na, nc, nd, color, hint)


static func box(st: SurfaceTool, center: Vector3, size: Vector3, color: Color = WHITE, basis: Basis = Basis.IDENTITY) -> void:
	var h := size * 0.5
	var c := [
		Vector3(-h.x, -h.y, -h.z), Vector3(h.x, -h.y, -h.z), Vector3(h.x, h.y, -h.z), Vector3(-h.x, h.y, -h.z),
		Vector3(-h.x, -h.y, h.z), Vector3(h.x, -h.y, h.z), Vector3(h.x, h.y, h.z), Vector3(-h.x, h.y, h.z),
	]
	var p: Array[Vector3] = []
	for v in c:
		p.append(center + basis * (v as Vector3))
	# faces: -z, +z, -x, +x, -y, +y
	var faces := [[0, 1, 2, 3], [5, 4, 7, 6], [4, 0, 3, 7], [1, 5, 6, 2], [4, 5, 1, 0], [3, 2, 6, 7]]
	var hints := [Vector3(0, 0, -1), Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(1, 0, 0), Vector3(0, -1, 0), Vector3(0, 1, 0)]
	for i in 6:
		var f: Array = faces[i]
		var hh: Vector3 = basis * (hints[i] as Vector3)
		quad(st, p[f[0]], p[f[1]], p[f[2]], p[f[3]], hh, color)


static func sphere(st: SurfaceTool, center: Vector3, radii: Vector3, segs: int = 12, rings: int = 8, color: Color = WHITE, basis: Basis = Basis.IDENTITY) -> void:
	for i in rings:
		var th0: float = PI * float(i) / float(rings)
		var th1: float = PI * float(i + 1) / float(rings)
		for j in segs:
			var ph0: float = TAU * float(j) / float(segs)
			var ph1: float = TAU * float(j + 1) / float(segs)
			var u0 := Vector3(sin(th0) * cos(ph0), cos(th0), sin(th0) * sin(ph0))
			var u1 := Vector3(sin(th0) * cos(ph1), cos(th0), sin(th0) * sin(ph1))
			var u2 := Vector3(sin(th1) * cos(ph1), cos(th1), sin(th1) * sin(ph1))
			var u3 := Vector3(sin(th1) * cos(ph0), cos(th1), sin(th1) * sin(ph0))
			var a := center + basis * (u0 * radii)
			var b := center + basis * (u1 * radii)
			var c := center + basis * (u2 * radii)
			var d := center + basis * (u3 * radii)
			var hint: Vector3 = basis * ((u0 + u1 + u2 + u3).normalized())
			var na: Vector3 = basis * (u0 / radii).normalized()
			var nb: Vector3 = basis * (u1 / radii).normalized()
			var nc: Vector3 = basis * (u2 / radii).normalized()
			var nd: Vector3 = basis * (u3 / radii).normalized()
			if i == 0:
				tri_n(st, a, c, d, na, nc, nd, color, hint)
			elif i == rings - 1:
				tri_n(st, a, b, d, na, nb, nd, color, hint)
			else:
				quad_n(st, a, b, c, d, na, nb, nc, nd, color)


## 축(Y) 둘레 회전체. profile: Vector2(반지름, 높이) 목록 (아래→위 순서 권장)
static func lathe(st: SurfaceTool, profile: Array, segs: int = 16, color: Color = WHITE, origin: Vector3 = Vector3.ZERO, basis: Basis = Basis.IDENTITY, cap_bottom: bool = false, cap_top: bool = false) -> void:
	var cnt: int = profile.size()
	if cnt < 2:
		return
	# 프로파일 정점별 2D 노멀 (접선의 수직)
	var n2: Array = []
	for i in cnt:
		var p0: Vector2 = profile[maxi(0, i - 1)]
		var p1: Vector2 = profile[mini(cnt - 1, i + 1)]
		var t: Vector2 = p1 - p0
		var nn := Vector2(t.y, -t.x)
		if nn.length_squared() < 1e-10:
			nn = Vector2(1, 0)
		nn = nn.normalized()
		# 반지름 방향 바깥을 향하도록 (r>0 에서 노멀의 r 성분이 + 여야 함)
		if nn.x < 0.0 and absf(p1.x - p0.x) < 1e-6:
			nn = -nn
		n2.append(nn)
	for j in segs:
		var a0: float = TAU * float(j) / float(segs)
		var a1: float = TAU * float(j + 1) / float(segs)
		for i in cnt - 1:
			var p: Vector2 = profile[i]
			var q: Vector2 = profile[i + 1]
			var dir0 := Vector3(cos(a0), 0, sin(a0))
			var dir1 := Vector3(cos(a1), 0, sin(a1))
			var va := origin + basis * (dir0 * p.x + Vector3(0, p.y, 0))
			var vb := origin + basis * (dir1 * p.x + Vector3(0, p.y, 0))
			var vc := origin + basis * (dir1 * q.x + Vector3(0, q.y, 0))
			var vd := origin + basis * (dir0 * q.x + Vector3(0, q.y, 0))
			var na: Vector3 = basis * (dir0 * (n2[i] as Vector2).x + Vector3(0, (n2[i] as Vector2).y, 0)).normalized()
			var nb: Vector3 = basis * (dir1 * (n2[i] as Vector2).x + Vector3(0, (n2[i] as Vector2).y, 0)).normalized()
			var nc: Vector3 = basis * (dir1 * (n2[i + 1] as Vector2).x + Vector3(0, (n2[i + 1] as Vector2).y, 0)).normalized()
			var nd: Vector3 = basis * (dir0 * (n2[i + 1] as Vector2).x + Vector3(0, (n2[i + 1] as Vector2).y, 0)).normalized()
			var hint: Vector3 = (na + nb + nc + nd)
			quad_n(st, va, vb, vc, vd, na, nb, nc, nd, color)
	if cap_bottom:
		disc(st, origin + basis * Vector3(0, (profile[0] as Vector2).y, 0), basis * Vector3(0, -1, 0), maxf(0.0001, (profile[0] as Vector2).x), segs, color, 0.0, basis)
	if cap_top:
		disc(st, origin + basis * Vector3(0, (profile[cnt - 1] as Vector2).y, 0), basis * Vector3(0, 1, 0), maxf(0.0001, (profile[cnt - 1] as Vector2).x), segs, color, 0.0, basis)


## 평면/고리 디스크. basis 의 +Y 가 법선.
static func disc(st: SurfaceTool, center: Vector3, normal: Vector3, radius: float, segs: int = 16, color: Color = WHITE, inner: float = 0.0, basis: Basis = Basis.IDENTITY) -> void:
	var nrm: Vector3 = normal.normalized()
	# basis +Y 를 nrm 으로 보내는 회전
	var b := basis
	if basis.is_equal_approx(Basis.IDENTITY) and absf(nrm.dot(Vector3.UP)) < 0.999:
		var axis := Vector3.UP.cross(nrm)
		if axis.length_squared() > 1e-10:
			b = Basis(axis.normalized(), Vector3.UP.angle_to(nrm))
	for j in segs:
		var a0: float = TAU * float(j) / float(segs)
		var a1: float = TAU * float(j + 1) / float(segs)
		var d0: Vector3 = b * Vector3(cos(a0), 0, sin(a0))
		var d1: Vector3 = b * Vector3(cos(a1), 0, sin(a1))
		if inner <= 0.0:
			tri_n(st, center, center + d0 * radius, center + d1 * radius, nrm, nrm, nrm, color, nrm)
		else:
			var p0 := center + d0 * inner
			var p1 := center + d1 * inner
			var p2 := center + d1 * radius
			var p3 := center + d0 * radius
			quad_n(st, p0, p1, p2, p3, nrm, nrm, nrm, nrm, color)


## 경로를 따라가는 원형 튜브 (가드레일·크롬 몰딩·배기관 등)
static func tube(st: SurfaceTool, pts: PackedVector3Array, radius: float, segs: int = 8, color: Color = WHITE, caps: bool = true) -> void:
	var n: int = pts.size()
	if n < 2:
		return
	var rings: Array = []
	var normals: Array = []
	var prev_u := Vector3.ZERO
	for i in n:
		var t: Vector3
		if i == 0:
			t = (pts[1] - pts[0]).normalized()
		elif i == n - 1:
			t = (pts[n - 1] - pts[n - 2]).normalized()
		else:
			t = (pts[i + 1] - pts[i - 1]).normalized()
		var u: Vector3
		if prev_u == Vector3.ZERO:
			u = t.cross(Vector3.UP)
			if u.length_squared() < 1e-6:
				u = t.cross(Vector3.RIGHT)
		else:
			u = prev_u - t * prev_u.dot(t)
			if u.length_squared() < 1e-8:
				u = t.cross(Vector3.UP)
		u = u.normalized()
		prev_u = u
		var v: Vector3 = t.cross(u).normalized()
		var ring: Array = []
		var nring: Array = []
		for j in segs:
			var a: float = TAU * float(j) / float(segs)
			var d: Vector3 = (u * cos(a) + v * sin(a))
			ring.append(pts[i] + d * radius)
			nring.append(d)
		rings.append(ring)
		normals.append(nring)
	for i in n - 1:
		for j in segs:
			var j2: int = (j + 1) % segs
			var a: Vector3 = rings[i][j]
			var b: Vector3 = rings[i][j2]
			var c: Vector3 = rings[i + 1][j2]
			var d: Vector3 = rings[i + 1][j]
			var na: Vector3 = normals[i][j]
			var nb: Vector3 = normals[i][j2]
			var nc: Vector3 = normals[i + 1][j2]
			var nd: Vector3 = normals[i + 1][j]
			quad_n(st, a, b, c, d, na, nb, nc, nd, color)
	if caps:
		var t0: Vector3 = (pts[0] - pts[1]).normalized()
		disc(st, pts[0], t0, radius, segs, color)
		var t1: Vector3 = (pts[n - 1] - pts[n - 2]).normalized()
		disc(st, pts[n - 1], t1, radius, segs, color)


## 원기둥 (Y축, 바닥→꼭대기 반지름 다르게 가능)
static func cylinder(st: SurfaceTool, base: Vector3, top: Vector3, r0: float, r1: float, segs: int = 12, color: Color = WHITE, caps: bool = true) -> void:
	var axis: Vector3 = top - base
	var length := axis.length()
	if length < 1e-6:
		return
	var up := axis / length
	var ref := Vector3.RIGHT if absf(up.dot(Vector3.RIGHT)) < 0.9 else Vector3.FORWARD
	var u := up.cross(ref).normalized()
	var v := up.cross(u).normalized()
	for j in segs:
		var a0: float = TAU * float(j) / float(segs)
		var a1: float = TAU * float(j + 1) / float(segs)
		var d0: Vector3 = u * cos(a0) + v * sin(a0)
		var d1: Vector3 = u * cos(a1) + v * sin(a1)
		var p0: Vector3 = base + d0 * r0
		var p1: Vector3 = base + d1 * r0
		var p2: Vector3 = top + d1 * r1
		var p3: Vector3 = top + d0 * r1
		var slope_n: Vector3 = (up * (r0 - r1) + (d0 + d1).normalized() * length).normalized()
		var n0: Vector3 = (d0 * length + up * (r0 - r1)).normalized()
		var n1: Vector3 = (d1 * length + up * (r0 - r1)).normalized()
		quad_n(st, p0, p1, p2, p3, n0, n1, n1, n0, color)
		# (slope_n 미사용 경고 방지)
		if slope_n == Vector3.ZERO:
			pass
	if caps:
		disc(st, base, -up, r0, segs, color)
		disc(st, top, up, r1, segs, color)


static func commit(st: SurfaceTool, mesh: ArrayMesh, material: Material) -> int:
	if mesh == null:
		return -1
	var m: ArrayMesh = st.commit(mesh)
	var idx: int = m.get_surface_count() - 1
	if idx >= 0 and material != null:
		m.surface_set_material(idx, material)
	return idx
