# 무료 CC0 에셋 카탈로그 (실측 · 2026-12-25)

모든 항목은 **라이선스 페이지 원문 · 배포 페이지 · 다운로드 응답**을 직접 확인한 값이다.
폴리곤 수는 내려받은 GLB/glTF 의 `accessors` 를 파싱해 센 실제 트라이앵글 수(GLB 는 임베드·외부 텍스처 무관), 용량은 내려받은 파일의 실제 바이트다.

- 라이선스 방침: **CC0 1.0(퍼블릭 도메인)만 채택**한다. CC-BY·상용 한정·재배포 금지 리소스는 쓰지 않는다.
- 저장소에 실제로 넣은 파일: `assets/` (아래 **저장소 반영** 열 ✅). 나머지는 Phase 1~3 에서 필요할 때 받는다.
- 라이선스 원문 사본: `docs/licenses/` (Kenney 각 킷 `License.txt`).
- Kenney Kit 다운로드 경로: `https://kenney.nl/assets/<slug>` → 페이지의 `data-download-id` → `GET https://kenney.nl/download-link/<hex>` 가 주는 만료 URL(24시간). 자동 스크립트로 그 시점에 다시 받을 수 있다.

---

## 1. 차량 · 도로 · 환경 3D 모델

### 1.1 Kenney Car Kit 3.1 — ✅ 저장소 반영 (`assets/models/kenney_car_kit/`)

- 출처: <https://kenney.nl/assets/car-kit> · 라이선스: **CC0 1.0**(License.txt: "License: (Creative Commons Zero, CC0)") · 생성일 2026-04-02
- 구성: **50 GLB**(+FBX·OBJ), GLB 합계 5.5 MB · 50모델 합계 **65,235 tris** · 텍스처 1장 `Textures/colormap.png`(512×512, GLB 가 상대경로로 참조 → 함께 복사해야 함)
- 다운로드 zip 실측 4,814,237 B

| 모델 | 용도 | tris | 크기(KB) |
|---|---|---:|---:|
| **suv-luxury** | **아빠 차 화이트 GV80 대표 모델**(Phase 1 에서 GV80 디테일로 개작) | 2,086 | 172 |
| suv | SUV 트래픽 | 2,474 | 203 |
| sedan / sedan-sports / hatchback-sports | 세단·스포츠 트래픽 | 2,032 / 2,088 / 2,088 | 168 / 174 / 193 |
| race-future / race | 스포츠카 변신 대체·레이스 | 2,068 / 1,952 | 169 / 163 |
| truck / truck-flat / delivery / van | 대형 트래픽(충돌 반폭 0.62) | 2,082 / 2,488 / 2,476 / 2,082 | 172 / 203 / 235 / 172 |
| taxi / police / ambulance / firetruck | 포인트 높은 차량(180점) | 2,072 / 2,304 / 2,804 / 2,767 | 171 / 191 / 228 / 227 |
| garbage-truck / tractor / tractor-shovel | 이색 차량·장애물 | 3,124 / 2,044 / 2,646 | 262 / 172 / 217 |
| cone / cone-flat / box | 도로 소품 | 172 / 172 / 124 | 16 / 16 / 14 |
| debris-* (14종) | 충돌 파편(Phase 2) | 28~412 | 4~20 |
| wheel-* (8종) | 바퀴 교체·회전(Phase 1 GV80 개작) | 332~428 | 10~14 |
| kart-* (5종) | 카트(미사용 후보) | 2,706~2,884 | 230~245 |

### 1.2 Kenney Racing Kit 2.0 — ✅ 저장소 반영 (`assets/models/kenney_racing_kit/`)

- 출처: <https://kenney.nl/assets/racing-kit> · **CC0 1.0** · 2018-11-07
- 구성: **112 GLB**, 2.1 MB · 합계 **24,620 tris** · 텍스처 없음(버텍스 컬러)
- zip 실측 6,082,755 B

