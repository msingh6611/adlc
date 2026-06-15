# ADLC — AI-Driven Development Lifecycle

A slash-command toolkit for **Claude Code** and **GitHub Copilot** that covers the full development cycle: repository analysis → task breakdown → Jira integration → test planning → TDD development → SonarQube analysis → code review → token reporting.

---

## What Is ADLC?

ADLC gives your AI assistant a structured, gated development workflow. Each stage has a dedicated slash command, produces saved outputs, and checks that its prerequisites were completed before it begins.

```
/repo-context  →  /jira-fetch (or /task-manage)  →  /test-plan
    →  /develop  →  /sonar-check  →  /code-review-adlc  →  /token-report
```

Every response starts with `🔷 [Model: name]` so you can verify the AI hasn't lost context mid-conversation.

---

## Prerequisites

| Requirement | Version | Notes |
|-------------|---------|-------|
| Node.js | 18+ | Required for sync and token scripts |
| Git | Any | Required for changed-file detection |
| Claude Code CLI | Latest | `npm install -g @anthropic-ai/claude-code` |
| VS Code + GitHub Copilot | Latest | Business tier or higher |
| SonarQube Scanner CLI | Any | `brew install sonar-scanner` or [download](https://docs.sonarqube.org/latest/analyzing-source-code/scanners/sonarscanner/) |
| Jira API token | — | See [Jira config setup](#jira-config-setup) |
| SonarQube token | — | See [SonarQube config setup](#sonarqube-config-setup) |

---

## Installation

### 1. Clone ADLC

```bash
git clone <this-repo-url> adlc
cd adlc
```

### 2. Run the setup script

**Windows (PowerShell):**
```powershell
.\scripts\setup.ps1 -ProjectPath C:\path\to\your\project
```

**Unix/Mac:**
```bash
chmod +x scripts/setup.sh
./scripts/setup.sh --project-path /path/to/your/project
```

The setup script:
- Syncs all skills from `prompts/`
- Copies `.claude/skills/` to your project (Claude Code slash commands)
- Copies `.github/agents/` to your project (Copilot slash commands)
- Copies `.github/copilot-instructions.md` to your project
- Creates/updates `CLAUDE.md` in your project
- Creates `reports/` directory structure
- Installs the token tracking script
- Prompts you to configure `config/config.json`
- Updates your `.gitignore`
- Configures the Claude Code Stop hook

### 3. Verify installation

Open your project in Claude Code and run `/repo-context`. You should see the 🔍 stage header and repository analysis output.

Open VS Code, open GitHub Copilot Chat, type `/` — you should see `/repo-context`, `/jira-fetch`, etc. in the list.

---

## Usage: Claude Code

### All Available Skills

| Command | Stage | What It Does |
|---------|-------|-------------|
| `/repo-context` | 🔍 | Analyze repo, generate context files for your project |
| `/task-manage "description"` | 📋 | Break down a feature into epics/stories/tasks |
| `/jira-fetch PROJ-123` | 🎫 | Fetch Jira task details, save locally |
| `/test-plan` | 🧪 | Generate and confirm test cases from task/Jira data |
| `/develop` | 💻 | TDD implementation — all tests must pass |
| `/sonar-check` | 🔬 | SonarQube analysis + quality gate |
| `/code-review-adlc` | 👀 | Code review with sonar and coverage data |
| `/token-report` | 📊 | HTML token usage report |

### Recommended Workflow

```bash
# Step 1 — Understand the repo (run once per project)
/repo-context

# Step 2a — If you have a Jira ticket
/jira-fetch PROJ-123

# Step 2b — If you don't have a Jira ticket
/task-manage "Add OAuth2 login with Google, rate-limited to 5 attempts/min"

# Step 3 — Plan and generate tests (confirms with you before creating files)
/test-plan

# Step 4 — Implement (TDD — makes all tests pass)
/develop

# Step 5 — Static analysis
/sonar-check

# Step 6 — Code review
/code-review-adlc

# Step 7 — Check token usage (optional, anytime)
/token-report
```

### Example Session Output

```
🔷 [Model: claude-sonnet-4-6]

---
🎫 JIRA INTEGRATION
---

Title:    Add OAuth2 login with Google
Status:   In Progress
Priority: High

Acceptance Criteria:
1. User can log in with Google OAuth2
2. Session token expires after 24 hours
3. Invalid credentials show a clear error message
4. Login is rate-limited to 5 attempts per minute

Saved to: reports/task-management/jira-PROJ-123.md

--- ✅ Jira Integration complete ---
```

---

## Usage: GitHub Copilot

### How to Access Agents

1. Open **Copilot Chat** in VS Code (Ctrl+Shift+I or the chat icon)
2. Type `/` to see all available agents
3. Select an agent (e.g., `/repo-context`) and press Enter

The same 8 stages are available as in Claude Code.

> **Note**: `.github/agents/` files are auto-generated. Do not edit them directly — edit `prompts/` and run `node scripts/sync-skills.js`.

### Copilot Tips

- Use `#file:reports/task-management/jira-PROJ-123.md` to reference saved Jira data in your message
- Use `#file:config/config.template.json` to show Copilot the config structure
- Agent outputs are the same as Claude Code — saved to `reports/`

---

## Modes

Control response verbosity at any time:

| Mode | Command | Output Style |
|------|---------|-------------|
| **Standard** (default) | "switch to standard" | Prose with markdown formatting |
| **Caveman** | "switch to caveman" | Ultra-terse bullets only |
| **Verbose** | "switch to verbose" | Full explanations with rationale |

**Caveman mode example:**
```
✅ Done
• File: src/auth/auth.service.ts
• Tests: 18/18 pass
• Coverage: 84%
⚠ 2 sonar warns → reports/sonar/2026-06-15-sonar-report.md
```

Set default mode in `config/config.json`:
```json
"preferences": { "defaultMode": "standard" }
```

---

## Model Selection

At the start of each session, the AI asks which model to use:

```
🤖 Model selection:
  1. claude-haiku-4-5    Fastest, lowest cost
  2. claude-sonnet-4-6   Balanced (default)
  3. claude-opus-4-8     Most capable
  4. claude-fable-5      Latest Fable model

Press Enter for default, or type 1/2/3/4:
```

The selected model is shown in every response: `🔷 [Model: claude-sonnet-4-6]`

---

## Skill Dependency Order

```
┌─────────────────┐
│  /repo-context  │  (optional but recommended first)
└────────┬────────┘
         │
    ┌────┴─────┐
    ▼          ▼
/jira-fetch  /task-manage
    └────┬─────┘
         ▼
   ┌─────────────┐
   │ /test-plan  │  ← blocks if no task data
   └──────┬──────┘
          ▼
   ┌─────────────┐
   │  /develop   │  ← blocks if no task data OR no tests
   └──────┬──────┘
          ▼
   ┌──────────────┐
   │ /sonar-check │  ← blocks if quality gate fails
   └──────┬───────┘
          ▼
   ┌────────────────────┐
   │ /code-review-adlc  │  ← blocks if Must-fix issues remain
   └──────┬─────────────┘
          ▼
   ┌───────────────┐
   │ /token-report │  (anytime)
   └───────────────┘
```

---

## Jira Config Setup

1. Go to [Atlassian API Tokens](https://id.atlassian.com/manage-profile/security/api-tokens)
2. Click **Create API token**, name it "ADLC", copy the token
3. Edit `config/config.json`:
   ```json
   "jira": {
     "url": "https://your-org.atlassian.net",
     "email": "you@your-org.com",
     "token": "your-api-token"
   }
   ```
4. Test: `/jira-fetch PROJ-1` (any valid ticket)

See `config/README.md` for full instructions.

---

## SonarQube Config Setup

1. Log in to your SonarQube server
2. Go to **My Account → Security → Generate Tokens**
3. Name it "ADLC", type "User Token", copy it
4. Find your project key on the SonarQube project page or URL
5. Edit `config/config.json`:
   ```json
   "sonarqube": {
     "url": "https://your-sonar-server.com",
     "token": "your-sonar-token",
     "projectKey": "your-project-key"
   }
   ```
6. Test: `/sonar-check` — it will verify API connectivity

---

## Token Reporting

**How it works**: A Claude Code `Stop` hook runs `reports/token-usage/track.js` after each session. It reads the session file from `~/.claude/`, extracts token counts, calculates estimated cost and cache savings, and appends to `reports/token-usage/usage-log.jsonl`.

**View report**: Run `/token-report` at any time to generate `reports/token-usage/report.html`.

Or generate directly:
```bash
node scripts/generate-html-report.js
# Then open: reports/token-usage/report.html
```

**What's tracked**: Input tokens, output tokens, cache write/read tokens, optimization %, estimated cost per model pricing.

---

## Keeping Copilot + Claude in Sync

All skill logic is in `prompts/`. After editing any prompt file:

```bash
# Regenerate both .claude/skills/ and .github/agents/
node scripts/sync-skills.js
# or: npm run sync

# Dry-run check (use in CI)
node scripts/sync-skills.js --check
# or: npm run sync:check
```

**CI gate** (optional): Add to your CI pipeline:
```yaml
- name: Check ADLC skills in sync
  run: node scripts/sync-skills.js --check
```

Generated files include `<!-- AUTO-GENERATED ... -->` warnings and checksums. The sync script warns before overwriting manually-edited generated files.

---

## Project Context Folder

Drop project-specific documents into `docs/project-context/`:
- PRDs and feature specs
- Architecture diagrams or descriptions
- Domain glossaries
- API specifications
- Business rules

Skills check this folder automatically and use relevant documents as context. Contents are gitignored — each developer keeps their own.

See `docs/project-context/README.md` for details.

---

## Updating ADLC

When new skill versions are available:

```bash
# In your ADLC clone:
git pull

# Re-run setup to update skills in your project:
./scripts/setup.ps1 -ProjectPath C:\path\to\project -Force   # Windows
./scripts/setup.sh --project-path /path/to/project --force   # Unix
```

---

## Troubleshooting

| Problem | Solution |
|---------|---------|
| `config/config.json not found` | Copy from `config/config.template.json` and fill in values |
| Jira 401 error | Check your Jira email and token in config.json |
| Jira 404 error | Verify the issue ID and Jira URL |
| Agent not appearing in Copilot `/` menu | Ensure `.github/agents/` exists in your project; reload VS Code window |
| `sonar-scanner: command not found` | Install sonar-scanner CLI, add to PATH |
| SonarQube analysis timeout | Increase polling timeout in the skill; check SonarQube server status |
| Token tracker script not firing | Verify `Stop` hook is in `.claude/settings.json`; check Node.js is on PATH |
| `sync-skills.js` warns about manual edits | You edited a generated file — edit `prompts/` instead and re-run sync |
| Tests passing before implementation | Check you're in the right project directory |

---

## Contributing

1. Edit `prompts/{skill}.md` — this is the single source of truth
2. Run `node scripts/sync-skills.js` to regenerate outputs
3. Test the skill in both Claude Code (`/{skill}`) and Copilot Chat (`/{agent}`)
4. Update this README if the skill's behaviour or interface changes
5. Submit a PR

Do **not** edit `.claude/skills/` or `.github/agents/` directly — changes will be overwritten by the next sync.

---

## Architecture

See `docs/adrs/001-adlc-architecture.md` for recorded design decisions.

```
prompts/           Single source for all skill logic
  ├── repo-context.md
  ├── task-manage.md
  ├── jira-fetch.md
  ├── test-plan.md
  ├── develop.md
  ├── sonar-check.md
  ├── code-review.md
  └── token-report.md

.claude/skills/    AUTO-GENERATED → Claude Code slash commands
.github/agents/    AUTO-GENERATED → Copilot Chat slash commands

config/
  config.template.json   Committed, no secrets
  config.json            Gitignored, your credentials

reports/           AI-generated outputs
  repo-context/
  task-management/
  test-cases/
  sonar/
  code-review/
  token-usage/
    track.js             Stop hook script
    usage-log.jsonl      Gitignored, session records
    report.html          Generated HTML report

scripts/
  sync-skills.js          Copilot ↔ Claude sync
  setup.ps1               Windows installer
  setup.sh                Unix installer
  generate-html-report.js HTML report generator

rules-of-engagement.md   Start token, modes, stage colors, gate rules
CLAUDE.md                Claude Code project config
.github/copilot-instructions.md  Copilot project config
```
