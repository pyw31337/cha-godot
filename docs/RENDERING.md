# 렌더링 방침 — PBR 고퀄 + 선명한 림라이트/그레이딩

## 1. 파이프라인 한 장 요약

| 층 | 선택 | 설정 위치 |
|---|---|---|
| 렌더러 | Mobile / Vulkan, MSAA 3D 2x, debanding on, anisotropic 2x | `project.godot [rendering]` |
| 톤맵 | Filmic (`TONE_MAPPER_FILMIC`), contrast 1.08 · saturation 1.12 | `race_world.gd:_build_environment` |
| 하늘 | `PanoramaSkyMaterial` + Poly Haven HDRI 1K(HDR) 3밴드(낮→노을→야경) | `ComboAtmosphere` |
| 주광 | `DirectionalLight3D` 1개, 2분할 그림자(110 m), 에너지·색은 단계 보간 | `race_world.gd`, `ComboAtmosphere` |
| 재질 | `StandardMaterial3D` PBR(알베도 sRGB + OpenGL 노멀 + ARM ORM + roughness GREEN) | `race_world.gd:_make_pbr_material` |
| 안개 | `Environment.fog_enabled`(깊이 안개, sky_affect 0.35) — 거리 안개가 원거리 스폰을 가린다 | `ComboAtmosphere._apply` |
| 글로우 | `glow_enabled`, additive, 단계 6+ 에서 intensity 0.25→1.15 | `ComboAtmosphere._apply` |
| 림라이트/카툰(선택) | `shaders/toon_rim_optional.gdshader` — 4단 셀 음영 + 프레넬 림 | Phase 1 차체 적용 검토 |
| 네온 레일(선택) | `shaders/neon_rail.gdshader` — 스크롤 스트라이프 발광 | Phase 2 제로의 영역 |

## 2. PBR 재질 규칙

- Poly Haven 1K 세트는 `_diffuse_1k.jpg`(sRGB), `_nor_gl_1k.jpg`(OpenGL, Godot 기본), `_arm_1k.jpg`(R=AO·G=Roughness·B=Metal)로 구성한다.
  ```gdscript
  mat.albedo_texture = diff
  mat.normal_enabled = true; mat.normal_texture = nor
  mat.ao_enabled = true; mat.ao_texture = arm; mat.ao_texture_channel = TEXTURE_CHANNEL_RED
  mat.roughness_texture = arm; mat.roughness_texture_channel = TEXTURE_CHANNEL_GREEN   # 기본은 RED 이므로 반드시 GREEN
  ```
- UV 타일: 도로 8 m · 보도 4 m · 모래 10 m 당 1회(`uv1_scale`). 스크롤은 `uv1_offset.y = fposmod(distance / tile, 1.0)` — 별도 셰이더 없이 이동감을 낸다.
- 텍스처 필터: `TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC`. 도로처럼 기울어 보이는 면의 반짝임을 줄인다.
- 색: 낮에는 HDRI 빛을 살리고, Stage 4+ 에서는 팔레트 색(`Difficulty.stage_palette`)을 안개·주광·주변광에 섞어 "색이 물드는" 느낌을 낸다.
- 차체: Phase 1 에서 `clearcoat_enabled`(Godot 4.4 StandardMaterial3D)와 금속·유리 재질, Kenney `wheel-*` 분리 회전을 추가한다.

## 3. 콤보 단계와 환경 보간 (`ComboAtmosphere`)

원본 웹 v4 의 `darkMix = clamp((combo-2)/4)`, `zeroMix = clamp((combo-4)/2)`, `stage = min(7, combo)` 를 그대로 보간한다(지수 평활 `1-exp(-2.4·Δt)`).

