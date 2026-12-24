# 에셋 라이선스 출처 (v0.2.0)

v0.2.0 (2026-12-25) 부터 Kenney 로우폴리 킷은 **전부 폐기**하고 아래 고폴리 CC0 자산으로 교체했습니다.

## 차량 · 도로 · 도시 · 해안 모델 — tevy.dev (CC0 1.0)

- 사이트: <https://tevy.dev/> · 모델 목록: <https://tevy.dev/models> · 라이선스: "All assets are CC0 1.0." (<https://creativecommons.org/publicdomain/zero/1.0/>)
- 각 모델 페이지: `https://tevy.dev/models/<slug>` — 페이지의 License 항목 `CC0 1.0` 확인 후 내려받음(2026-12-25).
- 내려받은 파일은 `EXT_meshopt_compression` + `KHR_texture_basisu` 라서 `gltfpack 1.3 -noq -kn -km -ke` 로 무압축·부동소수점 속성으로 변환해 `assets/models/tevy/*.glb` 로 저장(기하·재질·텍스처 동일).

| 저장 파일 | tevy slug / 버전 · LOD | 트라이앵글 |
|---|---|---:|
| `suv.glb` (주인공 화이트 SUV) | `suv` v1 LOD0 | 44,388 |
| `hatchback.glb` | `hatchback` v1 LOD1 | 10,484 |
| `estate_car.glb` | `estate-car` v1 LOD1 | 10,297 |
| `city_taxi.glb` | `city-taxi` v1 LOD1 | 13,844 |
| `delivery_van.glb` | `delivery-van` v1 LOD1 | 12,018 |
| `police_car.glb` | `police-car` v1 LOD1 | 15,399 |
| `pickup_truck.glb` | `pickup-truck` v1 LOD1 | 11,622 |
| `guardrail_section.glb` | `guardrail-section` v1 LOD2 | 440 |
| `highway_street_light.glb` | `highway-street-light` v1 LOD2 | 968 |
| `office_tower.glb` | `office-tower` v2 LOD2 | 1,212 |
| `office_tower_near.glb` | `office-tower` v2 LOD1 | 18,696 |
| `korean_apartment_tower.glb` | `korean-apartment-tower` v1 LOD2 | 1,928 |
| `apartment_block.glb` | `apartment-block` v2 LOD2 | 836 |
| `karaoke_building.glb` | `karaoke-building` v1 LOD0 | 2,868 |
| `billboard_tower.glb` | `billboard-tower` v2 LOD1 | 4,534 |
| `vertical_sign_tower_led.glb` | `vertical-sign-tower-led` v1 LOD0 | 1,568 |
| `traffic_cone.glb` | `traffic-cone` v1 LOD0 | 1,679 |
| `lifeguard_tower.glb` | `lifeguard-tower` v2 LOD2 | 1,528 |
| `lighthouse.glb` | `lighthouse` v2 LOD2 | 4,289 |
| `beach_umbrella.glb` | `beach-umbrella` v1 LOD1 | 1,337 |

## 야자수 — mint.gg (CC0 1.0)

- `palm_tree.glb` ← `https://mint.gg/free-3d-models/palm-tree` (19,100 tris · CC0 1.0)
- `coconut_palm_tree.glb` ← `https://mint.gg/free-3d-models/coconut-palm-tree` (19,584 tris · CC0 1.0)
- 다운로드 URL: `https://mint.gg/free-3d-models/download/<slug>.glb` (로그인 없음).
- 모바일 예산을 위해 `gltfpack -si 0.4 -sa -tw -tl 1024` 로 경량화(7,572 / 7,774 tris, WebP 1024 텍스처).

## Poly Haven (CC0 1.0)

- 라이선스: <https://polyhaven.com/license>
- 텍스처(1K): `asphalt_02` · `precast_stone_paving` · `coast_sand_01` · `concrete_floor_worn_001`
- HDRI(1K HDR): `syferfontein_18d_clear_puresky`(낮) · `belfast_sunset_puresky`(노을) · `rooftop_night`(야경)
- 각 자산 페이지: `https://polyhaven.com/a/<id>`

## 폰트 (SIL Open Font License 1.1)

| 파일 | 출처 | 라이선스 원문 |
|---|---|---|
| `assets/fonts/Jua-Regular.ttf` | <https://github.com/google/fonts/tree/main/ofl/jua> | `docs/licenses/fonts/OFL-Jua.txt` |
| `assets/fonts/NanumGothic-Bold.ttf` | <https://github.com/google/fonts/tree/main/ofl/nanumgothic> | `docs/licenses/fonts/OFL-NanumGothic.txt` |
| `assets/fonts/NanumGothic-Regular.ttf` | 위와 같음 | 위와 같음 |

## UI · BGM

- `assets/ui/btn-left/right/turbo/jump/cannon/settings/pause/sound/mute.png`, `icon-coin.png`, `icon-fuel.png` (11종): 기존 웹 버전 v2 에서 제작한 **자체 제작(오리지널)** UI 에셋.
- `assets/ui/btn-go.png`, `btn-blue.png`, `panel-glass.png`, `panel-light.png`: v0.2.0 용으로 직접 생성한 **자체 제작** UI 텍스처.
- `assets/audio/bgm/bgm-race.mp3` (69.0초) · `bgm-fever.mp3` (70.5초): v0.2.0 용 **자체 제작(오리지널)** BGM.
- `assets/audio/voice/*.mp3`(9) · `assets/audio/combo/*.mp3`(7): 기존 웹 버전에서 제작한 오리지널 TTS 응원·콤보 외침.

## 폐기된 자산 (v0.2.0 에서 삭제)

- Kenney Car Kit 3.1 · Racing Kit 2.0 · City Kit Roads 2.2 · City Kit Commercial 2.1 · City Kit Suburban 2.0 · Nature Kit 2.1 (전부 CC0, 저폴리) — `assets/models/kenney_*` 및 라이선스 사본 삭제.
- Poly Haven `concrete_road_barrier` / `street_lamp_01` glTF 모델(고폴리지만 tevy 모델로 대체) 삭제.
