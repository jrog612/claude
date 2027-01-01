# jrogy

Claude Code로 소프트웨어를 만드는 프로젝트를 위한 플러그인. 원칙·ADR·제품 문서(기획, 명세)·작업 규칙·코드를 나눈 뼈대를 세우고, ADR을 만들고 바꾸는 절차와 이슈에서 제품 반영까지의 작업 흐름을 맡는다.

## 설치

```bash
claude plugin marketplace add jrog612/claude
claude plugin install jrogy@jrog-claude
```

Claude Code 안에서는 `/plugin marketplace add jrog612/claude` 후 `/plugin install jrogy@jrog-claude`.

## 사용

어떻게 할지 모르겠으면 `/jrogy:help <하고 싶은 일>`로 묻는다. 세팅할 프로젝트 폴더에서 Claude Code를 열고 실행한다.

```
/jrogy:setup
```

항상 지킬 제품의 핵심은 `principles/`에 원칙으로 둔다. 원칙은 사람이 정하며, 따로 스킬 없이 말로 고친다.

여러 곳이 함께 따르는 중요한 결정은 `docs/ADRs/`에 ADR로 둔다. 에이전트는 제안만 할 수 있고, 사람이 승인해야 효력이 생긴다. 바꾸거나 폐기할 때는 의존하는 문서와 코드까지 해결한다.

```
/jrogy:to-adr <정하거나 바꿀 것>        # 제안, 변경, 승인
/jrogy:cancel-adr ADR-<slug> <까닭>     # 폐기
```

작업은 이슈와 티켓으로 진행한다. 작고 분명한 수정은 이슈 없이 티켓으로 만들고, 배포된 제품의 긴급한 오류는 핫픽스로 고친다.

```
/jrogy:to-issue <다룰 일>               # 이슈 만들기
/jrogy:to-ticket <이슈 번호 또는 할 일>  # 모호한 것을 묻고 티켓으로 나누기
/jrogy:implement <티켓 번호 | 이슈 번호 | all> [모델]   # 하위 에이전트로 구현
/jrogy:hotfix <증상>                    # 배포 브랜치에서 긴급 수정
```

되풀이할 일은 잡으로 자동화한다. 트리거 잡은 배포나 이슈 완료처럼 어떤 일이 끝나면 세션이 구동하고, 스케줄 잡은 Orca나 Claude Code의 스케줄러에 등록해 구동한다.

```
/jrogy:add-job <자동화할 일>            # 잡 만들기
/jrogy:reserve-job <job-slug>           # 스케줄러에 등록
```

`to-issue`, `to-ticket`, `to-adr`, `add-job`은 에이전트도 실행할 수 있고, 나머지는 사람만 실행할 수 있다. `hotfix`는 중간 승인 없이 patch 버전을 올려 배포 브랜치에 합치고 푸시한다. 번호 매기기와 점검은 POSIX 셸 스크립트로 하며, git 말고는 따로 설치할 것이 없다.

## 갱신

```bash
claude plugin marketplace update jrog-claude
claude plugin update jrogy@jrog-claude
```

0.3.1 이전에 세팅한 프로젝트는 `works/`를 `work/`로, 태스크를 티켓으로 옮긴다. 열린 이슈 브랜치에서도 한다.

```bash
git mv works work
git mv work/tasks work/tickets
git mv work/rules/tasks.md work/rules/tickets.md
git mv work/templates/task work/templates/ticket
find work/tickets work/templates/ticket -name task.md -exec sh -c 'git mv "$1" "${1%task.md}ticket.md"' _ {} \;
mkdir -p references/outputs && touch references/outputs/.gitkeep
```

이어서 `/jrogy:setup`을 다시 실행하면 `work/jobs/`처럼 새로 생긴 파일만 더해진다. `AGENTS.md`와 이미 있던 `work/`의 규칙과 양식은 새 [뼈대](skills/setup/skeleton/)에 맞추어 고치고, 다른 문서에 적힌 `works/` 경로를 고친다. `changes/`는 더 만들지 않으며, 이미 있는 것은 기록으로 둔다.

새 버전을 배포할 때는 `.claude-plugin/plugin.json`의 `version`을 올린다.

## 구조

```
.claude-plugin/
├── marketplace.json     # 마켓플레이스 정의
└── plugin.json          # 플러그인 매니페스트
scripts/
├── adrs.sh              # ADR의 의존성 추적과 점검
├── setup.sh             # 뼈대 복사
└── work.sh              # 이슈·티켓·잡의 현황과 점검
skills/
├── setup/               # 프로젝트 뼈대 세팅
│   ├── SKILL.md
│   └── skeleton/        # 프로젝트에 그대로 복사되는 뼈대. 양식은 work/templates/에 있다
├── help/                # 안내
├── to-adr/              # ADR 제안, 변경, 승인
├── cancel-adr/          # ADR 폐기
├── to-issue/            # 이슈 만들기
├── to-ticket/           # 티켓 만들기
├── implement/           # 티켓 구현
│   ├── SKILL.md         # 지휘
│   └── worker.md        # 하위 에이전트가 따르는 지침
├── hotfix/              # 배포된 제품의 긴급 수정
├── add-job/             # 잡 만들기
└── reserve-job/         # 잡을 스케줄러에 등록
```
