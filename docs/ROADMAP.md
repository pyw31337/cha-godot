# 로드맵 — 박서준 차차차 Godot 4 Android

## v0.2.0 — 고폴리 PBR + 커스텀 UI 전면 교체 (2026-12-25, Phase 1 코어)

- ✅ **Kenney 로우폴리 전면 폐기** — `assets/models/kenney_*` 6킷(362 GLB) + colormap + Poly Haven glTF 2종 삭제
- ✅ **고폴리 CC0 PBR 차량** — 주인공 화이트 SUV `tevy/suv.glb` **44,388 tris**(분리 휠 4 + 스티어링), 펄 화이트 클리어코트(metallic 0.35 · roughness 0.14 · clearcoat 1.0), 틴트 유리, 두 줄 LED 헤드/리어램프 8스트립 + 헤드램프 스팟 2
- ✅ **고폴리 트래픽 6종** — 해치백 10,484 · 왜건 10,297 · 택시 13,844 · 배달밴 12,018 · 경찰차 15,399 · 픽업 11,622 (모두 tevy CC0, LOD1, 분리 휠 회전)
- ✅ **고폴리 환경** — W빔 가드레일(440 tris × 140 MultiMesh) · 가로등 12m(968×12) · 오피스 타워(근경 18,696 / 원경 1,212) · 한국 아파트 타워(1,928) · 아파트 블록 · 네온 노래방 · LED 세로간판 · 빌보드 · 등대 · 인명구조대 · 파라솔 · 야자수 12그루(mint.gg CC0 경량 7,572) · 절차 바다 셰이더
- ✅ **가드레일 회전 버그 수정** — 90° 수직으로 꽂히던 Kenney rail 제거. tevy guardrail-section 을 yaw ±90° 로 도로 진행 방향(-Z)과 평행하게, 도로 외측 ±7.695m 에 빈틈없이. `verify_guardrails()` 로 140섹션 전수 검증(AABB 0.281×0.901×4.32m, 교통면이 도로 중심을 향함 dot=1.0)
- ✅ **ACES Filmic + Glow/Bloom + HDRI 스카이 반사** — 노출 1.0, 글로우 0.55→1.35, 발광 창문/간판/램프, 과노출 화이트아웃 제거(안개 0.0011)
- ✅ **커스텀 UI 11종 + 생성 필/패널 4종** — 기본 흰 버튼 100% 교체. 좌(터보 위 / ◀ 아래) · 우(점프 위 / ▶ 아래) 아이콘 버튼, 기울어진 km/h 속도계, 12칸 세그먼트 연료 게이지, 코인 점수
- ✅ **타이틀 3D 쇼케이스** — 화이트 SUV 가 노을 해안도로를 질주하는 실시간 카메라 + 로고·난이도·`달려라!`·최고 기록만. 개발 문구 0개
- ✅ **한글 폰트 내장** — Jua(제목) · 나눔고딕 Bold/Regular(OFL) — Android 시스템 폴백 제거
- ✅ **BGM 2곡 통합** — `bgm-race.mp3` · `bgm-fever.mp3` 루프 + 피버 전환 크로스페이드 1.0s, 보이스 16종 유지
- ✅ **Release `v0.2.0-highpoly-pbr`** — GitHub Actions APK 빌드(아래 릴리스 링크)

### 남은 것 (Phase 1 후반)

- 실기기(Fold2·Tab S7) 설치·첫 실행 체크, 60 fps 실측, 실기기 렌더 스크린샷
- 탱크/스포츠카 변신·대포·도미노 연결(Phase 2), 리더보드 오프라인 큐, 고급 효과음 뱅크


기준: 기존 웹 게임(`pyw31337/cha` v4)과 같은 규칙·수치·감각을 Android 네이티브 APK 로 옮긴다.
표기: ✅ 완료 · 🟡 골격/일부 · ⬜ 예정

## Phase 0 — 프로젝트 골격·에셋 검증 (2026-12-25, 이번 작업)

