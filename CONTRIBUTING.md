# Git 작업 규칙

[프로젝트 소개](README.md)로 돌아가기

## 브랜치

| 브랜치 | 용도 |
| --- | --- |
| `main` | 확인을 마친 버전과 내부 테스트 배포 기준 |
| `develop` | 기능을 통합하고 함께 테스트하는 개발 브랜치 |
| `태그/#이슈번호-작업하는파일` | 하나의 이슈에 해당하는 작업 브랜치 |

이슈 번호는 GitHub가 발급한 번호를 사용합니다. 작업 대상은 파일이나 기능을 알아볼 수 있게 적고, 여러 단어는 `lowerCamelCase`로 연결합니다.

- `docs/#12-readme`
- `feat/#13-partyLobby`
- `fix/#14-rescuePrompt`
- `setting/#15-projectStructure`

## 커밋

제목은 `[태그] 작업 내용` 형식으로 작성합니다. 태그는 영문 소문자로, 작업 내용은 한글 명령조로 씁니다. 대괄호와 공백을 포함해 **50자 이내**로 적습니다. 추가 설명이 필요하면 한 줄을 비우고 본문에 변경 이유를 씁니다.

| 태그 | 사용 기준 | 제목 예시 |
| --- | --- | --- |
| `init` | 저장소의 첫 커밋 | `[init] 저장소 초기화` |
| `feat` | 새 기능 | `[feat] 파티 참가 기능 구현` |
| `fix` | 버그나 오류 수정 | `[fix] 구조 요청이 중복 표시되는 오류 수정` |
| `docs` | README와 작업 규칙 등 문서 | `[docs] 플레이테스트 목표 정리` |
| `setting` | 개발 환경과 프로젝트 설정 | `[setting] Rojo 프로젝트 경로 설정` |
| `add` | 에셋이나 라이브러리 추가 | `[add] 로비 안내판 모델 추가` |
| `refactor` | 동작을 유지하며 코드 구조 개선 | `[refactor] 파티 상태 관리 로직 분리` |
| `chore` | 기타 유지보수 | `[chore] 사용하지 않는 임시 파일 정리` |

## 이슈부터 병합까지

1. GitHub에 한 가지 작업을 담은 이슈를 열고 번호를 확인합니다. 이슈와 PR 제목에도 `[태그] 작업 내용`을 사용합니다.
2. 최신 `develop`에서 작업 브랜치를 만듭니다.
3. 변경 목적별로 커밋합니다.
4. PR을 열기 전에 최신 `origin/develop`을 작업 브랜치에 병합합니다. 충돌을 해결하고 변경 사항을 확인한 뒤 원격에 푸시합니다.
5. `develop`을 대상으로 PR을 열고 관련 이슈, 변경 사항, 확인 결과를 작성합니다.
6. 검토가 끝나면 `develop`에 병합하고 이슈를 정리합니다. 배포할 버전은 통합 테스트를 마친 뒤 `main`에 반영합니다.

### 예시 · 12번 이슈에서 README 수정

```sh
git switch develop
git pull --ff-only origin develop
git switch -c 'docs/#12-readme'

# README.md를 수정한 뒤 변경 내용 확인
git add README.md
git diff --cached --check
git diff --cached
git commit -m '[docs] 플레이테스트 목표 정리'

git fetch origin develop
git merge origin/develop
git push -u origin 'docs/#12-readme'
```

### PR 본문 예시

```markdown
## 관련 이슈

- #12

## 변경 사항

- 첫 플레이테스트 목표와 파티 진행 방식을 README에 정리했습니다.

## 확인 결과

- README에서 Git 작업 규칙으로 이동하는 링크를 확인했습니다.
- 문서만 변경해 Studio 플레이 테스트는 생략했습니다.
```

### 변경 사항 확인

- **문서**를 수정했다면 Markdown 표, 코드 블록과 상대 경로 링크를 확인합니다.
- **플레이 방식**을 바꿨다면 재현 순서와 기대 결과, 실제 결과를 남깁니다. 멀티플레이에 영향을 주는 변경은 테스트한 인원과 각 플레이어 화면에서 확인한 동작을 적습니다.
- **Studio에서 편집한 맵**을 변경했다면 해당 맵의 버전 기록을 PR에 남겨 어떤 코드와 함께 확인했는지 알 수 있게 합니다.