| 모델 | 용도 | tris |
|---|---|---:|
| rail / railDouble | 반복 가드레일(현재 씬: rail 12m 간격) | 68 / 112 |
| lightPostLarge / lightPostModern | 가로등(현재 씬) | 340 / — |
| roadRamp | 점프 램프(스포너가 5.5×4.5×6 배율로 사용) | 18 |
| roadStraight / roadStraightLong / roadBump | 직선·범프 타일 | 18 / 18 / 94 |
| barrierWall / barrierRed / barrierWhite | 장애물 벽 | 76 / — |
| overheadLights / overheadRound | 스타트 아치 조명 | 432 / — |
| grandStand / grandStandCovered | 관중석 | 128 / — |
| raceCarRed / Green / Orange / White | 레이스카(1,430 tris) | 1,430 |
| roadCorner* · roadSplit* · roadStart* | 트랙 코스 구성(Phase 2/3) | 16~1,302 |

### 1.3 Kenney City Kit (Roads) 2.2 — ✅ 저장소 반영 (`assets/models/kenney_city_roads/`)

- 출처: <https://kenney.nl/assets/city-kit-roads> · **CC0 1.0** · 2026-10-10
- 구성: **95 GLB**, 1.7 MB · 합계 **17,146 tris** · `Textures/colormap.png`(512) 포함
- zip 실측 2,852,289 B

| 모델 | 용도 | tris |
|---|---|---:|
| road-straight / road-straight-barrier | 직선 타일·방벽 | 44 / 24 |
| road-bend / road-bend-barrier | 커브 | 260 / 128 |
| road-slant / road-slant-barrier | 오르내림 경사 | 44 / 24 |
| road-curve-barrier / road-roundabout | 굽은 방벽·회전교차로 | 200 / 1,636 |
| light-square / traffic-light | 가로등·신호등 | 60 / — |
| sign-highway / road-sign-warning / road-sign-stop | 표지 | 180 / 104 / — |
| construction-barrier / construction-cone | 공사용 바리케이드·라바콘 | 60 / — |
| bridge-pillar | 교량 교각 | 38 |

### 1.4 Kenney City Kit (Commercial) 2.1 — ✅ 저장소 반영 (`assets/models/kenney_city_commercial/`)

- 출처: <https://kenney.nl/assets/city-kit-commercial> · **CC0 1.0**
- **41 GLB**, 3.7 MB · 합계 **44,682 tris** · `Textures/colormap.png`(512)

| 모델 | tris | 모델 | tris |
|---|---:|---|---:|
| building-a | 1,252 | building-skyscraper-a | 1,292 |
| building-d | 1,100 | building-skyscraper-e | 1,156 |
| building-j(가장 무거움) | 5,246 | low-detail-building-a | 188 |
| detail-awning | 40 | building-b~n · skyscraper-b~d | 62~5,246 |

### 1.5 Kenney City Kit (Suburban) 2.0 — ✅ 저장소 반영 (`assets/models/kenney_city_suburban/`)

- 출처: <https://kenney.nl/assets/city-kit-suburban> · **CC0 1.0**
- **40 GLB**, 2.6 MB · 합계 **30,035 tris**

| 모델 | tris |
|---|---:|
| building-type-a | 1,174 |
| building-type-d | 1,757 |
| tree-large / tree-small | 42 / — |
| fence / path-stones-long | 88 / 48 |

### 1.6 Kenney Nature Kit 2.1 — ✅ 선별 24개 저장소 반영 (`assets/models/kenney_nature_kit/`)

- 출처: <https://kenney.nl/assets/nature-kit> · **CC0 1.0** · 2020-04-29
- 전체 **329 GLB**, 3.0 MB · 합계 36,311 tris. 저장소에는 해안도로용 24개만: `tree_palm`(186) · `tree_palmTall`(190) · `tree_palmBend`(200) · `tree_palmShort` · `tree_palmDetailedShort/Tall` · `tree_default` · `tree_small` · `rock_largeA~C`(80) · `rock_smallA~F`(16~) · `plant_bush`(32) · `grass` · `cliff_rock`(32) · `log` 등.

### 1.7 Kenney Tower Defense Kit 2.1 — 카탈로그만 (미반영)

