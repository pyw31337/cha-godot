# 에셋 카탈로그 — v0.2.0 고폴리 PBR (2026-12-25)

Kenney 로우폴리 블록은 **전부 삭제**했습니다. 모든 수치는 Godot 4.4 가 실제 임포트한 GLB 에서
`tools/verify_v020.gd` 로 측정한 값입니다(`docs/verification-v0.2.0.json`).

## 1. 차량 (모두 tevy.dev CC0 1.0, 미터 단위·+Z 앞 → 180° 돌려 -Z 주행 방향)

| 역할 | 파일 | 트라이앵글 | 크기(m) | 분리 휠 | 비고 |
|---|---|---:|---|---|---|
| 주인공 화이트 SUV | `tevy/suv.glb` (LOD0) | **44,484** (모델 44,388 + LED 96) | 2.14×1.70×4.65 | 4바퀴 + 스티어링 | 펄 화이트 클리어코트·틴트 유리·두 줄 LED 8스트립·헤드램프 스팟 2 |
| 해치백 | `tevy/hatchback.glb` (LOD1) | 10,484 | 2.03×1.46×4.10 | 4 | 트래픽 |
| 왜건(세단 역할) | `tevy/estate_car.glb` (LOD1) | 10,297 | 2.08×1.50×4.70 | 4 | 트래픽 |
| 택시 | `tevy/city_taxi.glb` (LOD1) | 13,844 | 1.74×1.72×4.70 | 4 | 루프 택시등 발광 |
| 배달 밴 | `tevy/delivery_van.glb` (LOD1) | 12,018 | 2.46×2.55×5.95 | 4 | 트럭 판정(반폭 0.62) |
| 경찰차 | `tevy/police_car.glb` (LOD1) | 15,399 | 2.13×1.60×5.22 | 4 | 트래픽 |
| 픽업 | `tevy/pickup_truck.glb` (LOD1) | 11,622 | 2.21×1.82×5.30 | 4 | 트럭 판정 |

재질 오버라이드(인스턴스별 `surface_override_material`): `paint`→펄 화이트 `albedo (0.93,0.945,0.965)` · `metallic 0.35` · `roughness 0.14` · `clearcoat 1.0 / 0.03`;
`glass`→`(0.016,0.024,0.038)` α0.82 · `roughness 0.04`; `light_front`→발광 7.5; `light_rear`/`lamp_red`→발광 6.0; `rim_machined` metallic 1.0 roughness 0.16.

## 2. 도로·도시·해안 (tevy.dev CC0 + Poly Haven CC0 + mint.gg CC0)

| 자산 | 파일 | 트라이앵글 | 배치 |
|---|---|---:|---|
| W빔 가드레일 4m | `tevy/guardrail_section.glb` (LOD2) | 440 × 140 = 61,600 | MultiMesh 1 드로우콜. 도로 외측 ±7.695m, yaw ±90°, 4m 간격 |
| 고속도로 가로등 12m | `tevy/highway_street_light.glb` (LOD2) | 968 × 12 = 11,616 | 양쪽 보도, 44m 간격, OmniLight 12(따뜻한 0.82/0.58) |
| 오피스 타워 71m | `tevy/office_tower_near.glb` (LOD1, 근경) · `office_tower.glb` (LOD2, 원경) | 18,696 / 1,212 | 오른쪽 스카이라인 |
| 한국 아파트 타워 63m | `tevy/korean_apartment_tower.glb` (LOD2) | 1,928 | 오른쪽 스카이라인 4채 |
| 아파트 블록 22m | `tevy/apartment_block.glb` (LOD2) | 836 | 오른쪽 |
| 노래방(네온) 21m | `tevy/karaoke_building.glb` (LOD0) | 2,868 | 도로 가까이 2채 |
| LED 세로간판 | `tevy/vertical_sign_tower_led.glb` | 1,568 | 3개 |
| 하이웨이 빌보드 14m | `tevy/billboard_tower.glb` (LOD1) | 4,534 | 1개 |
| 등대 30m | `tevy/lighthouse.glb` (LOD2) | 4,289 | 왼쪽 해변 원경 |
| 인명구조대 | `tevy/lifeguard_tower.glb` (LOD2) | 1,528 × 2 | 왼쪽 해변 |
| 파라솔 | `tevy/beach_umbrella.glb` (LOD1) | 1,337 × 3 | 왼쪽 해변 |
| 교통 콘 | `tevy/traffic_cone.glb` | 1,679 × 5 | 보도 |
| 야자수 | `tevy/palm_tree.glb` · `coconut_palm_tree.glb` (mint.gg CC0, 경량화) | 7,572 / 7,774 × 12 | 양쪽 보도 밖(스케일 3.5~4.7) |

- 지면·바다: Poly Haven `asphalt_02`(틴트 0.36/0.38/0.43) · `precast_stone_paving` · `coast_sand_01` · `concrete_floor_worn_001` 1K PBR + 절차 바다 셰이더 `shaders/ocean.gdshader`(해석적 파도 노멀 + 프레넬 하늘 반사).
- HDRI(Poly Haven CC0 1K HDR): `syferfontein_18d_clear_puresky`(낮) · `belfast_sunset_puresky`(노을/타이틀) · `rooftop_night`(야경).
- 무대 합계: 정적 158,013 tris(야자수·건물·소품·지면) + 가드레일 61,600 + 차선 점선 264 = **219,877 tris** (히어로 SUV 44,484 별도, 트래픽은 최대 10대 × 10.3k~15.4k).

## 3. UI · 폰트 · 오디오

- UI 11종: `assets/ui/btn-left.png` · `btn-right.png` · `btn-turbo.png` · `btn-jump.png` · `btn-cannon.png` · `btn-settings.png` · `btn-pause.png` · `btn-sound.png` · `btn-mute.png` · `icon-coin.png` · `icon-fuel.png`
  + v0.2.0 생성 글래스 필/패널 4종: `btn-go.png` · `btn-blue.png` · `panel-glass.png` · `panel-light.png`
- 폰트: `Jua-Regular.ttf`(제목) · `NanumGothic-Bold.ttf` · `NanumGothic-Regular.ttf` (OFL 1.1) — 시스템 폴백 제거.
- BGM: `assets/audio/bgm/bgm-race.mp3`(69.0s) · `bgm-fever.mp3`(70.5s), 루프 + 피버 크로스페이드 1.0s.
- 보이스 16종 유지: `audio/combo/` 7 + `audio/voice/` 9.

## 4. 삭제된 로우폴리 (Kenney)

`assets/models/kenney_car_kit` (50 GLB + colormap) · `kenney_city_commercial` (41) · `kenney_city_roads` (95) · `kenney_city_suburban` (40) · `kenney_nature_kit` (24) · `kenney_racing_kit` (112) · `assets/models/polyhaven` (glTF 2종) · `docs/licenses/Kenney_*`.
