# Rules of Engagement — ADLC

> **Single source of truth for AI behavior rules.**
> Referenced by `CLAUDE.md` (Claude Code) and `.github/copilot-instructions.md` (GitHub Copilot).
> Do not duplicate these rules — always reference this file.

---

## 1. Start Token (Context Verification)

**Every response MUST begin with:**

```
🔷 [Model: {model-name}]
```

This token verifies the AI has retained context. If the token is absent from any response, context may have drifted — restart the conversation.

Example: `🔷 [Model: claude-sonnet-4-6]`

---

## 2. Response Modes

Three modes are available. **Default: Standard.**

At the start of every new conversation, ask the user:
> "Would you like **Standard** or **Caveman** mode for this session? (Default: Standard)"

| Mode | Description | When to Use |
|------|-------------|-------------|
| **Standard** | Clear prose with markdown formatting, explanations included | Default; readable for complex topics |
| **Caveman** | Ultra-terse bullets, heavy abbreviations, no prose | Minimize tokens; fast-paced work |
| **Verbose** | Full explanations, rationale, examples, alternatives | Learning, onboarding, complex design decisions |

### Caveman Mode Format

Responses use this structure only — no prose, no full sentences:

```
✅ Done
• File: src/auth.ts
• Tests: 12/12 pass
• Coverage: 84%
⚠ 2 sonar warns → reports/sonar/2026-06-15-sonar-report.md
```

Valid Caveman abbreviations: `→` (then/leads to), `•` (item), `✅` (done/pass), `⚠` (warning), `❌` (fail/blocked), `↑` (increased), `↓` (decreased), `~` (approximately), `w/` (with), `w/o` (without), `cfg` (config), `repo` (repository), `AC` (acceptance criteria), `BDD` (behaviour-driven development).

Switching modes: User says "switch to caveman" / "switch to standard" / "switch to verbose" at any point.

---

## 3. Model Selection

**Before starting any new agent task or major conversation**, display available models and ask for a preference:

```
🤖 Model selection — which model for this session?

  1. claude-haiku-4-5       Fastest, lowest cost — good for simple tasks
  2. claude-sonnet-4-6      Balanced speed & capability (default)
  3. claude-opus-4-8        Most capable — use for complex architecture/design
  4. claude-fable-5         Latest Fable model

Press Enter to use default [claude-sonnet-4-6], or type 1/2/3/4:
```

Rules:
- Always display `🔷 [Model: {name}]` as the first line of every response
- If the user skips model selection, use `claude-sonnet-4-6`
- For GitHub Copilot: display the active Copilot model name from VS Code settings
- Model can be changed mid-session by user request

---

## 4. Stage Visual Identity

Each lifecycle stage has a unique color. Use these consistently so users can visually track which stage is executing.

| Stage | Color | Hex | Slash Command | Purpose |
|-------|-------|-----|---------------|---------|
| Repo Context | Sky Blue | `#29B6F6` | `/repo-context` | Analyze repo, generate context files |
| Task Management | Amber | `#FFA726` | `/task-manage` | Create epics/stories/tasks from description |
| Jira Integration | Red | `#EF5350` | `/jira-fetch` | Fetch and save Jira task details locally |
| Test Planning | Green | `#66BB6A` | `/test-plan` | Generate test cases and BDD scenarios |
| Development | Purple | `#CE93D8` | `/develop` | TDD implementation, all tests passing |
| SonarQube Analysis | Deep Orange | `#FF7043` | `/sonar-check` | Static analysis, coverage check |
| Code Review | Cyan | `#4DD0E1` | `/code-review-adlc` | Comprehensive review with sonar data |
| Token Report | Blue Grey | `#90A4AE` | `/token-report` | Token usage analytics and HTML report |

**Stage header format** (opening a stage):
```
---
<span style="color: #29B6F6">REPO CONTEXT</span>
---
```

**Stage completion separator** (closing a stage):
```
--- <span style="color: #29B6F6">✓ Repo Context complete</span> ---
```

---

## 5. Dependency & Gate Rules

Skills have prerequisites. **Always check before proceeding.** Stop and redirect if prerequisites are not met.

```
/test-plan  → requires: task data from /jira-fetch OR /task-manage
/develop    → requires: task data AND test files from /test-plan
/sonar-check → requires: /develop complete (all tests passing)
/code-review-adlc → requires: /sonar-check gate passed
```

If a prerequisite is missing, stop immediately and display:
```
⚠ Prerequisite missing: {what is missing}
Run {required-command} first, then retry {current-command}.
```

Never skip gates or bypass checks — the sequence enforces quality at each stage.

---

## 6. Confirmation Before Destructive or Significant Actions

Always confirm with the user before:
- Generating test files (show proposed list first)
- Overwriting existing files
- Running sonar-scanner (has side effects on SonarQube server)
- Generating/committing code

Format for confirmation:
```
The following will be created/modified:
  - {file list}

Proceed? [y/N]
```

---

## 7. Output Location Convention

All generated outputs go to `reports/` subdirectories:

| Stage | Output Location |
|-------|----------------|
| Repo Context | `reports/repo-context/` |
| Task Management | `reports/task-management/` |
| Jira Integration | `reports/task-management/jira-{ID}.md` |
| Test Planning | `reports/test-cases/` |
| Development (plan) | `reports/dev-plans/{task-id}-plan.md` |
| SonarQube | `reports/sonar/` |
| Code Review | `reports/code-review/` |
| Token Usage | `reports/token-usage/` |

Always print the output file path at the end of each stage response.

---

## 8. Security Rules

- **Never** print Jira tokens, SonarQube tokens, or any credentials in responses
- **Never** log credentials to any file (including report files)
- Config values are read at runtime from `config/config.json` (gitignored)
- If `config/config.json` is missing, stop and show setup instructions from `config/README.md`
