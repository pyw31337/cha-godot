# 박서준 차차차 — Godot 4 Android 네이티브 (v1.0 파이널 · 백지 전면 리빌드)

아들 박서준을 위한 3D 카툰 해안도로 레이싱 **「박서준 차차차」** 의 Godot 4 · Android APK 네이티브 **v1.0 파이널** 버전입니다.
v0.2.0(고폴리 PBR)을 전면 폐기하고 **밝고 쨍한 OG급 카툰 셀셰이딩 3D 아케이드**로 백지부터 다시 만들었습니다.

- **100% 오리지널 코드·절차적 3D 메쉬** — 상용 게임·타사 리소스 복제 없음. 사운드 SFX 19종도 `tools/gen_sfx.py`(numpy 합성)로 직접 생성.
- **비용 $0** — Godot 4.4(MIT) · OFL 폰트(Jua·나눔고딕) · 자체 생성 SFX + 기존 제공 BGM 2곡·보이스 16종·UI 11종.
- **대상 기기**: Galaxy Z Fold2(접힘 25:9 · 펼침 ~5:4) / Galaxy Tab S7(16:10) / 일반 안드로이드 폰(20:9).
  세로(논리 폭 720)와 가로(논리 폭 1280) 모두에서 UI 가 세이프에어리어 안에 들어오도록 앵커·마진으로 구성했습니다.
- **성능 예산**: DirectionalLight **1개**(그림자 포함) + 하늘/앰비언트, OmniLight 0개, **프레임당 프리미티브 76~80k**(그림자·외곽선 패스·UI 포함 실측, 1280×800), 드로우콜 ~290.
- **하드 밸런스**: `tools/balance_sim.gd` 150판(보통·평균 유저 봇 50판 × 3봇) — 평균 최고콤보 4.44 · 7콤보 14% · 100콤보+ 0% · 연료 80%+ 사망 0% → 전 항목 통과(`docs/balance-v1.json`).

## 실행

1. Godot 4.4 에디터로 이 폴더의 `project.godot` 을 엽니다 (첫 실행 시 임포트 대기).
2. ▶(F5) — 메인 씬 `scenes/app.tscn` (타이틀 → 주행).
3. 조작
   - 터치: 좌하단 **터보(위)·◀(아래)**, 우하단 **점프(위)·▶(아래)** + 스와이프(←→ 차로, ↑ 점프, ↓ 터보)
   - 키보드: ←/→ 또는 A/D 차로 · ↑/W/Space 점프 · ↓/S/Shift 터보 · Esc/P 일시정지

### CLI 검증·빌드

```bash
godot --headless --path . --import
godot --headless --path . --quit-after 120                          # 타이틀 스모크
godot --headless --path . res://tools/smoke.tscn                    # 타이틀→주행→게임오버→재시작 흐름 스모크
godot --headless --path . res://tools/verify_v1.tscn                # 구조 검수 → docs/verification-v1.json
godot --headless --path . --script res://tools/test_jump_collision.gd   # 점프·점프대 3D 충돌 판정 검증 → docs/jump-collision-test.json
godot --headless --path . --script res://tools/balance_sim.gd -- res://docs/balance-v1.json   # 150판 밸런스 시뮬
godot --path . --rendering-method gl_compatibility --rendering-driver opengl3 res://tools/screenshot_runner.tscn -- <out_dir> full   # 3해상도 스크린샷
godot --path . --rendering-method gl_compatibility --rendering-driver opengl3 res://tools/perf_probe.tscn   # 실렌더 프리미티브/드로우콜 실측
godot --headless --path . --export-debug "Android Debug" build/cha-godot-debug.apk
```

## 게임 규칙 요약 (v1.0)