- ✅ Godot 4.4 프로젝트(`project.godot`, Mobile/Vulkan, arm64-v8a, MSAA 3D 2x, 센서 가로, 30/60/120 FPS)
- ✅ Android Debug/Release export 프리셋 + 앱 아이콘(192/512/adaptive 432)
- ✅ 씬 5종(타이틀·주행·HUD·설정·리더보드) + 스크립트 17개 정적 파싱 통과(gdtoolkit 4.8 `gdparse`·`gdlint`)
- ✅ CC0 에셋 실측 카탈로그(`docs/ASSET_CATALOG.md`) + 대표 에셋 37 MB 반영
- ✅ 보이스 16개 이관 (`assets/audio/combo` 7 · `assets/audio/voice` 9)
- ✅ 리더보드 클라이언트(라이브 `cha-leaderboard.pyw213.workers.dev` + 로컬 JSON 폴백)
- ✅ 난이도 4종·7단계 콤보 외침·콤보 분위기(0→7)·PBR 도로/HDRI 3밴드·트래픽 풀링·아슬아슬 판정·점프/터보/램프
- ✅ Android CI 워크플로 원본 `docs/workflows/build-android.yml`
- ✅ **첫 APK 빌드 성공**(2026-12-25, Actions run `51665721220`): `cha-godot-debug.apk` 66 MB(arm64-v8a) · Release [`v0.1.0-phase0`](https://github.com/pyw31337/cha-godot/releases/tag/v0.1.0-phase0) 첨부 · headless 스모크 테스트로 타이틀·주행 씬 로드 무오류 확인

### Phase 1 — 핵심 주행·GV80급 PBR·도로/환경·보이스·리더보드 첫 APK

목표: **손에 쥐고 달릴 수 있는 첫 APK**. Phase 0 골격을 실기기에서 검증·연마한다.

1. **실기기 설치 · 첫 실행 검증** (CI 빌드는 Phase 0 에서 완료)
   - 다운로드한 `cha-godot-debug.apk` 를 Fold2·Tab S7 에 설치(`adb install -r`) 또는 Releases 에서 받기.
   - 첫 실행 체크: 타이틀 한글 표시 · 레이아웃 5:4/16:10/20:9 · 차량 진행 방향 · HDRI 로드 · 트래픽 판정 · 리더보드 GET/POST · 소리.
2. **GV80급 PBR 모델**
   - Kenney `suv-luxury` 를 베이스로 바퀴(wheel-racing) 분리·회전, 두 줄 테일램프·제네시스 엠블럼·듀얼 머플러·5스포크 휠 디테일(기존 웹 v2 사진 5장 기반 모델링 사양 이식).
   - PBR: `toon_rim_optional.gdshader` 또는 StandardMaterial3D + Poly Haven PBR(금속·글래스) + 림라이트. 차체 페인트 클리어코트(4.4 `clearcoat_enabled`).
3. **도로·환경 연출**
   - 노을·야경 HDRI 밴드 전환 확인(Stage 3 / 6), 안개 밀도·글로우·그레이딩 튜닝.
   - 빌딩·야자수·가드레일 배치 다양화(도로 타일 Kenney city-kit-roads 로 경사·커브 변형), 중앙분리대·터널 후보.
   - 원거리 페이드: 생성(-170 m, 안개 밖) / 리사이클(+18 m, 카메라 뒤) 확인, 필요 시 스케일·알파 페이드.
   - 성능: MultiMesh 로 rail/palm/building 인스턴싱(드로우 콜 120 → 60 목표), 히어로 PBR 방벽은 저폴리 대체 또는 1개 유지 결정.
4. **사운드**
   - CC0 BGM 루프 1~2곡(BGM 버스), 효과음 뱅크(차선 변경·점프·충돌·램프·터보·게임오버) — `AudioBusManager.play_sfx_stream`.
   - 7단계 콤보 외침의 presence·echo 상승(버스 이펙트 4개 등록, `COMBO_GRADE_SPEC` 값 적용). 응원 9초 쿨다운 실기기 확인.
5. **리더보드·난이도 마감**
   - 타이틀·게임오버에 공유 순위 표시, 오프라인 제출 → 다음 온라인 시 재전송 큐(로컬 `pending` 플래그).
   - 난이도별 1회 주행 밸런스 테스트(쉬움/보통/어려움/지옥 점수 배수).
6. **한글 폰트**
   - OFL 한글 폰트(예: Noto Sans KR) 번들 또는 시스템 폴백 검증. 굵은 타이틀용 라운드 폰트 후보.

**Phase 1 완료 기준**: 세 기기 중 2대 이상에서 60 fps 유지, 첫 주행→게임오버→리더보드 왕복 성공, APK 가 GitHub Release 에 첨부됨.

---

## Phase 2 — 탱크·스포츠카 변신·도미노 물리·제로의 영역·매드맥스 피버 HUD

1. **변신 아이템**: 탱크(Quaternius Animated Tanks Pack 4종 CC0 또는 Kenney `tractor-shovel` 개작) · 스포츠카(`race-future`/Quaternius 스포츠카) 픽업 — `VehicleController.tank_time/sport_time` 훅에 연결, 속도·연료 배수는 웹 수치 그대로(탱크 1.22배·연료 0.62, 스포츠 `min(86, cruise×1.55)`).
2. **탱크 대포·도미노 비산**: `physics/tank_domino.gd` 를 실제 트래픽에 연결 — 탱크로 앞차 충돌 시 `TankDomino.smash()` → RigidBody3D 앞차들이 연쇄 비산, `domino_toppled` 점수(150/대) 반영. Jolt 튜닝(질량·마찰·임펄스).
3. **제로의 영역(DJMAX풍)**:
   - 좌우 네온 피버 레일: 3D 레일(이미 연결) + HUD 스크롤 워터마크 `FEVER ×N   COMBO ×N   울트라차!` (`Difficulty.stage_rail_text`), `shaders/neon_rail.gdshader` 적용.
   - Stage 4+ 가장자리 비네트, Stage 5+ 매드맥스 강철 스파이크 프레임, Stage 6+ 화이트 코어.
4. **피버 시스템**: `fever` 중 점수 ×2.5, 피버 게이지·`fever_arm = combo + 2` (이미 스켈레톤 있음 — 시각 피드백·BGM 전환·이펙트 추가).
5. **충돌 이펙트**: 파편(debris-* 14종)·스파크·화염(Stage 3+), 카메라 펀치, 히트스톱(0.02~0.03초).
6. **점프대·공중 묘기**: `roadRamp` 다양화, `BARREL ROLL!` 등 공중 콜아웃.

**완료 기준**: 탱크 돌진으로 5대 이상 연쇄 비산, 콤보 6 이상에서 제로의 영역 전환 시 60 fps 유지.

---

## Phase 3 — 난이도·미션·차고/튜닝·업데이트

1. **미션·업적**: 일일/누적 미션(아슬아슬 N회·탱크 비산 N대·무충돌 거리), 보상(골드).
2. **차고/튜닝**: 골드로 차체 색·휠·스포일러·데칼(오리지널 디자인만), 차량은 GV80 이벤트 변신 구조 유지.
3. **업데이트·배포**: Release 서명 키스토어(Secrets), 버전 코드 증가, GitHub Release APK 자동 첨부, 앱 내 "새 버전" 안내.
4. **세로/가로 정책 확정**: 접힘 모드·태블릿 회전 시 UI 재배치(portrait 레이아웃 또는 가로 잠금).
5. **접근성**: 색약 모드(네온 대비), 큰 버튼 스케일, 일시정지 자동(앱 백그라운드 시 `NOTIFICATION_APPLICATION_PAUSED`).

---

## Phase 4 — 스토리지·성능 폴리싱

1. **저장**: 기록·골드·설정 통합 저장(`user://chacha_save.cfg`), Android 백업 규칙 검토, 리더보드 오프라인 큐 재전송.
2. **성능 계측·최적화**: 실기기 `gfxinfo`·Godot 모니터로 드로우 콜 ≤120, 트라이앵글 ≤250k, VRAM ≤100 MB 달성, ASTC 확인, LOD·오클루전·셰이더 배리언트 정리.
3. **120Hz 지원**: 120 FPS 옵션에서 발열·배터리 측정, 적응형(배터리 세이버 시 60).
4. **출시 준비**: 스토어 아이콘·스크린샷·설명, 개인정보 처리방침(네트워크는 리더보드만), 오프라인 완전 동작 확인.

---

## 기존 웹 버전과의 관계

- `pyw31337/cha` 는 별도 진행(v4 PR) 중이며 이 프로젝트는 그것을 **수정하지 않는다**. 규칙·수치·보이스만 이식한다.
- 웹 버전의 후속 기능은 이 로드맵과 별개로 병렬 진행되며, 두 버전은 같은 `cha-leaderboard` D1 테이블을 공유한다(점수 배수·난이도 값이 같아 기록 비교가 성립).
