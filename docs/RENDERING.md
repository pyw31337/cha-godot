# 렌더링 방침 — v0.2.0 고폴리 PBR · ACES · Glow

## 1. 파이프라인 한 장 요약

| 층 | 선택 | 설정 위치 |
|---|---|---|
| 렌더러 | Mobile / Vulkan, MSAA 3D 2x, debanding on, anisotropic 2x | `project.godot [rendering]` |
| 톤맵 | **ACES Filmic** (`TONE_MAPPER_ACES`), 노출 1.0(주행) / 0.96(타이틀), contrast 1.12~1.14 · saturation 1.16~1.2 | `race_world.gd:_build_environment`, `title_screen.gd:_build_world` |
| 하늘 | `PanoramaSkyMaterial` + Poly Haven HDRI 1K, radiance 128 · `PROCESS_MODE_INCREMENTAL`, `background_energy_multiplier` 0.95(낮) / 0.42(노을) / 0.62(야경) | `ComboAtmosphere`, `title_screen.gd` |
| 주변광·반사 | `ambient_light_source = AMBIENT_SOURCE_SKY`, `reflected_light_source = REFLECTION_SOURCE_SKY` — 하늘 HDRI 가 주변광과 차체 클리어코트 반사를 만든다 | `race_world.gd`, `title_screen.gd` |
| 주광 | `DirectionalLight3D`(그림자 2분할·110m·blur 1.4) — 낮 1.55 · 노을 0.95 · 야경 0.4 | `ComboAtmosphere._apply` |
| 안개 | 깊이 안개(지수), 낮 0.0011 → 야경 0.012, `fog_sky_affect 0.12`, `fog_aerial_perspective 0.3` — **과노출 화이트아웃 제거** | `ComboAtmosphere` |
| Glow/Bloom | additive, `glow_hdr_threshold 0.95`, `glow_hdr_scale 2.0`, intensity 0.55→1.35, bloom 0.06→0.25 | `RaceWorld`, `ComboAtmosphere` |
| 재질 | `StandardMaterial3D` PBR(알베도 sRGB + OpenGL 노멀 + ARM ORM) + 차체 clearcoat`(1.0/0.03)` | `race_stage.gd:_make_pbr_material`, `vehicle_factory.gd:_tuned_material` |
| 바다 | `shaders/ocean.gdshader` — 해석적 파도 노멀 + 프레넬 하늘 반사, 스페큘러 0.65 | 왼쪽 해변 |
| 발광 | 차량 램프(LED 8스트립 + 램프 재질 energy 6~9), 건물 창문·네온·간판·가로등(단계별 ×0.75→×2.6) | `vehicle_factory.gd`, `RaceStage.set_emissive_boost` |

## 2. 차량 재질 규칙 (`vehicle_factory.gd`)

- **`paint`**: 펄 화이트 `(0.93, 0.945, 0.965)` · `metallic 0.35` · `roughness 0.14` · `clearcoat_enabled` · `clearcoat 1.0` · `clearcoat_roughness 0.03` (HDRI 반사).
- 트래픽 차량은 원래 색을 유지하되 `metallic ≥ 0.5`, `roughness 0.12~0.24`, `clearcoat 0.9` 로 반사 보강.
- **`glass*`**: `(0.016, 0.024, 0.038)` α 0.82 · `metallic 0.25` · `roughness 0.04` · clearcoat 1.0 — 어두운 틴트 유리(임포터가 `KHR_materials_transmission` 을 옮기지 않아 코드에서 설정).
- `light_front*` → 발광 `(0.82,0.92,1.0)` energy 7.5(히어로)/3.5, `light_rear*`·`lamp_red*` → `(1.0,0.07,0.04)` energy 6.0/3.2.
- **히어로 두 줄 LED**: 프론트 좌우 각 2줄(총 4) + 리어 풀폭 2줄 + 코너 수직 2 = 8 스트립, 발광 energy 9/8. 헤드램프 `SpotLight3D` 2개(28m, 30°, energy 3.2).
- 바퀴는 `wheel_FL/FR/RL/RR` 노드를 차체 가로축으로 회전(`VehicleFactory.spin_wheels`), 타이틀 쇼케이스에서도 회전.

## 3. 콤보 단계와 환경 보간 (`ComboAtmosphere`)

`darkMix = clamp((combo-2)/4)`, `zeroMix = clamp((combo-4)/2)`, `stage = min(7, combo)` 지수 평활(2.4).

| stage | HDRI | 주변광 에너지 | 안개 밀도 | 노출 | Glow | 발광 부스트 |
|---:|---|---:|---:|---:|---:|---:|
| 0 | 낮 `syferfontein_18d_clear_puresky` | 0.45 | 0.0011 | 1.00 | 0.55 | ×0.75 |
| 3 | 노을 `belfast_sunset_puresky` | ~0.42 | ~0.004 | ~0.97 | ~0.9 | ×1.5 |
| 6~7 | 야경 `rooftop_night` | 0.16 | 0.012 | 1.05 | 1.35 | ×2.6 |

- 네온 레일: 도로 외측 ±9.225m, 0.18×2.1×260m, `BLEND_MODE_ADD`, stage 1+ 표시(불투명도 0.45→1.0, 발광 0.35→2.2).
- 타이틀 화면: 노을 HDRI 고정, 노출 0.96, Glow 0.72, 발광 부스트 ×1.6, 히어로 앞쪽 소프트 필 `OmniLight3D`(2.4, 15m)로 역광에서도 펄 화이트가 살도록.

## 4. 검수 방법 (로컬)

- 헤드리스: `godot --headless --path . --quit-after 90`(타이틀) / `res://scenes/race.tscn --quit-after 240` → SCRIPT ERROR 없음(CI 스모크와 동일).
- 수치 검증: `godot --headless --path . --script res://tools/verify_v020.gd` → `docs/verification-v0.2.0.json`(모델별 tris/AABB, 가드레일 140섹션 회전·정렬, 무대 트라이앵글, 자산 존재).
- 렌더 스크린샷: 헤드리스 Wayland(cage headless + Mesa llvmpipe) + `tools/screenshot_runner.gd`. 소프트웨어 Vulkan(Mobile) 렌더링은 되지만 **뷰포트 읽기(`get_image`)에서 lavapipe 가 SIGBUS 로 죽어** 스크린샷은 OpenGL Compatibility(llvmpipe) 로 찍었습니다. 따라서 clearcoat 반사·HDR 글로우 문턱 등 Mobile 전용 특징은 스크린샷에 일부만 반영됩니다.