- 출처: <https://kenney.nl/assets/tower-defense-kit> · **CC0 1.0** · 160 GLB, 5.8 MB, 59,780 tris (타일 24~1,104 tris). "매드맥스 스파이크·지형 타일" 후보(Phase 2).

### 1.8 Poly Haven 3D 모델 (사진급 PBR, CC0) — ✅ 2개 반영

Poly Haven 라이선스 페이지 원문: *"Our assets are all licensed as CC0"*. glTF 1K 패키지(모델 + bin + 1K 텍스처)를 Files API 로 내려받았다.

| 모델 | 저장소 | tris | 1K glTF 패키지 용량 | 비고 |
|---|---|---:|---:|---|
| `concrete_road_barrier` | ✅ `assets/models/polyhaven/concrete_road_barrier/` | **60,928** | 3,750,787 B | 도로 방벽. **고폴리 → 반복 배치 금지, 히어로 소품 1개만**(현재 씬 1개) |
| `street_lamp_01` | ✅ `assets/models/polyhaven/street_lamp_01/` | **30,610** | 2,166,163 B | 가로등. 히어로 1개만 사용, 반복은 Kenney lightPostLarge(340 tris) |
| `covered_car` | 후보 | — | 2,349,276 B | 커버 씌운 차 — 티저·배경용 |
| `coast_rocks_01` | 후보 | — | 21,684,204 B(bin 19.3 MB) | 해안 바위 — **모바일 부적합**, 디사메이트 전 |
| `island_tree_01` | 후보 | — | 66,337,268 B(bin 60.7 MB) | 야자·섬나무 — **모바일 부적합**, 디사메이트 전 |
- 목록 API: `https://api.polyhaven.com/assets?t=models` (522개) · 파일: `https://api.polyhaven.com/files/<id>`

### 1.9 Quaternius (CC0) — 카탈로그만 (다운로드 경로 확인)

모두 **CC0 1.0**(각 팩 페이지에 `License CC0` 표기), 포맷 FBX·OBJ·Blend(최신 팩은 glTF 포함). 무료 다운로드는 Google Drive 폴더 또는 itch.io.

| 팩 | 모델 수 | 특징 | 링크 |
|---|---:|---|---|
| **Animated Tanks Pack** | 4 | **애니메이션 포함 탱크** — 탱크 변신·도미노 비산(Phase 2) 1순위 | <https://quaternius.com/packs/animatedtanks.html> · Drive `1tHX0RF9l4Nw4EZwxH6xWta0HsICU2h-G` |
| Cars Pack | 8 | 세단·해치백·SUV·스포츠카·경찰차·택시 (FBX/OBJ/Blend) | <https://quaternius.com/packs/cars.html> · Drive `1fKlbDry77iY8KlEoxzUxIAZQL_XhzWlA` |
| Public Transport Pack | 12 | 버스·트럭 등 대형 차량 | <https://quaternius.com/packs/publictransport.html> · Drive `1GUIE138uPVNraiQEf33dIx9wENhttZ15` |
| Modular Streets Pack | 25 | 모듈형 도로·보도 | <https://quaternius.com/packs/modularstreets.html> · Drive `1-YvMpLDYBIy-0Ms7ZlFmUpChTbHku8IJ` |
| Downtown City MegaKit | 315 | 애니메이션·텍스처, FBX/Blend/glTF, Godot 프로젝트 포함(유료 Source) | <https://quaternius.com/packs/downtowncitymegakit.html> · <https://quaternius.itch.io/downtown-city-megakit> |
| Stylized Nature MegaKit | 116 | 나무 40·식물 35·바위 27, glTF | <https://quaternius.com/packs/stylizednaturemegakit.html> |
| Buildings Pack | 9 | 건물 | <https://quaternius.com/packs/buildings.html> · Drive `1uWCsV9QfnAu8u_QbwkYwOfuU3McME7CA` |

### 1.10 그 밖에 확인한 소스

