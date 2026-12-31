# 💦 물 튀기지 마세요! (For 규리)

> 규리랑 한 판 더 하려다가 게임 개발까지 왔습니다.

친구들과 물에 잠긴 공간을 빠져나가는 Roblox 협동 공포 게임을 기획하고 있습니다.

발판을 잘못 밟아 물이 튀면 괴물이 다가옵니다. 이때 한 명은 다른 쪽으로 조약돌을 던져 괴물을 유인하고, 한 명은 물에 빠진 친구를 끌어올리는 식으로 협력합니다.

**현재 단계 · 기획**

이 저장소에는 프로젝트 소개와 [Git 작업 규칙](CONTRIBUTING.md)이 있습니다. 실행 가능한 게임 파일은 아직 없습니다.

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

## 개발 도구와 버전 관리 계획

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
