# 박서준 차차차 — Godot 4 Android 네이티브

아들 박서준을 위한 3D 해안도로 레이싱 게임 **「박서준 차차차」 차세대 버전**의 Godot 4 · Android APK 네이티브 프로젝트입니다.
기존 웹 버전(`pyw31337/cha`)은 건드리지 않고, 그 게임의 규칙·수치·보이스를 Godot 4 로 옮겨 와 안드로이드에서 바로 달릴 수 있는 APK 를 만드는 것이 목표입니다.

- **비용 $0**: Godot 4(MIT) + CC0 에셋(Kenney · Poly Haven · ambientCG · Quaternius)만 사용합니다. 상용 게임·타사 저작권 리소스는 복제하지 않습니다.
- **대상 기기**: Galaxy Z Fold 2(펼침 ≈5:4 · 접힘 ≈20:9) / Galaxy Tab S7(16:10) / 일반 안드로이드 폰(20:9). 세 기기 모두 Snapdragon 865+ · Adreno 650 · 120Hz.
- **현재 상태**: **Phase 0 — 플레이어블 골격 + 첫 APK 빌드 성공**(2026-12-25). 타이틀 → 난이도 선택 → 5차선 해안도로 주행(차선 이동·점프·터보·아슬아슬 콤보·연료) → 게임오버 → 공유 리더보드 제출까지 코드가 들어 있고, GitHub Actions 가 `cha-godot-debug.apk`(66 MB, arm64-v8a)를 만들어 **Release [v0.1.0-phase0](https://github.com/pyw31337/cha-godot/releases/tag/v0.1.0-phase0)** 에 첨부했습니다. 실기기 설치·플레이는 Phase 1 첫 항목입니다.
- **Godot 버전**: 4.4 (`barichello/godot-ci:4.4` 이미지와 짝). Mobile/Vulkan 렌더러, `arm64-v8a`, MSAA 3D 2x.

## 실행

1. Godot 4.4 에디터로 이 폴더의 `project.godot` 을 엽니다.
2. 첫 실행 시 에셋 임포트를 기다린 뒤 ▶(F5) — 메인 씬은 `scenes/title.tscn`.
3. 키보드: ←/→ 또는 A/D 차선 이동, ↑/W/Space 점프, ↓/S/Shift 터보, Esc/P 일시정지. 터치: 화면 좌하단 ◀ · 우하단 ▶/점프/터보.

### CLI 빌드(에디터 없이)

```bash
# 임포트 (에셋 .godot/imported 생성)
godot --headless --path . --import
# Android Debug APK (로컬에 Android SDK·디버그 키스토어 설정 필요)
godot --headless --path . --export-debug "Android Debug" build/cha-godot-debug.apk
```

### GitHub Actions 로 무료 APK 빌드

워크플로는 이미 `.github/workflows/build-android.yml` 에 들어 있고(사본 `docs/workflows/build-android.yml`),
main 푸시·태그(`v*`)·수동 실행마다 `barichello/godot-ci:4.4` 컨테이너에서 Android Debug APK 를 만들어
Actions 아티팩트(태그 푸시면 GitHub Release)에 붙입니다. 공개 저장소라 Actions 분은 무료입니다.
워크플로에는 `godot --headless --import` → 타이틀·주행 씬 headless 스모크 테스트(SCRIPT ERROR 검출) → `--export-debug` 순서가 들어갑니다.
Release 서명 APK 는 저장소 Secrets 에 `ANDROID_KEYSTORE_BASE64` · `ANDROID_KEYSTORE_USER` · `ANDROID_KEYSTORE_PASSWORD` 를 넣으면 자동으로 함께 빌드됩니다.

> Pickle 의 GitHub App 토큰에는 `workflows` 쓰기 권한이 없어 `.github/workflows/*.yml` 푸시가 거부됩니다(실제로 거부됨). 그래서 워크플로 변경은 GitHub 웹 업로드로 반영하며, 원본 사본을 `docs/workflows/build-android.yml` 에 둡니다.

## 폴더 구조

```
project.godot            Godot 4.4 · Mobile 렌더러 · autoload(SettingsStore, AudioBusManager)
export_presets.cfg       Android Debug / Release 프리셋 (arm64-v8a, 패키지 kr.pyw31337.chagodot)
scenes/                  title · race · hud · settings · leaderboard (.tscn, 각 스크립트를 단 루트)
scripts/
  core/                  difficulty · combo_atmosphere · race_world · settings_store · input_setup
  vehicle/               vehicle_controller(주행 물리) · vehicle_factory(Kenney GLB 로더)
  traffic/               traffic_spawner(차량 생성·판정·리사이클)
  physics/               tank_domino(Phase 2: 탱크 도미노 연쇄 비산)
  audio/                 audio_bus_manager(Master/BGM/SFX/Voice/Combo · 7단계 콤보 격양)
  fx/                    speed_fx(카메라 FOV·흔들림)
  net/                   leaderboard_client(cha-leaderboard Worker + 로컬 폴백)
  ui/                    title_screen · hud · settings_screen · leaderboard_screen · ui_theme
shaders/                 toon_rim_optional · neon_rail
assets/
  audio/combo (7)  audio/voice (9)      기존 웹 버전에서 제작한 보이스 그대로 이관
  models/kenney_car_kit (50 GLB)        차량(GV80=SUV Luxury) · 트럭 · 콘 · 박스
  models/kenney_racing_kit (112 GLB)    램프 · 가드레일 · 가로등 · 레이스카
  models/kenney_city_roads (95 GLB)     도로 타일 · 표지 · 신호등
  models/kenney_city_commercial (41)    빌딩 · 스카이스크래퍼
  models/kenney_city_suburban (40)      교외 주택 · 담장 · 가로수
  models/kenney_nature_kit (24)         야자수 · 바위 · 풀(선별)
  models/polyhaven/                     concrete_road_barrier · street_lamp_01 (1K glTF)
  textures/polyhaven/                   아스팔트 · 보도블록 · 해안 모래 · 콘크리트 (PBR 1K)
  hdri/                                 낮 · 노을 · 야경 HDRI (1K)
  ui/                                   앱 아이콘(192/512/adaptive 432)
docs/
  ARCHITECTURE.md  ROADMAP.md  ASSET_CATALOG.md  RENDERING.md
  workflows/build-android.yml
  licenses/                             Kenney 각 킷 License.txt 사본 + 출처 정리
```

## 게임 규칙 요약 (웹 v4 와 동일한 수치)

| 항목 | 값 |
|---|---|
| 차선 | 5차선, 차선 폭 2.45 m (`lane = -2..+2`) |
| 속도 | 시작 24 m/s → 크루즈 `min(58, 34 + 거리×0.0075)` m/s, 터보·탱크·스포츠 배수 |
| 연료 | 100 에서 시작, `Δt × (1.15 + 속도×0.026) × burn × 난이도 fuel_burn` 만큼 소모, 0 이면 도착 |
| 점프 | 중력 27, 점프 속도 10.4 (램프는 1.45배) |
| 아슬아슬 | `hit = 2.45 × (트럭 0.62 / 일반 0.48)`, `close = hit + 2.45×0.95×graze_width` |
| 콤보 | 콤보 유지 시간은 난이도 `combo_time`(쉬움 3.6 ~ 지옥 1.25초), 1→7단계 외침(pitch 1.0→1.25) |
| 콤보 단계 | `stage = min(7, combo)` — 0 맑은 해안 → 3 노을 → 6+ 제로의 영역(어둠 집중·네온 레일) |
| 난이도 | 쉬움(×0.8) / 보통(×1.0) / 어려움(×1.3) / 지옥(×1.7) 점수 배수로 기록 보정 |
| 리더보드 | `GET/POST https://cha-leaderboard.pyw213.workers.dev/scores` (Cloudflare Worker + D1), 오프라인은 `user://chacha_leaderboard.json` |

## 라이선스

- 코드: MIT (`LICENSE`).
- 에셋: 전부 **CC0 1.0**. Kenney(www.kenney.nl) · Poly Haven(polyhaven.com) · Quaternius(quaternius.com) · ambientCG(ambientcg.com). 출처와 검증 내역은 `docs/ASSET_CATALOG.md`, 라이선스 원문은 `docs/licenses/`.
- 보이스 16개(`assets/audio/`): 이 프로젝트를 위해 기존 웹 버전에서 합성·제작한 파일 그대로입니다.

## 문서

- [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) — 씬 구조, 시스템, 물리, 성능 예산
- [docs/ROADMAP.md](docs/ROADMAP.md) — Phase 1~4 계획과 현재 진행
- [docs/ASSET_CATALOG.md](docs/ASSET_CATALOG.md) — 실측 CC0 에셋 카탈로그(라이선스·폴리곤·URL)
- [docs/RENDERING.md](docs/RENDERING.md) — PBR·림라이트·안개·HDRI·페이드/리사이클 렌더링 방침
- [docs/workflows/build-android.yml](docs/workflows/build-android.yml) — 무료 Android APK CI 워크플로