| 소스 | 라이선스 | 확인 결과 |
|---|---|---|
| Khronos glTF-Sample-Assets `Models/ToyCar` | **CC0 1.0** (모델·텍스처), 메타데이터는 CC-BY 4.0 | 장난감차 스케일이라 게임 차량으로는 부적합. 파일: `https://github.com/KhronosGroup/glTF-Sample-Assets/tree/main/Models/ToyCar` |
| Khronos `Models/CarConcept` | **CC-BY 4.0** (Khronos 로고 포함) | CC0 아님 → **미채택** |
| Sketchfab CC0 필터 | 작품별 CC0 | 다운로드에 무료 계정 로그인 필수 → 자동 수집 불가. 수동으로 고른 CC0 모델만 Phase 2 에 추가 검토 |
| Poly Pizza (Quaternius 배포) | CC0 | 봇 요청 403 → 사람이 브라우저로 받는 경로로만 사용 |

---

## 2. PBR 텍스처 (Poly Haven, CC0) — ✅ 1K 반영 (`assets/textures/polyhaven/`)

파일명 규칙: `<id>_diffuse_1k.jpg`(알베도 sRGB) · `<id>_nor_gl_1k.jpg`(OpenGL 노멀) · `<id>_arm_1k.jpg`(R=AO, G=Roughness, B=Metal — Godot `ao_texture(R)` + `roughness_texture(G)` 에 그대로) · `_rough_1k.jpg` · `_ao_1k.jpg`. 모두 **1024×1024** 실측.

| 텍스처 | 용도 | 1K diff / nor / arm / rough / ao (B) | 2K diff URL (참고) | 최대 |
|---|---|---|---|---|
| **asphalt_02** | 도로 아스팔트(현재 씬, 8 m 타일) | 731,707 / 1,240,122 / 296,770 / 544,032 / 533,336 | `https://dl.polyhaven.org/file/ph-assets/Textures/jpg/2k/asphalt_02/asphalt_02_diff_2k.jpg` (3,075,676 B) | 8K |
| **precast_stone_paving** | 보도블록·인도(4 m 타일) | 706,920 / 715,203 / 606,246 / 431,909 / 633,382 | `.../2k/precast_stone_paving/precast_stone_paving_diff_2k.jpg` (2,730,938 B) | 8K |
| **coast_sand_01** | 해안 모래(10 m 타일) | 960,614 / 1,146,826 / 662,421 / 383,892 / 701,579 | `.../2k/coast_sand_01/coast_sand_01_diff_2k.jpg` (3,552,676 B) | 8K |
| **concrete_floor_worn_001** | 콘크리트 바닥(여분) | 118,806 / 110,906 / 152,919 / — / — | `.../2k/concrete_floor_worn_001/concrete_floor_worn_001_diff_2k.jpg` (482,906 B) | — |

