# 아키텍처 — 박서준 차차차 Godot 4

## 1. 엔진·플랫폼 설정

| 항목 | 값 | 위치 |
|---|---|---|
| 엔진 | Godot **4.4** stable (`config/features=PackedStringArray("4.4","Mobile")`) | `project.godot` |
| 렌더러 | **Mobile / Vulkan** (`renderer/rendering_method="mobile"`) | `project.godot` |
| AA | MSAA 3D **2x** (`anti_aliasing/quality/msaa_3d=1`), 2D AA·SSAA 꺼짐 | `project.godot` |
| 텍스처 압축 | ETC2/ASTC (`textures/vram_compression/import_etc2_astc=true`) | `project.godot`, Android export |
| 물리 | **Jolt Physics** (Godot 4.4 내장, `physics/3d/physics_engine="Jolt Physics"`) · 폴백 GodotPhysics3D | `project.godot` |
| 화면 | 논리 해상도 1280×720, `stretch/mode=canvas_items`, `stretch/aspect=expand` | `project.godot` |
| 방향 | 센서 가로(`window/handheld/orientation=4`) — 폴드2 접힘/펼침 양방향 회전 대응 | `project.godot` |
| 주사율 | VSync on + `max_fps` 30/60/120 (설정 화면에서 선택, 기본 60) | `SettingsStore.apply_display()` |
| ABI | `arm64-v8a` 단일 | `export_presets.cfg` |
| 패키지 | `kr.pyw31337.chagodot` · 앱 이름 「박서준 차차차」 · INTERNET·VIBRATE 권한만 | `export_presets.cfg` |
| 자동 로드 | `SettingsStore` → `AudioBusManager` 순 | `project.godot [autoload]` |

### 대상 기기와 화면비

| 기기 | 해상도(대표) | 비율 | 대응 방식 |
|---|---|---|---|
| Galaxy Z Fold 2 (펼침) | 1768×2208 | ≈5:4 (1.25) | `expand` 로 세로 여유를 늘리고 HUD 는 모서리 앵커 + px 여백 |
| Galaxy Z Fold 2 (접힘) | 816×2260 | ≈20:9 | 좌우 터치 버튼은 하단 모서리 앵커(140px)라 좁은 폭에서도 겹치지 않음 |
| Galaxy Tab S7 | 2560×1600 | 16:10 | 중앙 콤보·콜아웃은 `anchor 0.5`, 하단 버튼은 모서리 앵커 |
| 일반 폰 | 1080×2400 | 20:9 | 동일 |

텍스트·버튼 크기는 논리 픽셀(1280×720 기준) 고정값이라 `canvas_items` 스트레치로 모든 기기에서 같은 비율로 보인다.
세로(portrait)로 회전하면 `expand` 가 세로를 늘려 비율을 유지하지만 가로 UI 가 위·아래로 분산된다 — Phase 3 에서 portrait 전용 배치 또는 가로 잠금을 결정한다.

## 2. 씬 구조

```
scenes/title.tscn        Node3D   ─ scripts/ui/title_screen.gd     타이틀: 실시간 3D 쇼케이스 + 로고·난이도·달려라! (v0.2.0)
scenes/race.tscn         Node3D   ─ scripts/core/race_world.gd     주행 월드 전체를 코드로 조립
scenes/hud.tscn          CanvasLayer ─ scripts/ui/hud.gd            HUD + 터치 버튼 + 오버레이
scenes/settings.tscn     Control  ─ scripts/ui/settings_screen.gd  볼륨·표시·난이도·닉네임
scenes/leaderboard.tscn  Control  ─ scripts/ui/leaderboard_screen.gd
```

씬 파일은 루트 노드 + 스크립트만 담고, 노드 트리는 스크립트가 만든다(에디터 없이도 git diff 로 검토하기 쉽고, 씬 UID 충돌이 없다). `race_world.gd` 가 만드는 노드 트리:

```
RaceWorld (Node3D)
├─ WorldEnvironment ─ Environment(BG_SKY: PanoramaSkyMaterial + HDRI)
├─ DirectionalLight3D (그림자 2분할, 110m)
├─ Road / Sidewalk×2 / Sand×2 / Sea×2 / Ground           MeshInstance3D + StandardMaterial3D(PBR)
├─ MultiMeshInstance3D "Dashes"                          4개 차선 경계 × 33 대시
├─ Scenery (rail 44 · lightPost 12 · palm 20 · building 14 · Phero PBR 2)  스크롤·랩
├─ Rail×2 (양쪽 네온 피버 레일, 단계 1+ 에서 표시)
├─ PlayerGV80 (VehicleController) ─ Car_gv80 (Kenney suv-luxury.glb ×1.72)
├─ ChaseCamera (Camera3D) · SpeedFx
├─ TrafficSpawner (Node3D, 풀링 차량)
├─ ComboAtmosphere (Node)
├─ Hud (CanvasLayer, hud.tscn 인스턴스)
└─ LeaderboardClient (HTTPRequest 노드)
```

