---
allowed-tools: Bash(git status:*), Bash(git diff:*), Bash(git branch:*), Bash(git log:*), Bash(gh pr create:*)
description: Create a draft pull request with auto-generated content based on git analysis
disable-model-invocation: true
---
Hello Claude! I need you to create a **draft** pull request for the current branch.

## ⚠️ CRITICAL CONSTRAINT — READ FIRST
- **PR은 반드시 Draft 모드로 생성해야 함. 예외 없음.**
- `gh pr create` 실행 시 반드시 `--draft` 플래그를 포함할 것.
- `--draft` 플래그 없이 `gh pr create`를 실행하는 것은 **절대 금지**.
- Draft가 아닌 일반 PR이 생성되면 리뷰어에게 즉시 알림이 가서 혼란을 유발함.

## Requirements
- **반드시 `--draft` 플래그와 함께 PR 생성 (NON-NEGOTIABLE)**
- **Write all PR content in Korean (한국어로 작성)**
- 변경 분석은 충분히 하되, PR 내용은 최대한 간결하게 작성 (아래 간결성 규칙 참고)
- Auto-generate meaningful PR title and description
- Use appropriate conventional commit categories
- Ensure the branch is up-to-date with main/master before creating PR

## Language Guidelines (언어 가이드라인)
- **PR 제목과 본문을 모두 한국어로 작성**
- 기술적 용어는 영어 그대로 사용해도 됨 (예: API, Database, Component)
- 명사형 종결로 간결하게 작성 (예: "변경", "추가"). "~합니다", "~한다" 금지
- 개발팀이 이해하기 쉬운 명확한 표현 사용

## Analysis Process
1. **Git Status Analysis**
   - Check current branch: `git branch --show-current`
   - Review staged/unstaged changes: `git status`
   - Compare with remote main: `git diff HEAD main` (or master)
   - Verify branch is based on latest main/master

2. **Change Categorization**
   - 새로운 기능 (feat)
   - 버그 수정 (fix)  
   - 문서 변경 (docs)
   - 코드 스타일 업데이트 (style)
   - 리팩토링 (refactor)
   - 테스트 (test)
   - 빌드/설정 변경 (chore)

3. **Content Generation**
   - Analyze file changes and commit messages
   - Extract key patterns and impact
   - Generate PR title as `<type>: <한 줄 요약>` (emoji 없음)
   - Create a concise description following the Korean template

## 간결성 규칙
- 최대한 간단하게: 무엇을, 왜 바꿨는지만 서술. 배경 설명, 중복 서술, 장황한 머리말 금지
- 코드의 어디가 어떻게 바뀌었는지 일일이 나열 금지 (파일/함수/라인 단위 변경 목록, 파일별 체크리스트 X). diff로 확인 가능한 내용은 반복하지 않음
- 변경이 여러 갈래면 갈래별로 의도/영향만 한 줄씩
- 해당 사항이 없는 섹션은 통째로 생략 ("해당 없음" 같은 빈 섹션 금지)

## PR Description Template (한국어)
Use this Korean structure for the pull request body (`요약` 외 섹션은 해당될 때만 포함):
```markdown
## 요약
[무엇을, 왜 바꿨는지 1-3줄]

## 주의사항
[호환성 깨짐, 마이그레이션, 배포 순서 등 리뷰어가 꼭 알아야 할 것만 한 줄씩]

## 테스트
[실제로 실행한 경우에만 결과 한 줄. 추측성 체크리스트 금지]

## 관련 이슈
[커밋 메시지/브랜치명에서 이슈 번호 추출]
Closes #issue-number
```

## Execution (실행)
**반드시 아래 형식으로 실행할 것. `--draft` 누락 금지.**

```bash
gh pr create --draft --title "PR 제목" --body "$(cat <<'EOF'
... PR 본문 ...
EOF
)"
```

- `--draft` 플래그가 빠진 `gh pr create` 명령은 실행하지 말 것.
- 만약 `--draft` 없이 실행하려는 자신을 발견하면, 즉시 멈추고 `--draft`를 추가할 것.
