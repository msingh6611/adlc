# ADR 001 — ADLC Architecture

**Status**: Accepted
**Date**: 2026-06-15

## Context

Building a multi-tool AI-driven development lifecycle (ADLC) toolkit that works with both Claude Code (slash-command skills) and GitHub Copilot (VS Code chat agents). The solution must be:
- Installable by multiple team members with minimal setup
- Secure (no credentials in the repository)
- Maintainable (single source of truth for skill logic)
- Extensible (new stages can be added without rework)

## Decisions

### 1. Single-source skill content in `prompts/`

**Decision**: All skill logic lives in `prompts/*.md`. A sync script (`scripts/sync-skills.js`) generates both `.claude/skills/` and `.github/agents/` from these source files.

**Why**: Maintaining identical logic in two places leads to drift. A single source with code generation ensures both tools always have the same behaviour. Generated files include a checksum comment so manual edits are detected.

**Alternative rejected**: Maintaining `.claude/skills/` as source and `.github/agents/` as derived — rejected because it privileges one tool over the other.

### 2. `.github/agents/*.md` for GitHub Copilot slash commands

**Decision**: Custom agents for GitHub Copilot are defined as markdown files in `.github/agents/`. These appear as slash commands when users type `/` in VS Code Copilot Chat.

**Why**: Confirmed by user testing — VS Code Copilot Chat reads agent definitions from `.github/agents/` and surfaces them as slash commands. No private extension or marketplace listing required on Business tier.

**Alternative rejected**: Prompt template files dragged into chat — poorer UX, no slash command discoverability.

### 3. `config/config.json` for credentials (gitignored)

**Decision**: Jira and SonarQube credentials are stored in `config/config.json` which is gitignored. A committed `config/config.template.json` shows the required structure without secrets.

**Why**: Simplest secure approach that doesn't require OS keychain integration or environment variable management scripts. Easy for any team member to set up.

**Alternative rejected**: `.env` files — already denied globally in Claude Code settings. OS keychain — too complex for cross-platform setup. CI/CD secrets manager — out of scope for local development use.

### 4. Node.js scripts for token tracking and sync

**Decision**: `scripts/sync-skills.js`, `reports/token-usage/track.js`, and `scripts/generate-html-report.js` are Node.js scripts with zero external dependencies.

**Why**: Node.js is available on all platforms where VS Code runs. Zero dependencies avoids npm install friction and supply chain risk. Standard library (`fs`, `crypto`, `path`) is sufficient for all use cases.

### 5. Gate checks enforced within skill instructions

**Decision**: Each skill's markdown instructions include an explicit dependency guard section that the AI must check before proceeding.

**Why**: Dependency enforcement in the skill prompt (rather than a separate orchestration layer) keeps the solution simple — no additional tooling required. The AI reads and follows the guard instructions reliably.

**Trade-off**: If the AI skips the guard, nothing blocks it at the system level. Mitigated by explicit, prominent guard formatting in prompts.

### 6. `reports/` as output directory, mostly gitignored

**Decision**: All AI-generated outputs go to `reports/{stage}/`. Most are gitignored except test plan summaries and task management files (which are useful to share).

**Why**: Keeps generated content separate from source content. Gitignoring token logs and HTML reports prevents large, frequently-changing files from polluting git history.

### 7. SonarQube polled via REST API (not CI/CD webhook)

**Decision**: The sonar-check skill runs sonar-scanner locally and polls the SonarQube REST API for analysis completion, rather than relying on a CI/CD webhook.

**Why**: Works without CI/CD pipeline configuration. Any developer can run SonarQube analysis locally without DevOps involvement. Suitable for development-time quality checks.

**Trade-off**: Requires sonar-scanner CLI installed locally. Mitigated by clear prerequisite check in the skill.

### 8. Clone + setup script installation approach

**Decision**: Teams clone this repo once and run `setup.ps1` or `setup.sh` to install skills into their project. Updates are done by re-running the setup script.

**Why**: Simple, transparent, no package registry dependency. Works offline. Compatible with enterprise environments that restrict npm/pip registry access.

**Alternative rejected**: Git submodule — complex merge conflicts and update workflow. npm package — requires publishing and registry access.

## Consequences

- All developers need Node.js 18+ installed
- Editing skills requires running `sync-skills.js` — documented prominently in README and CLAUDE.md
- Generated files have auto-generated warnings to prevent accidental manual edits
- Adding a new skill stage requires: creating `prompts/{name}.md`, running sync, updating README and CLAUDE.md skill tables