### 시스템 책임

| 스크립트 | 책임 | 웹 원본 |
|---|---|---|
| `core/difficulty.gd` | 난이도 4종 프리셋(수치 동일) · 스테이지 팔레트 0~7 · 콤보 이름 | `src/game/difficulty.ts` |
| `core/combo_atmosphere.gd` | `dark_mix=(combo-2)/4`, `zero_mix=(combo-4)/2` 보간으로 안개·주변광·태양광·하늘 에너지·네온 레일·HDRI 밴드(낮→노을→야경) 전환 | `StageFx.tsx` + `sim.ts` |
| `core/race_world.gd` | 주행 루프(카운트다운→주행→도착), 점수·콤보·피버·연료, 카메라, 월드 스크롤, HUD 푸시, 리더보드 제출 | `sim.ts` + `RaceCanvas.tsx` |
| `core/settings_store.gd` | 자동 로드. 설정 저장(`user://chacha_settings.cfg`), 디스플레이 적용, 입력 액션 등록 | `settings.ts` |
| `core/input_setup.gd` | 키보드·게임패드 InputMap 액션을 런타임 등록 | — |
| `vehicle/vehicle_controller.gd` | 차선 이동(지수 추종 `lane_snap`), 점프(중력 27·10.4), 속도·연료, 터보, 충돌 스턴, 차체 롤·요·피치 | `sim.ts` 플레이어 step |
| `vehicle/vehicle_factory.gd` | Kenney Car Kit GLB 로더(차종별 축척·트럭 판정·반폭), 에셋 누락 시 박스카 대체 | `models.tsx` 대체 |
| `traffic/traffic_spawner.gd` | `spacing=max(11, base-속도×0.2)` 생성 간격, 2·3대 그룹 확률, z=0 교차 순간 판정(hit/close 식 동일), 풀링·리사이클, 램프 | `sim.ts` spawnGroup·considerGraze |
| `physics/tank_domino.gd` | Phase 2 스캐폴드: RigidBody3D 체인, 기울기(up·dot<0.62) 감지 → 다음 차로 충격 전달 | — |
| `audio/audio_bus_manager.gd` | 버스 4종 + Master, 7단계 콤보 외침(rate 1.0→1.25·gain 1.0→1.26·0.9초 최소 간격), 응원 보이스 9초 쿨다운 | `audio.ts` |
| `fx/speed_fx.gd` | FOV `68 + 속도·터보·단계` 보간, 충돌 흔들림 | `sim.ts` camPunch·shake |
| `net/leaderboard_client.gd` | Worker REST 클라이언트 + 로컬 폴백·병합·순위 | `src/lib/leaderboard.ts` |
| `ui/*` | 화면 5종, `ui_theme.gd` 공통 스타일 | `index.tsx`·`Leaderboard.tsx` |

### 자동 로드 순서와 초기화

1. `SettingsStore._enter_tree()` → `InputSetup.ensure_actions()` → `_load()` (cfg 없으면 기본값)
2. `AudioBusManager._enter_tree()` → 버스 생성(BGM/SFX/Voice/Combo)
3. `SettingsStore._ready()` → VSync·max_fps 적용
4. `AudioBusManager._ready()` → 플레이어 생성, 설정 반영, `SettingsStore.changed` 구독
5. 메인 씬 `title.tscn` → `race.tscn` 전환 시 이전 씬은 `change_scene_to_file` 로 해제(오토로드·리더보드 로컬은 유지)

## 3. 물리

- **차량·차선**: 물리 엔진을 쓰지 않는 결정론적 kinematic 이동(프레임률 독립, `1-exp(-k·Δt)`). 웹 버전 수치를 그대로 쓴다.
- **판정 서브스텝**: `speed×Δt` 를 0.8 m 이하 서브스텝으로 쪼개 전진시켜(`race_world.gd:_step_play`) 고속에서도 차량이 관통하지 않는다.
- **판정 시점**: 트래픽이 z=0 을 교차하는 순간 `gap=|차량 x − 플레이어 x|` 로 1회 판정.
  `hit = 2.45×(트럭 0.62/일반 0.48)`, `close = hit + 2.45×0.95×graze_width`. `gap≤hit` 충돌(연료 −18×난이도 `crash_fuel`, 스턴 0.55초, 속도 ×0.38, 콤보 초기화), `hit<gap≤close` 아슬아슬(콤보 +1, 점수, tightness 0~1).
