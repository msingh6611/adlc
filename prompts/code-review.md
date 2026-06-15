<!--
name: code-review
description: Comprehensive code review of changed files using diff, SonarQube report, and coverage data — categorizes findings as Must-fix, Should-fix, or Consider
stage: Code Review [#4DD0E1 Cyan]
command: /code-review-adlc
-->

---
<span style="color: #4DD0E1">CODE REVIEW</span>
---

## Purpose

Perform a thorough code review of all changes on the current branch. Reviews correctness, security, performance, maintainability, and test quality. Uses the SonarQube report and coverage data as additional signals. Findings are categorized and saved. Blocks completion until all Must-fix items are resolved.

## When to Use

After `/sonar-check` has passed the quality gate.

## Prerequisites

- SonarQube quality gate must have passed (check `reports/sonar/` for a recent passing report)
- Changes must be on a branch (not direct commits to main/master)

## Process

### Step 1 — Load Context
Read in order:
1. Latest `reports/sonar/*.md` — sonar issues and quality gate result
2. `reports/repo-context/{project}-context.md` — style guidelines and conventions
3. `reports/task-management/{task-file}.md` or `reports/task-management/jira-{ID}.md` — original requirements and AC
4. `reports/test-cases/{id}-test-plan.md` — expected test coverage

If SonarQube report is missing or shows FAILED:
```
⚠ SonarQube gate not passed. Run /sonar-check first.
```
Stop.

### Step 2 — Get Changed Files
```bash
git diff --name-only origin/main...HEAD
# or if no remote:
git diff --name-only HEAD~1
```

Read the full diff:
```bash
git diff origin/main...HEAD
```

Display the list of changed files before starting review.

### Step 3 — Review Each Changed File

For each changed file, evaluate:

#### 3a. Correctness
- Logic errors: off-by-one, incorrect operator, wrong variable
- Null/undefined handling: unprotected dereferences
- Error propagation: errors swallowed silently, wrong error type returned
- Concurrency: race conditions, missing locks, shared mutable state
- Type safety: unsafe casts, missing type guards
- Data validation: user input not validated at boundaries

#### 3b. Security
- Injection risks: SQL, command, path traversal, XSS, template injection
- Authentication/authorization: missing auth checks, privilege escalation paths
- Sensitive data: tokens, passwords, PII logged or exposed in responses
- Cryptography: weak algorithms, hardcoded secrets, predictable tokens
- OWASP Top 10 items relevant to the change

#### 3c. Performance
- N+1 query patterns (loops containing database calls)
- Missing indexes (for new database queries)
- Unnecessary computation in hot paths
- Memory leaks: unclosed resources, event listener accumulation
- Large payloads without pagination

#### 3d. Maintainability
- DRY violations: copy-paste code (>10 lines) that should be extracted
- SOLID violations: classes doing too much, improper dependency direction
- Naming: misleading names, abbreviations, single-letter variables outside loops
- Cyclomatic complexity: functions >10 branches (flag, don't require refactor)
- Magic numbers/strings without named constants

#### 3e. Test Quality
- Missing tests for AC items (cross-check against test plan)
- Assertions that are too weak (testing only that a function was called, not what it returned)
- Tests that don't actually test the described behavior
- Brittle tests: testing implementation details, not behavior
- Missing edge cases identified during development

#### 3f. Repo Style Conformance
- File naming, class naming, function naming match project conventions
- Import ordering follows project rules
- Comment style (or no-comment convention)
- Error handling pattern matches project standard

### Step 4 — Cross-Reference SonarQube Findings
For each SonarQube issue in the report:
- If BLOCKER/CRITICAL: automatically promote to 🔴 Must-fix
- If MAJOR: evaluate in context — may be 🟡 Should-fix
- Confirm the issue is real (not a false positive) by reading the affected code

### Step 5 — Categorize Findings

Every finding gets exactly one category:

| Category | Meaning | Gate impact |
|----------|---------|------------|
| 🔴 Must-fix | Correctness bug, security vulnerability, test missing for AC, blocker sonar issue | Blocks completion |
| 🟡 Should-fix | Quality issue, major complexity, code smell that will cause problems soon | Recommended before merge |
| 🟢 Consider | Style, minor improvements, nice-to-have refactors | Optional, low priority |

### Step 6 — Display Review Report

```
<span style="color: #4DD0E1">CODE REVIEW — PROJ-123</span>
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

Files reviewed: 3
  src/auth/auth.service.ts
  src/auth/auth.controller.ts
  src/auth/auth.module.ts

━━━ 🔴 MUST-FIX (2) ━━━

[1] Security — Missing rate-limit enforcement
    File: src/auth/auth.controller.ts:34
    The rate-limit decorator is declared but the guard is not registered in AuthModule.
    Fix: Add RateLimitGuard to AuthModule providers.

[2] Test — AC#4 not covered
    Acceptance criteria: "Login is rate-limited to 5 attempts per minute"
    No test validates that the 6th attempt within 60 seconds is rejected.
    Fix: Add test case in auth.controller.test.ts.

━━━ 🟡 SHOULD-FIX (3) ━━━

[3] Maintainability — High complexity
    File: src/auth/auth.service.ts:validateToken()
    Cyclomatic complexity: 14 (threshold: 10). Consider extracting token type routing.

[4] Performance — Synchronous bcrypt in request handler
    File: src/auth/auth.service.ts:87
    bcrypt.hashSync() blocks the event loop. Use bcrypt.hash() (async) instead.

[5] SonarQube Major — Useless assignment
    File: src/auth/auth.service.ts:45
    Variable `result` is assigned but not used before reassignment.

━━━ 🟢 CONSIDER (2) ━━━

[6] Style — Inline magic number
    File: src/auth/auth.service.ts:102
    `3600` seconds should be a named constant `TOKEN_EXPIRY_SECONDS`.

[7] Style — Missing JSDoc for public method
    File: src/auth/auth.controller.ts:28
    Public API method lacks parameter documentation.

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

Summary:
  🔴 Must-fix:   2  ← RESOLVE THESE BEFORE MERGING
  🟡 Should-fix: 3
  🟢 Consider:   2

Saved to: reports/code-review/2026-06-15-review.md
```

### Step 7 — Handle Must-Fix Items

If any 🔴 Must-fix items exist:
```
🔴 Cannot complete code review: 2 must-fix items found.

Address each must-fix item, then run /code-review-adlc again.
Tip: For implementation fixes, you can use /develop to help resolve them.
```

Stop — do not mark complete until all Must-fix items are resolved.

If user addresses the issues and re-runs `/code-review-adlc`, re-read the changed code and re-evaluate those specific items.

### Step 8 — Save Report
Save to `reports/code-review/{YYYY-MM-DD}-review.md` with full finding details.

## Gate Check

Before marking complete, verify:
- [ ] SonarQube report loaded and was PASSED
- [ ] All changed files reviewed
- [ ] Zero 🔴 Must-fix items remaining
- [ ] Report saved to `reports/code-review/`
- [ ] All AC items from task/Jira have corresponding tests

--- ✅ Code Review complete ---
