<!--
name: sonar-check
description: Run SonarQube analysis on changed files, check quality gate and coverage threshold, save report
stage: SonarQube Analysis [#FF7043 Deep Orange]
command: /sonar-check
-->

---
<span style="color: #FF7043">SONARQUBE ANALYSIS</span>
---

## Purpose

Run SonarQube static analysis on the changed code, poll for results, check the quality gate, and report on bugs, vulnerabilities, code smells, and coverage. Blocks progression if the quality gate fails or coverage is below threshold.

## When to Use

After `/develop` completes with all tests passing and coverage at 80%+.

## Prerequisites

- `config/config.json` must have valid SonarQube credentials (`url`, `token`, `projectKey`)
- `sonar-scanner` CLI must be installed and on PATH
- Development must be complete (all tests passing)

## Process

### Step 1 — Load Config
Read `config/config.json`. Extract `sonarUrl`, `sonarToken`, `sonarProjectKey`, `coverageThreshold`.

If `config/config.json` missing or SonarQube section incomplete:
```
❌ SonarQube config missing.
See config/README.md for setup instructions.
```
Stop.

**Security**: Token is used only in HTTP headers and CLI args. Never printed or written to files.

### Step 2 — Identify Changed Files
```bash
git diff --name-only HEAD        # staged changes
git diff --name-only origin/main # all changes on this branch (if git available)
```

Display the list of changed files that will be analyzed. If no files changed, warn and ask if the user wants to run a full project analysis.

### Step 3 — Check for sonar-project.properties
If `sonar-project.properties` exists in the project root, use it (sonar-scanner picks it up automatically). If not, generate minimal properties:

```properties
sonar.projectKey={sonarProjectKey from config}
sonar.sources=src
sonar.tests=tests
sonar.language={detected language}
```

### Step 4 — Run sonar-scanner
```bash
sonar-scanner \
  -Dsonar.host.url={sonarUrl} \
  -Dsonar.token={sonarToken} \
  -Dsonar.projectKey={sonarProjectKey}
```

Display scanner output. Capture the task ID from the output (e.g., `INFO: More about the report processing at {sonarUrl}/api/ce/task?id={taskId}`).

### Step 5 — Poll for Analysis Completion
The analysis is async. Poll until complete:

```
GET {sonarUrl}/api/ce/activity?component={projectKey}&status=SUCCESS,FAILED,CANCELLED
Authorization: Bearer {sonarToken}
```

Check every 10 seconds, timeout after 5 minutes. Display:
```
⏳ Waiting for SonarQube analysis... (attempt 1/30)
⏳ Waiting for SonarQube analysis... (attempt 2/30)
✅ Analysis complete (took 18 seconds)
```

If analysis FAILED or CANCELLED:
```
❌ SonarQube analysis failed. Check the SonarQube server logs.
```
Stop.

### Step 6 — Fetch Quality Gate Status
```
GET {sonarUrl}/api/qualitygates/project_status?projectKey={projectKey}
```

Extract: `status` (OK/WARN/ERROR), conditions list with each metric and its actual vs threshold value.

### Step 7 — Fetch Issues
```
GET {sonarUrl}/api/issues/search?componentKeys={projectKey}&resolved=false&severities=BLOCKER,CRITICAL,MAJOR,MINOR
```

Group by severity:
- BLOCKER: must fix, blocks gate
- CRITICAL: should fix, blocks gate
- MAJOR: should address
- MINOR: informational

### Step 8 — Fetch Coverage
```
GET {sonarUrl}/api/measures/component?component={projectKey}&metricKeys=coverage,line_coverage,branch_coverage
```

### Step 9 — Display Report

```
<span style="color: #FF7043">SONARQUBE ANALYSIS — PROJ-123</span>
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

Quality Gate: ✅ PASSED   (or ❌ FAILED)

Issues:
  🔴 Blockers:     0
  🟠 Critical:     0
  🟡 Major:        2
  ⚪ Minor:        5

Coverage:
  Line coverage:   84%  ✅ (threshold: 80%)
  Branch coverage: 79%  ⚠ (informational)
  Overall:         82%  ✅

Code Smells:       7
Duplications:      0.5%

Top Issues:
  MAJOR   src/auth/auth.service.ts:45  "Remove this useless assignment"
  MAJOR   src/auth/auth.service.ts:87  "Refactor this method to reduce complexity"

Saved to: reports/sonar/2026-06-15-sonar-report.md
```

### Step 10 — Evaluate Gate Result

**If quality gate PASSED**: proceed to summary.

**If quality gate FAILED**:
```
❌ Quality gate FAILED. Issues to fix:
  - Coverage 72% is below threshold 80%
  - 1 critical bug: src/auth/auth.service.ts:23

Fix these issues before running /code-review-adlc.
Tip: Run /develop to address coverage gaps.
```
Stop — do not mark stage complete until gate passes.

### Step 11 — Save Report
Save to `reports/sonar/{YYYY-MM-DD}-sonar-report.md`:
```markdown
# SonarQube Report: {date}
**Project**: {projectKey}
**Quality Gate**: {PASSED/FAILED}
**Analysis Time**: {timestamp}

## Summary
| Metric | Value | Status |
|--------|-------|--------|
| Quality Gate | PASSED | ✅ |
| Coverage | 82% | ✅ |
| Blockers | 0 | ✅ |
| Critical | 0 | ✅ |
| Major | 2 | ⚠ |

## Issues
### Major
- `src/auth/auth.service.ts:45` — Remove this useless assignment
- `src/auth/auth.service.ts:87` — Refactor this method (complexity: 15)

## Coverage Detail
| File | Line | Branch |
|------|------|--------|
| auth.service.ts | 92% | 88% |
| auth.controller.ts | 76% | 71% |
```

## Gate Check

Before marking complete, verify:
- [ ] sonar-scanner ran successfully
- [ ] Analysis completed on SonarQube server
- [ ] Quality gate PASSED
- [ ] No BLOCKER or CRITICAL issues
- [ ] Coverage ≥ threshold from config
- [ ] Report saved to `reports/sonar/`

--- ✅ SonarQube Analysis complete ---