- **Jolt 사용처**: Phase 2 `TankDomino` — RigidBody3D 차체 체인. 탱크 돌진 임펄스로 첫 차가 기울면 `basis.y·UP < 0.62` 를 넘는 순간 다음 차에 `CHAIN_IMPULSE` 를 넘겨 연쇄 비산. GodotPhysics3D 로 바꿔도 동작하도록 표준 RigidBody3D API 만 사용.

## 4. 데이터 흐름 (주행 1프레임)

```
Input(HUD 버튼 / InputMap) ─▶ VehicleController.steer/jump/turbo  (차선 목표·점프·터보)
RaceWorld._physics_process
  ├─ VehicleController._physics_process : x·y·speed·fuel·distance 갱신
  ├─ _step_play(delta):
  │    ├─ 콤보 잔여시간 감소 → 0 이면 _break_combo
  │    ├─ 서브스텝: distance↑ → TrafficSpawner.maybe_spawn → advance → 교차 판정 시그널
  │    │      near_miss → RaceWorld._on_near_miss (콤보·점수·피버·외침·보이스)
  │    │      crashed  → RaceWorld._on_actor_crashed → player.apply_crash
  │    │      ramp     → player.request_jump(1.45)
  │    ├─ ComboAtmosphere.update_from_combo(combo, delta) → Environment·Sun·HDRI·레일
  │    ├─ SpeedFx.update(...) → Camera3D.fov·offset
  │    └─ _scroll_world(total) → UV 스크롤·대시·소품 랩
  ├─ _process: ChaseCamera 추적(lerp) · look_at
  └─ _push_hud(): 상태 Dictionary → hud.update_state()
연료 0 → _finish_run() → LeaderboardClient.submit_score(await) → hud.show_game_over()
```

## 5. 성능 예산 (60 fps 타깃 · Adreno 650 / Snapdragon 865+)

| 항목 | 예산 | Phase 0 추정(현재 씬) | 비고 |
|---|---|---|---|
| 드로우 콜 | ≤ 220 / 프레임 | ≈ 110~130 | rail 44 · lamp 12 · palm 20 · building 14 · 도로 8 · traffic ≤12 · 차 2 · 레일 2 |
| 트라이앵글(화면 내) | ≤ 300 k | ≈ 155 k | 히어로 PBR 2개(방벽 60.9k + 가로등 30.6k)가 91k 차지 → 반복 사용 금지 |
| 텍스처 VRAM | ≤ 128 MB |≈ 45 MB | 1K PBR 4세트(Poly Haven arm/diff/nor) + HDRI 3장(1K HDR) + Kenney 512px 팔레트 |
| 셰이더·머티리얼 | StandardMaterial3D PBR 중심 | 15종 이내 | 셰이더 2종은 선택형(미사용) |
| 물리 바디 | Phase 0 0개 → Phase 2 ≤ 30 RigidBody | 0 | Jolt |
| 오브젝트 노드 | ≤ 400 | ≈ 220 | 트래픽은 풀링(종류별 4~6대) |
| APK 크기 | Release ≤ 45 MB | **Debug 실측 66 MB**(68,958,837 B, 2026-12-25 CI 빌드) | Debug 템플릿(디버그 런타임) 포함치. Release 템플릿 + ASTC 재압축으로 감소 목표 |

계측 방법: 에디터 디버거의 모니터(렌더/드로우 콜·프리미티브·비디오 메모리) 또는 `Engine.get_frames_per_second()`, Android `adb shell dumpsys gfxinfo`. Phase 4 에서 실기기 프로파일링으로 확정한다.

## 6. 설계 결정 기록