| 요소 | 내용 |
|---|---|
| 도로 | 5차선 · 완만한 S커브 해안도로 · 4단계 난이도(쉬움/보통/어려움/지옥) |
| 차량 | 화이트 제니시스 GV80(절차적 로프트 차체 · 크레스트 그릴 · 쿼드 램프 · 랩어라운드 두 줄 테일램프 · GENESIS 레터링 · 듀얼 5각 머플러 · 5스포크 휠) |
| 콤보 | 근접 추월(아슬아슬)만 콤보 적립 → 차차차→기똥차→기가차→슈퍼차→메가차→울트라차→하이퍼차→오메가차(8~9)→인피니티차(10~14)→갓차(15+) |
| 콤보 게이트 | 콤보가 오를수록 유지 시간·근접 판정 폭이 좁아진다(3~4·5~6·7+ 구간) |
| 피버 | 콤보 7(하이퍼차) 또는 게이지 100 → 6초 피버(점수 ×2 · BGM 크로스페이드 · 제로의 영역 네온 전환, 한 스트릭 1회) |
| 충돌 | 내 차는 절대 구르지 않음(roll=0) · 급감속 · 카메라 쉐이크 · 콤보 0 `콤보 브레이크!` · 앞차만 공중 회전 비산 · 연료 피해 · 차종별 실측 3D 히트박스 + 지붕 높이 Y축 판정(공중 통과 / 지붕 착지 스매시 / 정면 추돌 / 옆 스침 분리) |
| 아이템 | 탱크 변신(5초 · 쿨다운 45초 그리고 1000m · 민 차는 콤보 미적립 · 대포 자동 발사 + 도미노 비산), 스포츠카 변신(3.5초 · 쿨다운 20초) |
| 점프대 | 3D 램프 2종(플랫 · 배럴롤) + 공중 묘기(배럴롤/플랫스핀/코크스크류 +400) · 지붕 위 공중 통과 보너스 `에어 패스!`(램프)/`점프 오버!`(점프) +200 (콤보 미적립) |
| 연료 | 속도에 비례해 소모 · 체크포인트 420m(+10%) · 연료 캔(+15%) · 0 이 되면 종료 |
| 리더보드 | Cloudflare Worker `https://cha-leaderboard.pyw213.workers.dev` (GET/POST `/scores`) + 오프라인 로컬 기록 |
| 설정 | 마스터/BGM/SFX/보이스 개별 볼륨 · 화면 흔들림 · 난이도 (user://settings.cfg) |

## 폴더 구조

```
project.godot            Godot 4.4 · Mobile(Vulkan) 렌더러 · autoload(SettingsStore, AudioBusManager)
export_presets.cfg       Android Debug/Release (arm64-v8a · kr.pyw31337.chagodot · v1.0.0 · docs/*,tools/* 제외)
scenes/app.tscn          메인 씬 (App: 타이틀 ↔ 주행)
scripts/
  app.gd                 화면 전환 + 세로/가로 논리 해상도(720/1280) 적응
  core/                  road(도로 곡선 수학) · difficulty(4단계·콤보·밸런스 상수) · settings_store · mats · mesh_kit
  game/sim_core.gd       게임 규칙 단일 엔진 (실플레이·밸런스 시뮬 공용)
  world/world_builder.gd 밝은 카툰 월드(하늘·바다·모래·도로 타일·가드레일·건물·야자수·구름·산·네온 레일)
  vehicle/               gv80_builder(주인공) · traffic_factory(트래픽 5종·탱크·스포츠카·아이템·램프)
  race/race_screen.gd    주행 화면(카메라·HUD·이펙트·이벤트·일시정지·결과)
  title/title_screen.gd  타이틀 3D 쇼케이스 + 난이도/달려라
  ui/                    ui_kit(폰트·버튼·패널) · overlays(설정·리더보드)
  audio/audio_manager.gd BGM 2트랙 크로스페이드 · SFX 풀 · 보이스/콤보 보이스 · 볼륨
  net/leaderboard_client.gd
shaders/                 toon · outline · building · road · ocean · sky · neon · halo · spark · ramp · grille
tools/                   screenshot_runner · verify_v1 · perf_probe · smoke · balance_sim · gen_sfx.py (export 제외)
assets/                  audio(bgm·voice·combo·sfx) · fonts(Jua·나눔고딕) · ui(커스텀 11종 + 앱 아이콘)
docs/                    ARCHITECTURE · RENDERING · BALANCE · verification-v1.json · perf-v1.json · balance-v1.json · licenses/
```

자세한 내용: `docs/ARCHITECTURE.md`, `docs/RENDERING.md`, `docs/BALANCE.md`, `docs/licenses/README.md`.
