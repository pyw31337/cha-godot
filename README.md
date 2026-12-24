# 박서준 차차차 — Godot 4 Android 네이티브

아들 박서준을 위한 3D 해안도로 레이싱 게임 **「박서준 차차차」 차세대 버전**의 Godot 4 · Android APK 네이티브 프로젝트입니다.
기존 웹 버전(`pyw31337/cha`)은 건드리지 않고, 그 게임의 규칙·수치·보이스를 Godot 4 로 옮겨 와 안드로이드에서 바로 달릴 수 있는 APK 를 만드는 것이 목표입니다.

- **비용 $0**: Godot 4(MIT) + CC0 에셋(tevy.dev · Poly Haven · mint.gg) + OFL 폰트만 사용합니다. 상용 게임·타사 저작권 리소스는 복제하지 않습니다.
- **대상 기기**: Galaxy Z Fold 2(펼침 ≈5:4 · 접힘 ≈20:9) / Galaxy Tab S7(16:10) / 일반 안드로이드 폰(20:9).
- **현재 상태**: **v0.2.0 고폴리 PBR + 커스텀 UI 전면 교체**(2026-12-25) — Release [v0.2.0-highpoly-pbr](https://github.com/pyw31337/cha-godot/releases/tag/v0.2.0-highpoly-pbr).
  - Kenney 로우폴리 전면 폐기 → tevy.dev CC0 고폴리 PBR 차량·도로·도시·해안 + 절차 바다 셰이더.
  - 주인공 화이트 SUV(44,388 tris, 펄 화이트 클리어코트, 두 줄 LED 헤드/리어램프) + 트래픽 6종(10.3k~15.4k tris).
  - 가드레일 회전 버그 수정(도로 방향 평행·외측 ±7.695m·140섹션 검증).
  - ACES Filmic + 노출 1.0 + Glow/Bloom + HDRI 스카이 반사 + HDRI 3밴드(낮→노을→야경).
  - 타이틀: 실시간 3D 쇼케이스(노을 해안도로 질주) + 로고·난이도·`달려라!`·최고 기록만(개발 문구 0).
  - 커스텀 UI 11종 + 생성 필/패널 4종, 내장 한글 폰트(Jua·나눔고딕), BGM 2곡 루프 + 피버 크로스페이드, 보이스 16종 유지.
- **Godot 버전**: 4.4 (`barichello/godot-ci:4.4` 이미지와 짝). Mobile/Vulkan 렌더러, `arm64-v8a`, MSAA 3D 2x.

## 실행

1. Godot 4.4 에디터로 이 폴더의 `project.godot` 을 엽니다.
2. 첫 실행 시 에셋 임포트를 기다린 뒤 ▶(F5) — 메인 씬은 `scenes/title.tscn`.
3. 키보드: ←/→ 또는 A/D 차선 이동, ↑/W/Space 점프, ↓/S/Shift 터보, Esc/P 일시정지. 터치: 좌하단 터보·◀, 우하단 점프·▶.

### CLI 검증·빌드(에디터 없이)

```bash
godot --headless --path . --import                       # 임포트
godot --headless --path . --quit-after 90                 # 타이틀 스모크
godot --headless --path . res://scenes/race.tscn --quit-after 240   # 주행 스모크
godot --headless --path . --script res://tools/verify_v020.gd       # 수치 검수 → docs/verification-v0.2.0.json
godot --headless --path . --export-debug "Android Debug" build/cha-godot-debug.apk
```

`tools/screenshot_runner.gd` 로 헤드리스 Wayland(cage headless + Mesa llvmpipe)에서 렌더 스크린샷을 캡처할 수 있습니다
(`godot --rendering-method gl_compatibility --rendering-driver opengl3 --script res://tools/screenshot_runner.gd -- res://scenes/title.tscn out.png 2.2`).

### GitHub Actions 로 무료 APK 빌드

워크플로는 `.github/workflows/build-android.yml` 에 들어 있고, main 푸시·태그(`v*`)·수동 실행마다
`barichello/godot-ci:4.4` 컨테이너에서 `--import` → 타이틀·주행 headless 스모크(SCRIPT ERROR 검출) → Android Debug APK 빌드 →
아티팩트 업로드(태그 푸시면 GitHub Release 첨부)를 수행합니다.
Release 서명 APK 는 Secrets `ANDROID_KEYSTORE_BASE64` · `ANDROID_KEYSTORE_USER` · `ANDROID_KEYSTORE_PASSWORD` 로 추가 빌드됩니다.

## 폴더 구조

```
project.godot            Godot 4.4 (0.2.0) · Mobile 렌더러 · autoload(SettingsStore, AudioBusManager)
export_presets.cfg       Android Debug / Release (arm64-v8a, kr.pyw31337.chagodot, docs/*·tools/* 제외)
scenes/                  title(Node3D) · race · hud · settings · leaderboard
scripts/
  core/                  difficulty · combo_atmosphere · race_world · race_stage · settings_store · input_setup
  vehicle/               vehicle_controller(주행 물리·바퀴 회전) · vehicle_factory(tevy GLB·재질·LED)
  traffic/               traffic_spawner(차량 6종·판정·리사이클·절차 램프)
  physics/               tank_domino(Phase 2 스캐폴드)
  audio/                 audio_bus_manager(Master/BGM/SFX/Voice/Combo · BGM 2트랙 크로스페이드)
  fx/                    speed_fx(카메라 FOV·흔들림)
  net/                   leaderboard_client(cha-leaderboard Worker + 로컬 폴백)
  ui/                    title_screen(3D 쇼케이스) · hud · settings_screen · leaderboard_screen · ui_theme
shaders/                 ocean · ramp_chevron · neon_rail · toon_rim_optional
tools/                   verify_v020.gd · screenshot_runner.gd (export 제외)
assets/
  models/tevy/           고폴리 CC0 GLB 21종 (차량 7 · 도로/도시/해안 12 · 야자수 2)
  textures/polyhaven/    1K PBR(asphalt_02·precast_stone_paving·coast_sand_01·concrete_floor_worn_001)
  hdri/                  낮·노을·야경 HDRI 1K
  ui/                    커스텀 UI 11종 + 생성 필/패널 4종 + 앱 아이콘
  fonts/                 Jua-Regular · NanumGothic-Bold/Regular (OFL)
  audio/bgm/             bgm-race.mp3 · bgm-fever.mp3
  audio/voice/ (9)  audio/combo/ (7)   보이스 16종
docs/                    ARCHITECTURE · RENDERING · ASSET_CATALOG · ROADMAP · verification-v0.2.0.json · licenses/
```

자세한 내용: `docs/ARCHITECTURE.md`, `docs/RENDERING.md`, `docs/ASSET_CATALOG.md`, `docs/ROADMAP.md`, `docs/licenses/README.md`.