| 결정 | 이유 |
|---|---|
| 노드 트리를 코드로 조립 | 에디터 없이도 검토·머지가 가능하고 `.tscn` UID/직렬화 사고를 줄임. 컴포넌트가 작아 Phase 1 부터 에디터 씬으로 승격 가능 |
| 입력 액션을 런타임 등록 | `project.godot [input]` 의 Object(...) 직렬화는 버전 차이로 깨지기 쉬움 |
| 트래픽을 풀링 | 모바일에서 GLB 인스턴싱·GC 스파이크 방지 |
| 판정을 물리 엔진 대신 kinematic 서브스텝 | 웹 버전과 같은 판정식·같은 난이도 튜닝을 그대로 유지. Jolt 는 Phase 2 파괴·비산에 사용 |
| Kenney 모델은 외부 `Textures/colormap.png` 를 함께 복사 | Kenney 3.x GLB 는 텍스처를 상대 경로로 참조한다 |
| 리더보드 로컬 폴백 JSON | 오프라인(차 안·비행기)에서도 기록이 사라지지 않고, 원격이 살아나면 자동 병합 |
| 에셋 누락 시 절차적 박스카 | 임포트 전/CI 실패 시에도 게임이 검게 죽지 않고 동작 확인 가능 |

## 7. 알려진 한계 (Phase 0)

- 개발 환경에 Godot CLI 가 없어 정적 파싱(gdtoolkit)·경로·API 검토로 확인했고, CI(`barichello/godot-ci:4.4`)에서 `--import`·headless 스모크 테스트(타이틀·주행 씬을 실제로 로드, SCRIPT ERROR 없음)·`--export-debug` 로 첫 APK(66 MB) 빌드까지 성공했다(2026-12-25). 실기기 렌더·터치·소리는 Phase 1 체크리스트에서 확인한다.
- CI 첫 빌드에서 잡힌 Godot 4.4 기본 오류: `round()`(Variant 반환)를 `:=` 로 추론하던 곳 → `roundf()` 로 수정. 4.4 는 `inference_on_variant` 경고를 오류로 취급한다.
- Kenney 차량의 앞뒤 방향(모델 기본 -Z 가정)은 Phase 1 첫 실행에서 스크린샷으로 확인 필요(반대면 `vehicle_factory.gd` 에서 180° 회전 한 줄).
- 한글 폰트: Godot 4 시스템 폰트 폴백(Android Noto Sans CJK)에 의존. 대비가 필요하면 OFL 한글 폰트를 `assets/ui/fonts/` 에 번들(Phase 1).
- 소리: BGM 은 아직 없음(보이스만 연결). 효과음 뱅크는 Phase 1.
- 탱크·스포츠카 변신·대포·미션이 없음(Phase 2·3).


## v0.2.0 (2026-12-25) 구조 변경

- `scripts/core/race_stage.gd` (`class_name RaceStage`) 신설 — 도로·보도·바다(ocean.gdshader)·가드레일(MultiMesh 140)·가로등(12)·스카이라인(2열)·해변 소품·야자수 12·콘을 조립하고 `scroll(total)` 로 흐르게 한다. 타이틀 쇼케이스도 같은 무대를 쓴다.
- `scripts/ui/title_screen.gd` 가 `Node3D` 로 변경 — `scenes/title.tscn` 루트도 Node3D. 노을 HDRI·ACES·Glow 환경, 히어로 SUV, 트래픽 4대, 궤도 카메라, CanvasLayer UI.
- `scripts/vehicle/vehicle_factory.gd` — tevy GLB 로더 + 재질 오버라이드(펄 화이트 클리어코트·틴트 유리·LED) + 두 줄 LED 스트립 + 헤드램프 스팟 + 바퀴 회전(`spin_wheels`). `vehicle_controller.gd` 가 매 물리 프레임 바퀴를 돌린다.
- `scripts/traffic/traffic_spawner.gd` — 트래픽 6종(해치백·왜건·택시·배달밴·경찰차·픽업), 최대 10대, 점프대는 절차 셰브론 램프(`shaders/ramp_chevron.gdshader`).
- `scripts/audio/audio_bus_manager.gd` — BGM 2트랙 루프 + `play_bgm_track` / `set_fever` 크로스페이드.
- `scripts/ui/ui_theme.gd` — Jua·나눔고딕 내장 폰트, 커스텀 아이콘 버튼(`make_icon_button`), 글래스 필(`make_pill_button`), 세그먼트 게이지(`make_segment_bar`).
- `tools/` (export 제외) — `verify_v020.gd`(수치 검수 → docs/verification-v0.2.0.json), `screenshot_runner.gd`(헤드리스 렌더 캡처).
- 예산(v0.2.0 실측): 무대 219,877 tris + SUV 44,484 + 트래픽 ≤10대(≤154k) → 최대 ~419k, 통상 ~330k. 정적 서피스 109, 소품 노드 195+가드레일 MultiMesh 1.
