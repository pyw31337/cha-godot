# 구조 — 박서준 차차차 v1.0 파이널 (백지 전면 리빌드)

## 한 줄 요약
Godot 4.4 · Mobile(Vulkan) · 단일 씬 `scenes/app.tscn`(App) 이 **타이틀(TitleScreen)** 과 **주행(RaceScreen)** 을 오가며,
게임 규칙은 **SimCore**(순수 로직) 하나가 담당하고 렌더·입력·사운드가 이를 구독한다. 밸런스 시뮬레이터도 같은 SimCore 를 돌린다.

```
app.tscn (App)
 ├─ TitleScreen (Node3D)  ── WorldBuilder · GV80 쇼케이스 · CanvasLayer UI · OverlayLayer(설정/리더보드)
 └─ RaceScreen  (Node3D)  ── WorldBuilder · GV80/탱크/스포츠카 · Camera3D · SimCore · LeaderboardClient · HUD CanvasLayer
autoload: SettingsStore (settings.cfg · records.json) / AudioBusManager (BGM·SFX·보이스·볼륨)
```

## 파일 지도
| 경로 | 역할 |
|---|---|
| `scripts/app.gd` | 화면 전환, 세로/가로 논리 해상도 적응(가로 1280 · 세로 720 기준 `content_scale_size`) |
| `scripts/core/road.gd` | 도로 곡선 수학 `curve_x(s)`·`lift(s)`·`yaw(s)` — 모든 오브젝트를 로드 스페이스(s, x)로 배치 |
| `scripts/core/difficulty.gd` | 난이도 4프리셋 + 콤보 단계·이름·색 + `TUNING`(밸런스 단일 진실 원천) |
| `scripts/core/settings_store.gd` | 볼륨 4종·난이도·흔들림·기록(최고 점수/거리/콤보) 저장 |
| `scripts/core/mesh_kit.gd` | SurfaceTool 절차 메쉬 키트 (tri/quad/box/sphere/lathe/disc/tube/cylinder, 와인딩 자동 보정) |
| `scripts/core/mats.gd` | 머티리얼 캐시(toon·outline·building·road·ocean·neon·halo·spark·ramp·grille) |
| `scripts/game/sim_core.gd` | **게임 규칙 엔진** — 속도·연료·차선·점프·콤보/피버·탱크/스포츠·대포·램프/묘기·충돌·스폰. 이벤트 배열 반환 |
| `scripts/world/world_builder.gd` | 하늘(sky shader)·숲/바다/모래·도로 타일 12장(9서피스)·가드레일·건물/야자수/구름/산 MultiMesh 풀·분위기(mood) 전환 |
| `scripts/vehicle/gv80_builder.gd` | **화이트 제네시스 GV80** 절차 로프트(22 스테이션 × 34점 링) + 유리/크롬/램프/그릴/머플러/휠/레터링 |
| `scripts/vehicle/traffic_factory.gd` | 트래픽 5종(세단·경찰·밴·트럭·버스) · 탱크 · 스포츠카 · 코인/연료캔/픽업 · 램프 2종 |
| `scripts/race/race_screen.gd` | 봇/입력(터치 버튼·스와이프·키보드), 동적 카메라, HUD, 스파크/팝업/속도선, 이벤트→사운드, 일시정지·결과·리더보드 |
| `scripts/title/title_screen.gd` | 실시간 3D 쇼케이스(궤도 카메라) + 로고·난이도 카드·달려라!·최고 기록 |
| `scripts/ui/ui_kit.gd`, `overlays.gd` | 카툰 UI 팩토리(글래스 패널·글로시 버튼) · 설정/리더보드 오버레이 · 세이프에어리어 |
| `scripts/audio/audio_manager.gd` | BGM 2트랙(race↔fever 0.6~0.8s 크로스페이드), SFX 19종 풀, 보이스/콤보 보이스, 볼륨 |
| `scripts/net/leaderboard_client.gd` | `cha-leaderboard.pyw213.workers.dev` GET/POST + 오프라인 로컬 병합 |
| `shaders/*.gdshader` | toon(3~4단 셀+스페큘러 밴드) · outline(인버티드 헐) · building · road · ocean · sky · neon · halo · spark · ramp · grille |
| `tools/*` | screenshot_runner(3해상도 42장) · verify_v1 · perf_probe · smoke · balance_sim · gen_sfx.py |

## 게임 규칙 핵심 수치 (`SimCore` · `Difficulty.TUNING`)
- 속도: `cruise = min(56, 26 + distance*0.0095)` m/s, 터보 ×1.22(3.2s), 피버 ×1.14, 스포츠카 ×1.5(3.5s), 탱크 ×1.16(5s), 충돌 시 ×0.16~0.18 + 0.5s 스턴
- 연료: `(1.0 + speed*0.022) × burn × difficulty.fuel_burn` %/s · 체크포인트 420m(+10%) · 연료캔(+15%) · 충돌 피해 `(15/17/24) × crash_fuel × 0.6`
- 콤보: **근접 추월만** 적립(무적 변신·터보·묘기 중 미적립). 유지시간 `comboTime × [1, 0.68, 0.45, 0.29]`, 최소 0.45s. 판정 폭 `LANE_W × 0.95 × graze_width × [0.95, 0.88, 0.80, 0.72]`
- 단계: 1~7 차차차→하이퍼차, 8~9 오메가차, 10~14 인피니티차, 15+ 갓차. 7 도달 시 피버(6초·한 스트릭 1회·점수 ×2·BGM/월드 전환)
- 탱크: 5초 · 종료 후 쿨다운 45초 **그리고** 1000m · 민 차/대포 도미노는 점수만(콤보 미적립). 스포츠카: 3.5초 · 쿨다운 20초·450m
- 점프대 2종(플랫/롤) · 공중 묘기 3종(배럴롤·플랫스핀·코크스크류) +400
- 점수: `(distance*18 + points) × difficulty.score_mult`, 콤보 배수 ≤×8, 피버 ×2 총 ≤×10

## 검증 파이프라인 (CI 포함)
1. `tools/smoke.tscn` — 타이틀 → 주행 14초 → 게임오버 → 결과 → 재시작 → 타이틀 (헤드리스)
2. `tools/verify_v1.tscn` — GV80 구성/치수, 트라이 예산, 조명 1개, 3해상도 UI 넘침, 밸런스 통과 → `docs/verification-v1.json`
3. `tools/balance_sim.gd` — 150판(보통) + 난이도별 60판 → `docs/balance-v1.json`
4. `tools/screenshot_runner.tscn` — 3해상도 × 14컷 = 42장 (타이틀·설정·리더보드·주행·콤보·피버·결과·탱크·묘기·일시정지·GV80 근접 4컷)
5. `tools/perf_probe.tscn` — 실렌더 프리미티브/드로우콜 → `docs/perf-v1.json`
