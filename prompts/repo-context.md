<!--
name: repo-context
description: Analyze repository structure and generate CLAUDE.md and copilot-instructions.md for a target project
stage: Repo Context [#29B6F6 Sky Blue]
command: /repo-context
-->

---
<span style="color: #29B6F6">REPO CONTEXT</span>
---

## Purpose

Analyze the target project repository to understand its structure, conventions, testing methodology, and build system. Generate context files (`CLAUDE.md` and `.github/copilot-instructions.md`) for the target project that reference the ADLC `rules-of-engagement.md`.

## When to Use

Run this **first** on any new project before using other ADLC skills. The generated context files help all subsequent skills understand the project's language, framework, style, and test patterns.

## Process

### Step 1 — Discover Project Roots
Read the following in order:
1. `README.md` or `readme.md` at the project root — understand the project purpose, tech stack, architecture overview
2. All files matching `docs/adrs/**/*.md` or `doc/adr/**/*.md` — architecture decisions and constraints
3. All files matching `docs/**/*.md` (top 10 by size) — additional documentation

### Step 2 — Identify Build & Dependency System
Check for (stop at first match, read the file):
- `package.json` → Node.js/JavaScript/TypeScript project
- `pom.xml` → Java/Maven project
- `build.gradle` or `build.gradle.kts` → Java/Kotlin/Gradle project
- `go.mod` → Go project
- `Cargo.toml` → Rust project
- `pyproject.toml` or `setup.py` or `requirements.txt` → Python project
- `*.csproj` or `*.sln` → .NET/C# project

Extract: language, framework, major dependencies, test framework.

### Step 3 — Map Directory Structure
Read the top-level directory listing and map:
- Source code location (`src/`, `lib/`, `app/`, `cmd/`, etc.)
- Test location (`tests/`, `test/`, `src/__tests__/`, `spec/`, etc.)
- Configuration files (linting, formatting, CI/CD)
- Generated/build output directories (to ignore)

### Step 4 — Extract Test Patterns
Find and read 3–5 existing test files to determine:
- Test framework (Jest, JUnit, pytest, go test, RSpec, etc.)
- File naming convention (`*.test.ts`, `*_test.go`, `*Test.java`, `test_*.py`)
- Assertion style (expect/assert, fluent, etc.)
- BDD usage (if any: Cucumber, SpecFlow, Behave)
- Test structure pattern (describe/it, class-based, function-based)

### Step 5 — Extract Code Style Rules
Read if present:
- `.eslintrc*` / `eslint.config.*` — JavaScript/TypeScript lint rules
- `.prettierrc*` — formatting rules
- `checkstyle.xml` — Java style
- `.editorconfig` — universal formatting
- `sonar-project.properties` — SonarQube project config
- `pyproject.toml [tool.black]` / `.flake8` — Python style

### Step 6 — Generate Context Files

Create `{target-project}/CLAUDE.md` with:
- Project name and tech stack summary
- Source and test directory paths
- Test framework and naming conventions
- Code style rules summary
- Key dependencies
- Reference to ADLC: `> ADLC rules: [rules-of-engagement.md]({path-to-adlc}/rules-of-engagement.md)`

Create `{target-project}/.github/copilot-instructions.md` with the same content formatted for Copilot.

### Step 7 — Save Analysis Report
Save full analysis to `reports/repo-context/{project-name}-context.md` with:
- All discovered information from Steps 1–5
- File paths of generated context files
- Timestamp

## Output

```
reports/repo-context/{project-name}-context.md   ← detailed analysis
{target-project}/CLAUDE.md                        ← generated
{target-project}/.github/copilot-instructions.md ← generated
```

## Gate Check

Before marking complete, verify:
- [ ] Both output files generated
- [ ] Both reference ADLC `rules-of-engagement.md`
- [ ] Tech stack correctly identified
- [ ] Test patterns documented
- [ ] Analysis report saved

--- ✅ Repo Context complete ---
