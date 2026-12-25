class_name Road
extends RefCounted
## 해안도로 수학 — 로드 스페이스(s: 전진 거리 m, x: 차로 중심 기준 좌우 m) ↔ 월드 좌표.
## 전진 방향은 -Z. 완만한 S 커브(curve_x)와 살짝 오르내리는 해안 고속도로(lift).

const LANE_W := 2.45
const LANES := 5
const LANE_MIN := -2
const LANE_MAX := 2
const ROAD_HALF := 7.6
const CURB_X := 7.9
const SIDE_X := 8.6
const SEA_SHORE_X := -44.0
const TILE_LEN := 30.0
const TILE_COUNT := 12
const ROAD_AHEAD := 330.0


static func curve_x(s: float) -> float:
	return sin(s * 0.0105) * 8.5 + sin(s * 0.0041 + 1.3) * 5.5 + sin(s * 0.024 + 0.4) * 0.6


static func curve_slope(s: float) -> float:
	return cos(s * 0.0105) * 8.5 * 0.0105 + cos(s * 0.0041 + 1.3) * 5.5 * 0.0041 + cos(s * 0.024 + 0.4) * 0.6 * 0.024


static func lift(s: float) -> float:
	return 1.0 + sin(s * 0.012 + 1.1) * 0.5 + sin(s * 0.029 + 0.3) * 0.22


static func yaw(s: float) -> float:
	return -atan(curve_slope(s))


static func lane_x(lane: int) -> float:
	return float(lane) * LANE_W


## 기준점(s)에서 차로 중심으로부터 x 만큼 떨어진 월드 좌표. extra_y 로 높이 보정.
static func point(s: float, x: float = 0.0, extra_y: float = 0.0) -> Vector3:
	return Vector3(curve_x(s) + x, lift(s) + extra_y, -s)


## 해당 지점에서 도로 진행 방향을 바라보는 Basis (Y축 회전).
static func basis(s: float, x: float = 0.0, extra_y: float = 0.0) -> Basis:
	return Basis(Vector3.UP, yaw(s))


static func transform(s: float, x: float = 0.0, extra_y: float = 0.0) -> Transform3D:
	return Transform3D(basis(s), point(s, x, extra_y))


## 로드 스페이스의 점(차로 기준 x, 전진 오프셋 z) → 월드. z는 플레이어 기준 "앞" 거리(음수 = 뒤).
static func point_ahead(player_s: float, z_ahead: float, x: float = 0.0, extra_y: float = 0.0) -> Vector3:
	return point(player_s + z_ahead, x, extra_y)
