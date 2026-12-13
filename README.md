# jrog-claude

Claude Code 기반 작업을 위한 프로젝트 초기 세팅 스킬. 새 프로젝트 폴더에 문서·결정 기록(ADR)·코드·에셋·아카이브 뼈대와 작업 지침(`AGENTS.md`)을 세운다.

## 설치

```bash
claude plugin marketplace add jrog612/claude
claude plugin install jrog-claude@jrog
```

Claude Code 안에서는 `/plugin marketplace add jrog612/claude` 후 `/plugin install jrog-claude@jrog`.

## 사용

세팅할 프로젝트 폴더에서 Claude Code를 열고 실행한다.

```
/jrog-claude:template
```

## 갱신

```bash
claude plugin marketplace update jrog
claude plugin update jrog-claude@jrog
```

새 버전을 배포할 때는 `.claude-plugin/plugin.json`의 `version`을 올린다.

## 구조

```
.claude-plugin/
├── marketplace.json     # 마켓플레이스 정의
└── plugin.json          # 플러그인 매니페스트
skills/template/
├── SKILL.md             # 스킬 본문
└── templates/           # 생성되는 파일의 템플릿
```