| stage | 팔레트 | HDRI | 주변광 에너지 | 안개 밀도 | 레일 불투명도 | 연출 |
|---:|---|---|---:|---:|---:|---|
| 0 | COAST `#7fdcff` | 낮 (`syferfontein_18d_clear_puresky`) | 0.85 | 0.0025 | 0 | 맑은 해안 |
| 1~2 | 차차차·기똥차 (라임) | 낮 | 0.85→0.78 | ↑ | 0.6 | 옅은 색 물듦 |
| 3 | 기가차 (전기 시안) | **노을** (`belfast_sunset_puresky`) | 0.70 | ~0.006 | 0.72 | 노을·불꽃 시작 |
| 4 | 슈퍼차 (바이올렛/마젠타) | 노을 | 0.55 | 0.01 | 0.84 | 비네트(Phase 2) |
| 5 | 메가차 (골드/앰버) | 노을 | 0.45 | 0.012 | 0.92 | 매드맥스 프레임(Phase 2) |
| 6~7 | 울트라차·하이퍼차 (크림슨) | **야경** (`rooftop_night`) | **0.18** | 0.035 | 1.0 | **제로의 영역** — 어둠 집중, 글로우 최대, 네온 레일 |

- 레일: 도로 양 끝 `BoxMesh(0.22×2.6×260)` + `BLEND_MODE_ADD` 발광. stage 1+ 부터 보이고 불투명도·발광이 단계와 함께 오른다. Phase 2 에서 HUD 스크롤 워터마크(`Difficulty.stage_rail_text`)와 `neon_rail.gdshader` 로 교체.
- HDRI 교체는 밴드 경계(3, 6)에서만 일어나며 `ResourceLoader.exists` 로 없으면 경고 후 이전 하늘을 유지한다.

## 4. 안개와 페이드인/아웃 · 리사이클

- 트래픽은 `z = -170 m` 에서 등장한다. 카메라(≈ z+9.6, far 420) 기준 180 m 앞이고, 낮 안개 밀도 0.0025(가시거리 수백 m)에서도 Stage 가 올라가면 더 짙어진다. 등장 지점이 시야 안쪽 깊숙하므로 **뿅 하고 나타나는 느낌이 없다**.
- 리사이클은 `z > +18 m` — 카메라(z≈9.6) **뒤로 완전히 지나간 뒤**다. 그 순간 노드는 풀로 돌아가고 화면에서 보이지 않는다.
- 페이드가 더 필요하면 Phase 1 에서 (a) 등장 0.4초 알파/스케일 페이드, (b) `visibility_range_end` + 거리 페이드, (c) 셰이더 디졸브 중 선택한다. 현재는 (0) 하드 컷 — 안개가 가려 주는 상태.
- 램프 등 소품도 같은 스크롤·랩 규칙(`ROAD_LENGTH + 20 m`)으로 카메라 뒤에서 앞으로 되돌린다.

## 5. 성능 규칙 (모바일)

1. **드로우 콜**: 반복 소품(가드레일 44·가로등 12·야자수 20·빌딩 14)은 Phase 1 에서 MultiMesh 또는 병합 메시로 묶는다(현재 개별 인스턴스).
2. **히어로 PBR 모델 주의**: Poly Haven `concrete_road_barrier` 60.9k tris, `street_lamp_01` 30.6k tris — 반복 금지, 각 1개(합계 91k tris). 반복 위치는 Kenney 저폴리(68·340 tris) 사용.
3. **그림자**: `DirectionalLight3D` 2분할·110 m·2048. 꼭 필요한 차량·도로 소품만 `cast_shadow ON`(도로·대시·레일은 OFF).
4. **MSAA 2x** 고정. 저사양에서는 Phase 4 에서 0x 옵션 추가 가능.
5. **텍스처**: 1K 기본, ETC2/ASTC 임포트. 2K 는 Phase 4 태블릿 옵션 검토.
6. **글로우**: 단일 해상도(환경 기본), 과도한 bloom 금지.

## 6. 선택 셰이더

- `shaders/toon_rim_optional.gdshader`
  - `fragment()`: 알베도·러프니스, 프레넬 `RIM`, `RIM_TINT`, 약한 `EMISSION` 림.
  - `light()`: `floor(ndl×4+0.5)/4` 4단 셀 음영 + 고정 스페큘러.
  - 사용처: 차체에 "선명한 림라이트·카툰 색감"을 얹을 때 `material_override` 로 교체. 기본 파이프라인은 StandardMaterial3D(PBR)이라 없어도 게임은 동일하게 동작한다.
- `shaders/neon_rail.gdshader`
  - `unshaded, blend_add, depth_draw_never, fog_disabled`. UV.y 사인 밴드 + TIME 펄스, `color_a/b` 는 단계 팔레트로 구동.
  - 사용처: Phase 2 제로의 영역 레일.
