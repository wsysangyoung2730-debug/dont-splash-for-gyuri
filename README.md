# 💦 물 튀기지 마세요! (For 규리)

> 규리랑 한 판 더 하려다가 게임 개발까지 왔습니다.

친구들과 물에 잠긴 공간을 빠져나가는 Roblox 협동 공포 게임을 기획하고 있습니다.

발판을 잘못 밟아 물이 튀면 괴물이 다가옵니다. 이때 한 명은 다른 쪽으로 조약돌을 던져 괴물을 유인하고, 한 명은 물에 빠진 친구를 끌어올리는 식으로 협력합니다.

**현재 단계 · Rojo 프로젝트 초기 설정**

[로컬 실행 방법](#로컬-실행-방법)을 따라 Studio에서 테스트 바닥에 캐릭터를 생성하고 서버와 클라이언트의 시작 로그를 확인할 수 있습니다. 아래의 협동 플레이와 괴물 행동은 앞으로 구현할 기획입니다.

## 첫 플레이테스트 목표

1~4명이 한 파티로 출발해 첫 구간을 함께 통과하는 것이 목표입니다. 혼자서는 물소리와 괴물의 움직임을 읽을 수 있는지, 여럿이서는 동료를 구하려고 멈추는 선택이 실제로 도움이 되는지 확인합니다.

| 구간 | 플레이어가 하는 일 | 확인할 점 |
| --- | --- | --- |
| 로비 | 파티를 만들고 인원과 난이도를 정합니다. | 초대한 친구들과 같은 판에 들어갈 수 있는가? |
| 이동 | 고정 발판과 움직이는 발판을 건넙니다. | 다음 착지점과 위험 구간을 알아볼 수 있는가? |
| 유인 | 건널 길 반대편 물에 조약돌을 던집니다. | 어떤 소리에 괴물이 반응했는지 구별할 수 있는가? |
| 구조 | 안전한 곳에 남은 동료가 쓰러진 친구를 끌어올립니다. | 구조 요청과 성공 여부가 양쪽에 모두 보이는가? |
| 탈출 | 마지막 단서를 찾아 출구를 열고 기록을 확인합니다. | 친구들이 같은 탈출 결과를 확인할 수 있는가? |

## 참고한 플레이 기록

Bacon Theory의 Roblox 게임 [DONT SPLASH](https://www.roblox.com/games/119958473240233/DONT-SPLASH)를 다룬 [라라박스](https://www.youtube.com/watch?v=k0kKPFSrHb4)와 [말량](https://www.youtube.com/watch?v=azcPhPvXw5o)의 영상을 참고했습니다. 두 편 모두 2026년 11월 2일에 게시됐습니다. 할로윈 이벤트와 농장 맵 예고로 보아 **10월 말 풀룸 버전**을 촬영한 것으로 보입니다.

| 주제 | 영상에서 관찰한 내용 | 장면 |
| --- | --- | --- |
| 괴물의 반응 | 물에 빠지기 전부터 괴물이 보이고, 조약돌이 떨어진 방향으로 이동합니다. | [첫 발견](https://www.youtube.com/watch?v=k0kKPFSrHb4&t=57s) · [조약돌 유인](https://www.youtube.com/watch?v=k0kKPFSrHb4&t=99s) |
| 난이도 | 쉬움·일반·하드가 있고, 파티 정원과 괴물 수를 따로 조절합니다. 일반을 두 번 클리어하면 하드가 열립니다. | [일반 파티](https://www.youtube.com/watch?v=azcPhPvXw5o&t=542s) · [하드 해금 조건](https://www.youtube.com/watch?v=azcPhPvXw5o&t=1129s) |
| 협동 | 한 명이 잡혀도 다른 사람은 움직일 수 있습니다. 가까이서 구조하거나 밧줄로 더 먼 동료를 구할 수 있습니다. | [팀원 구조](https://www.youtube.com/watch?v=azcPhPvXw5o&t=680s) · [장비 선택](https://www.youtube.com/watch?v=azcPhPvXw5o&t=1098s) |
| 장애물 | 아홉 구간에서 침하·회전·이동 발판, 안전 타일 암기, 밀려오는 벽을 차례로 경험합니다. | [침하 발판](https://www.youtube.com/watch?v=k0kKPFSrHb4&t=236s) · [기억 다리](https://www.youtube.com/watch?v=k0kKPFSrHb4&t=628s) · [벽 회피](https://www.youtube.com/watch?v=k0kKPFSrHb4&t=822s) |
| 마지막 방 | 기둥의 숫자 네 개를 촬영해 출구를 엽니다. 두 영상에서 별도의 최종 보스전은 확인되지 않았습니다. | [출구 발견](https://www.youtube.com/watch?v=k0kKPFSrHb4&t=946s) · [촬영과 탈출](https://www.youtube.com/watch?v=azcPhPvXw5o&t=444s) |

당시 파티 화면과 [10월 23일 게임 내 공지](https://r2.bloxron.com/dont-splash/images/dont-splash-update-oct23.webp?v=20261128b), [난이도별 플레이 기록](https://dontsplash.org/guides/difficulty-and-unlock/)을 대조했습니다. 기본 설정과 선택 가능한 최대 마릿수는 다음과 같습니다.

| 참고 게임의 난이도 | 기본 | 최대 | 특징 |
| --- | ---: | ---: | --- |
| 쉬움 | 1마리 | 3마리 | 짧은 구간과 많은 발판, 코인 보상 절반 |
| 일반 | 3마리 | 5마리 | 전체 코스와 최단 기록 집계 |
| 하드 | 5마리 | 7마리 | 일반 2회 탈출 후 해금, 길어진 이동 구간 |

괴물의 정확한 탐지 거리, 여러 소리가 겹칠 때의 우선순위, 전원이 쓰러졌을 때의 복귀 지점은 영상만으로 확정하기 어렵습니다. 이 프로젝트에서는 별도로 만든 맵과 캐릭터로 테스트하며 세부 규칙을 정할 예정입니다.

## 로컬 실행 방법

**빌드한 파일만 열어 보려면** [GitHub Actions](https://github.com/wsysangyoung2730-debug/dont-splash-for-gyuri/actions/workflows/check.yml)에서 해당 브랜치의 성공한 실행을 엽니다. **Artifacts → DontSplashForGyuri**를 내려받아 압축을 풀고 `DontSplashForGyuri.rbxlx`를 Studio에서 엽니다. 빌드 파일은 7일 동안 보관합니다. 이 파일만 실행할 때는 Rojo 연결이 필요 없습니다.

### Mac에서 처음 실행할 때

1. [Roblox Studio](https://create.roblox.com/docs/studio/setup)를 설치하고 한 번 실행해 로그인합니다.
2. [VS Code](https://code.visualstudio.com/)에서 저장소 폴더를 열고 [추천 확장](.vscode/extensions.json) 네 개를 설치합니다.
3. Apple Silicon Mac에서는 저장소 루트에서 `make tools`를 실행합니다. [설치 스크립트](scripts/install-tools.sh)가 [aftman.toml](aftman.toml)에 지정한 Rojo, StyLua, Selene을 공식 배포처에서 받고 SHA-256을 검증한 뒤 이 프로젝트의 `.tools/bin`에 설치합니다.
4. VS Code에서도 이 도구를 사용하려면 `export PATH="$PWD/.tools/bin:$PATH"`를 실행한 터미널에서 VS Code를 새로 시작합니다. `make` 명령은 이 설정 없이도 로컬 도구를 우선 사용합니다.

이미 [Rokit](https://github.com/rojo-rbx/rokit#installation)이나 [Aftman](https://github.com/LPGhatguy/aftman)을 사용한다면 `make tools` 대신 `rokit install` 또는 `aftman install`로 같은 버전을 설치할 수 있습니다. 도구 버전을 바꿀 때는 설치 스크립트의 플랫폼별 체크섬도 함께 갱신합니다.

빌드와 검사에는 `make`와 Python 3이 필요합니다. Mac에서는 Xcode Command Line Tools를 사용할 수 있습니다. Selene은 처음 검사할 때 인터넷에서 Roblox API 정보를 가져옵니다.

```sh
make plugin
make check
make serve
```

- `make plugin`은 Studio에 Rojo 플러그인을 설치합니다. 최초 설치와 버전 변경 시에만 실행하고, 열려 있던 Studio는 다시 시작합니다.
- `make check`는 플레이스 파일을 빌드한 다음 스크립트 경로·종류·소스가 맞는지 확인하고 StyLua와 Selene을 실행합니다. 빌드만 하려면 `make build`, 포맷을 적용하려면 `make format`을 사용합니다.
- `make serve`는 로컬 동기화 서버를 실행합니다. Studio를 사용하는 동안 이 터미널을 열어 두고, 마칠 때는 `Ctrl+C`로 종료합니다.

### Studio에서 연결 확인

1. Studio에서 `build/DontSplashForGyuri.rbxlx`를 엽니다.
2. **Plugins → Rojo → Connect**에서 `localhost`와 포트 `34872`를 확인합니다. 변경 목록이 표시되면 동기화할 항목을 검토합니다.
3. **Play**를 누르면 테스트 바닥 중앙에 캐릭터가 나타납니다. **Output**에서 아래 두 줄을 확인합니다. 출력 순서는 달라질 수 있습니다.

```text
[DontSplashForGyuri] Server ready
[DontSplashForGyuri] Client ready
```

실시간 동기화를 확인하려면 플레이를 멈추고 `src/shared/Project.luau`의 `name`을 잠시 바꿔 저장합니다. 다시 플레이해 두 로그에 변경된 이름이 보이는지 확인한 뒤 값을 복원합니다.

### 폴더 구조

| 로컬 경로 | Studio 위치 | 용도 |
| --- | --- | --- |
| [src/server](src/server) | `ServerScriptService/Server` | 서버에서만 실행할 코드 |
| [src/client](src/client) | `StarterPlayer/StarterPlayerScripts/Client` | 각 플레이어의 기기에서 실행할 코드 |
| [src/shared](src/shared) | `ReplicatedStorage/Shared` | 양쪽에서 읽을 수 있는 공용 모듈 |
| [default.project.json](default.project.json) | `Workspace/TestArea` | 테스트용 바닥과 시작 지점 |

Rojo가 동기화하는 폴더의 코드는 로컬에서 편집합니다. Studio에서 만든 맵은 별도 폴더에 보관하세요. `build/`는 빌드할 때 덮어쓰므로 Studio에서 편집한 파일은 다른 경로에 저장합니다.

## 개발 도구와 버전 관리

| 도구 | 용도 |
| --- | --- |
| Roblox Studio · Luau | 맵 편집, 게임 로직 작성, 멀티플레이 테스트 |
| VS Code · Luau LSP | 로컬 코드 편집과 타입 검사 |
| Rojo | 로컬 소스와 Studio 연결 |
| StyLua · Selene | Luau 코드 포맷과 정적 분석 |
| Blender | 직접 제작하는 3D 모델의 원본 편집 |
| GitHub | 코드 변경 이력, 이슈, 브랜치와 PR 관리 |

Git에는 코드와 프로젝트 설정을 기록합니다. Studio에서 직접 편집한 맵은 Roblox 버전 기록을 함께 사용하고, Git으로 가져올 때는 변경 내역을 확인합니다. 친구들과 플레이할 때는 [Roblox 조기 테스터 초대](https://create.roblox.com/docs/production/publishing/publish-games-and-places#invite-early-testers)를 사용할 계획입니다.

## Git 작업 규칙

최신 `develop`에서 이슈별 작업 브랜치를 만들고, 확인을 마친 변경 사항을 `develop`에 모읍니다. 테스트 배포 기준은 `main`입니다.

브랜치 이름과 커밋 태그, PR 작성 예시는 [Git 작업 규칙](CONTRIBUTING.md)을 참고하세요.