- 1K 예: `https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/asphalt_02/asphalt_02_diff_1k.jpg`
- 모바일 권장: **1K 기본**, 태블릿(Tab S7)·폴드2 펼침에서는 2K 알베도만 올리는 옵션(Phase 4). 4K 이상은 비권장(VRAM 4배).
- 라이선스: Poly Haven CC0 (<https://polyhaven.com/license>).

### 2.1 ambientCG 대안 (CC0) — 카탈로그만

ambientCG 페이지 원문 *"Creative Commons CC0 license"*. API `https://ambientcg.com/api/v2/full_json?type=Material&q=<검색>&include=downloadData`.

| 자산 | 용도 | 1K JPG zip 다운로드 |
|---|---|---|
| **Asphalt033** | 아스팔트 대안 | `https://ambientcg.com/get?file=Asphalt033_1K-JPG.zip` (302 → acg-download…, HEAD 확인) |
| Road012A | 도로(차선 포함 가능) | `https://ambientcg.com/get?file=Road012A_1K-JPG.zip` |
| Concrete049 / Concrete048 | 콘크리트 | `https://ambientcg.com/get?file=Concrete049_1K-JPG.zip` · `Concrete048_1K-JPG.zip` |
| PavingStones153 / 152 | 보도블록 | `https://ambientcg.com/get?file=PavingStones153_1K-JPG.zip` |
| Ground054 / Ground080 | 모래·해변 | `https://ambientcg.com/get?file=Ground054_1K-JPG.zip` · `Ground080_1K-JPG.zip` |

---

## 3. 하늘 HDRI (Poly Haven, CC0) — ✅ 1K 반영 (`assets/hdri/`)

| 밴드 | HDRI | 1K HDR (저장소) | 2K HDR URL · 용량 | 라이선스 |
|---|---|---|---:|---|
| **낮 · 맑은 해안** (Stage 0~2) | `syferfontein_18d_clear_puresky` | `syferfontein_18d_clear_puresky_1k.hdr` — 1,107,348 B | `https://dl.polyhaven.org/file/ph-assets/HDRIs/hdr/2k/syferfontein_18d_clear_puresky_2k.hdr` — 4,193,025 B | CC0 |
| **노을** (Stage 3~5) | `belfast_sunset_puresky` | `belfast_sunset_puresky_1k.hdr` — 1,190,247 B | `.../2k/belfast_sunset_puresky_2k.hdr` — 4,563,204 B | CC0 |
| **야경** (Stage 6+, 제로의 영역) | `rooftop_night` | `rooftop_night_1k.hdr` — 1,624,479 B | `.../2k/rooftop_night_2k.hdr` — 6,509,158 B | CC0 |

- 1K URL 예: `https://dl.polyhaven.org/file/ph-assets/HDRIs/hdr/1k/rooftop_night_1k.hdr`
- 대안: `kloofendal_43d_clear_puresky`(한낮), `industrial_sunset_puresky`(산업 노을), `qwantani_night_puresky`(은하수 밤하늘), `kloppenheim_03_puresky`(구름 낀 낮).
- 전환 규칙: `ComboAtmosphere.hdri_band_for(stage)` — stage 0~2 낮 → 3~5 노을 → 6+ 야경.

---

## 4. 사운드 (기존 웹 버전 제작물 이관) — ✅ 저장소 반영 (`assets/audio/`)

| 폴더 | 파일 수 | 총 용량 | 내용 |
|---|---:|---:|---|
| `assets/audio/combo/` | 7 | 104 KB | 7단계 콤보 외침 `combo-1-chachacha.mp3` … `combo-7-hyper.mp3` (차차차! → 하이퍼차!) |
| `assets/audio/voice/` | 9 | 132 KB | `voice-1-seojun`(박서준!) · `voice-2-well` · `voice-3-chachacha` · `voice-4-giga` · `voice-5-giddong` · `voice-6-daedan` · `voice-7-legend` · `voice-cp-best`(박서준 최고!) · `voice-turbo-go`(가자 박서준!) — 모두 MPEG III 24 kHz 모노 |
| BGM · 효과음 | — | — | **아직 없음** (Phase 1: CC0 BGM 루프 + 효과음 뱅크) |

---

## 5. 저장소 용량 요약 (`assets/` 37 MB)

| 폴더 | 용량 | 파일 수 |
|---|---:|---:|
| `models/kenney_car_kit` | 5.5 MB | 51 |
| `models/kenney_racing_kit` | 2.1 MB | 112 |
| `models/kenney_city_roads` | 1.7 MB | 96 |
| `models/kenney_city_commercial` | 3.7 MB | 42 |
| `models/kenney_city_suburban` | 2.6 MB | 41 |
| `models/kenney_nature_kit` | 272 KB | 24 |
| `models/polyhaven` | 5.7 MB | 8 |
| `textures/polyhaven` | 11 MB | 18 |
| `hdri` | 3.8 MB | 3 |
| `audio` | 240 KB | 16 |
| `ui` | 0.5 MB | 4 |

## 6. 라이선스 표기 의무

- CC0 는 저작자 표시가 **법적 의무는 아니지만**, `docs/licenses/` 와 `README.md` 에 Kenney · Poly Haven · Quaternius · ambientCG 출처를 적어 둔다.
- Kenney License.txt 원문: *"You can use this content for personal, educational, and commercial purposes. Support by crediting 'Kenney' or 'www.kenney.nl' (this is not a requirement)."*
- **금지**: 넷마블 '다함께 차차차' 등 상용 게임의 모델·텍스처·사운드·로고를 추출하거나 복제하는 것(기존 합의: 100% 오리지널 코드·에셋).
