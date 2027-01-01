# 작업 지침

이 문서는 길잡이다. 세부 규칙은 여기에 쌓지 않고 `work/rules/`에 두며, 필요한 것만 읽는다.

## 폴더

| 경로 | 내용 |
|---|---|
| `principles/` | 항상 지키는 원칙. 언제 떠올릴지는 `index.md`에 있다 |
| `docs/ADRs/` | 여러 곳이 함께 따르는 중요한 결정. 활성인 것은 `index.md`에 있다 |
| `docs/plans/` | 기획 |
| `docs/spec/` | 명세 |
| `work/issues/` | 이슈. 논의, 조사, 질문과 답 |
| `work/tickets/` | 티켓. 제품에 반영하는 구현의 단위 |
| `work/jobs/` | 잡. 시각이나 끝난 일에 따라 자동으로 되풀이하는 작업 |
| `work/rules/` | 일하는 규칙 |
| `work/templates/` | 문서의 양식. 새 문서는 여기서 복사해 쓴다 |
| `src/` | 제품의 소스코드 |
| `changelog/` | 버전별 변경사항 |
| `references/` | 참조 레퍼런스 |
| `references/outputs/` | 나중에 참고하거나 공유하려고 프로젝트 안에서 만들어 낸 문서 |
| `assets/` | 원본 에셋 |
| `GLOSSARY.md` | 용어집 |
| `devlog/<버전>/` | 외부에 공유할 개발 일지. 기록용이며 작업할 때 참고하지 않는다 |

## 언제 무엇을 읽나

| 할 일 | 읽을 것 |
|---|---|
| 모든 일 | `principles/index.md`와 그 일에 걸리는 원칙 |
| 원칙을 제안하거나 고칠 때 | `work/rules/principles.md` |
| 중요한 것을 정하거나 바꿀 때 | `work/rules/adr.md`, `docs/ADRs/index.md`에서 관련된 ADR |
| 기획이나 명세를 쓸 때 | `work/rules/docs.md` |
| 작업을 시작하거나 이어서 할 때 | `work/rules/workflow.md`와 해당 단위의 규칙(`issues.md`, `tickets.md`) |
| 무언가를 끝냈을 때 | `work/jobs/triggers.md`. 일치하는 잡이 있으면 `work/rules/jobs.md` |
| 잡을 만들거나 구동할 때 | `work/rules/jobs.md` |
| 코드를 쓰거나 고칠 때 | `work/rules/code.md`, 해당 명세와 그 명세가 의존하는 ADR |
| 커밋, 브랜치, PR | `work/rules/git.md` |
| 버전을 내거나 배포할 때 | `work/rules/versions.md` |

## 반드시 지킬 것

1. `principles/`의 원칙을 거스르지 않는다. 거슬러야만 할 수 있는 일이면 멈추고 알린다.
2. 원칙과 ADR은 사람이 정한다. 에이전트는 제안만 한다. ADR은 `to-adr`와 `/jrogy:cancel-adr`로만 만들고 바꾸고 폐기한다.
3. `work/rules/`와 `work/templates/`는 사람의 승인을 받아 고친다.
4. 제품(`src/`, `docs/`, `assets/`, `GLOSSARY.md`)은 티켓에서만 고친다. ADR 스킬이 `docs/`와 `GLOSSARY.md`를 고치는 것은 예외다. 작고 분명한 수정을 요청받으면 바로 고치지 않고 `to-ticket`으로 티켓을 만든다.
5. 코드는 요청받은 것만 가장 단순하게 구현하고, 주석은 독스트링만 쓴다.
6. 세션에만 남은 내용이 없게 한다. 작업에서 알게 되거나 정해진 것은 그때그때 해당 폴더에 적는다. 조사 결과, 보고서, 안내서처럼 나중에 참고하거나 공유하려고 만든 문서는 모두 `references/outputs/`에 둔다.
7. 문서와 코드는 `GLOSSARY.md`의 용어를 쓴다. 새 용어는 용어집에 올린 뒤에 쓴다.
8. 티켓, 이슈, 핫픽스, 버전, 배포를 끝내면 `work/jobs/triggers.md`에서 일치하는 잡을 찾아 구동한다. 하위 에이전트와 잡은 이 일을 하지 않는다.
9. 한 파일에는 한 주제만 담는다. 내용이 늘면 파일을 나눈다.
