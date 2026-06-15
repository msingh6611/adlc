#!/usr/bin/env bash
# setup.sh — Install ADLC skills into a target project (Unix/Mac)
#
# Usage:
#   ./scripts/setup.sh --project-path /path/to/your/project
#   ./scripts/setup.sh --project-path /path/to/your/project --force

set -euo pipefail

ADLC_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PROJECT_PATH=""
FORCE=false

# ─── Parse args ──────────────────────────────────────────────────────────────
while [[ $# -gt 0 ]]; do
  case $1 in
    --project-path|-p) PROJECT_PATH="$2"; shift 2 ;;
    --force|-f)        FORCE=true; shift ;;
    *) echo "Unknown arg: $1"; exit 1 ;;
  esac
done

if [[ -z "$PROJECT_PATH" ]]; then
  echo "Usage: ./scripts/setup.sh --project-path /path/to/project [--force]"
  exit 1
fi

# ─── Colors ──────────────────────────────────────────────────────────────────
GREEN='\033[0;32m'; YELLOW='\033[1;33m'; RED='\033[0;31m'; CYAN='\033[0;36m'; RESET='\033[0m'
ok()   { echo -e "  ${GREEN}✅ $1${RESET}"; }
warn() { echo -e "  ${YELLOW}⚠  $1${RESET}"; }
fail() { echo -e "  ${RED}❌ $1${RESET}"; exit 1; }
info() { echo -e "  → $1"; }
header() { echo -e "\n${CYAN}$1${RESET}"; }

# ─── Prerequisites ───────────────────────────────────────────────────────────
header "ADLC Setup — Checking prerequisites..."

if ! command -v node &>/dev/null; then
  fail "Node.js not found. Install from https://nodejs.org (v18+)"
fi
ok "Node.js: $(node --version)"

if [[ ! -d "$PROJECT_PATH" ]]; then
  fail "Project path not found: $PROJECT_PATH"
fi
ok "Project path: $PROJECT_PATH"

# ─── Sync skills ─────────────────────────────────────────────────────────────
header "Syncing skills from prompts/..."
cd "$ADLC_ROOT"
node scripts/sync-skills.js
ok "Skills synced"

# ─── Copy Claude Code skills ─────────────────────────────────────────────────
header "Installing Claude Code skills..."
CLAUDE_SKILLS_DST="$PROJECT_PATH/.claude/skills"
mkdir -p "$CLAUDE_SKILLS_DST"

for file in "$ADLC_ROOT/.claude/skills/"*.md; do
  name=$(basename "$file")
  dst="$CLAUDE_SKILLS_DST/$name"
  if [[ -f "$dst" && "$FORCE" == "false" ]]; then
    warn "Exists (skipping): .claude/skills/$name — use --force to overwrite"
  else
    cp "$file" "$dst"
    ok "Installed: .claude/skills/$name"
  fi
done

# ─── Copy GitHub Copilot agents ──────────────────────────────────────────────
header "Installing GitHub Copilot agents..."
COPILOT_AGENTS_DST="$PROJECT_PATH/.github/agents"
mkdir -p "$COPILOT_AGENTS_DST"

for file in "$ADLC_ROOT/.github/agents/"*.md; do
  name=$(basename "$file")
  dst="$COPILOT_AGENTS_DST/$name"
  if [[ -f "$dst" && "$FORCE" == "false" ]]; then
    warn "Exists (skipping): .github/agents/$name — use --force to overwrite"
  else
    cp "$file" "$dst"
    ok "Installed: .github/agents/$name"
  fi
done

# ─── Copy copilot-instructions.md ────────────────────────────────────────────
header "Installing Copilot instructions..."
mkdir -p "$PROJECT_PATH/.github"
COPILOT_INSTR_DST="$PROJECT_PATH/.github/copilot-instructions.md"

if [[ -f "$COPILOT_INSTR_DST" && "$FORCE" == "false" ]]; then
  warn ".github/copilot-instructions.md already exists — use --force to overwrite"
else
  cp "$ADLC_ROOT/.github/copilot-instructions.md" "$COPILOT_INSTR_DST"
  ok "Installed: .github/copilot-instructions.md"
fi

# ─── Create/merge CLAUDE.md ──────────────────────────────────────────────────
header "Setting up CLAUDE.md..."
CLAUDE_MD_DST="$PROJECT_PATH/CLAUDE.md"

if [[ -f "$CLAUDE_MD_DST" ]]; then
  warn "CLAUDE.md already exists in the project"
  if ! grep -q "rules-of-engagement" "$CLAUDE_MD_DST"; then
    info "Adding ADLC reference to existing CLAUDE.md..."
    cat >> "$CLAUDE_MD_DST" <<EOF


---

> **ADLC Skills available** — see [ADLC CLAUDE.md]($ADLC_ROOT/CLAUDE.md)
> **Behavior rules** — see [rules-of-engagement.md]($ADLC_ROOT/rules-of-engagement.md)
EOF
    ok "ADLC reference added to existing CLAUDE.md"
  else
    ok "ADLC reference already present in CLAUDE.md"
  fi
else
  cp "$ADLC_ROOT/CLAUDE.md" "$CLAUDE_MD_DST"
  ok "CLAUDE.md created"
fi

# ─── Create reports directory structure ──────────────────────────────────────
header "Creating reports directory structure..."
for dir in repo-context task-management test-cases sonar code-review token-usage; do
  full_path="$PROJECT_PATH/reports/$dir"
  mkdir -p "$full_path"
  touch "$full_path/.gitkeep"
  ok "Ready: reports/$dir"
done

# ─── Copy token tracking script ──────────────────────────────────────────────
header "Installing token tracking script..."
TRACK_SRC="$ADLC_ROOT/reports/token-usage/track.js"
TRACK_DST="$PROJECT_PATH/reports/token-usage/track.js"
if [[ -f "$TRACK_SRC" ]]; then
  cp "$TRACK_SRC" "$TRACK_DST"
  ok "Token tracker installed: reports/token-usage/track.js"
fi

REPORT_SCRIPT_SRC="$ADLC_ROOT/scripts/generate-html-report.js"
if [[ -f "$REPORT_SCRIPT_SRC" ]]; then
  mkdir -p "$PROJECT_PATH/scripts"
  cp "$REPORT_SCRIPT_SRC" "$PROJECT_PATH/scripts/generate-html-report.js"
  ok "HTML report generator installed: scripts/generate-html-report.js"
fi

# ─── Config setup ────────────────────────────────────────────────────────────
header "Configuration setup..."
CONFIG_DIR="$PROJECT_PATH/config"
CONFIG_JSON="$CONFIG_DIR/config.json"
mkdir -p "$CONFIG_DIR"

cp "$ADLC_ROOT/config/config.template.json" "$CONFIG_DIR/config.template.json"
cp "$ADLC_ROOT/config/README.md" "$CONFIG_DIR/README.md"

if [[ -f "$CONFIG_JSON" ]]; then
  ok "config/config.json already exists"
else
  warn "config/config.json not found — creating from template"
  cp "$ADLC_ROOT/config/config.template.json" "$CONFIG_JSON"

  read -rp "  Would you like to configure Jira and SonarQube now? [y/N] " response
  if [[ "$response" =~ ^[Yy]$ ]]; then
    echo ""
    echo -e "  ${CYAN}Jira Configuration${RESET}"
    read -rp "  Jira URL (e.g. https://your-org.atlassian.net): " JIRA_URL
    read -rp "  Jira email: " JIRA_EMAIL
    read -rsp "  Jira API token: " JIRA_TOKEN; echo ""

    echo ""
    echo -e "  ${CYAN}SonarQube Configuration${RESET}"
    read -rp "  SonarQube URL (e.g. https://your-sonar-server.com): " SONAR_URL
    read -rsp "  SonarQube token: " SONAR_TOKEN; echo ""
    read -rp "  SonarQube project key: " SONAR_KEY

    cat > "$CONFIG_JSON" <<EOF
{
  "jira": {
    "url": "$JIRA_URL",
    "email": "$JIRA_EMAIL",
    "token": "$JIRA_TOKEN"
  },
  "sonarqube": {
    "url": "$SONAR_URL",
    "token": "$SONAR_TOKEN",
    "projectKey": "$SONAR_KEY"
  },
  "preferences": {
    "defaultModel": "claude-sonnet-4-6",
    "defaultMode": "standard",
    "coverageThreshold": 80
  }
}
EOF
    ok "config/config.json configured"
  else
    warn "Skipped — edit config/config.json manually before using /jira-fetch or /sonar-check"
    info "See config/README.md for instructions"
  fi
fi

# ─── Update .gitignore ───────────────────────────────────────────────────────
header "Checking .gitignore..."
GITIGNORE="$PROJECT_PATH/.gitignore"
if [[ -f "$GITIGNORE" ]]; then
  NEED_ADD=()
  for entry in "config/config.json" "reports/token-usage/usage-log.jsonl"; do
    if ! grep -qF "$entry" "$GITIGNORE"; then
      NEED_ADD+=("$entry")
    fi
  done
  if [[ ${#NEED_ADD[@]} -gt 0 ]]; then
    echo "" >> "$GITIGNORE"
    echo "# ADLC — secrets and generated outputs" >> "$GITIGNORE"
    for entry in "${NEED_ADD[@]}"; do
      echo "$entry" >> "$GITIGNORE"
      ok "Added to .gitignore: $entry"
    done
  else
    ok ".gitignore already covers ADLC entries"
  fi
else
  warn ".gitignore not found — create one and add: config/config.json"
fi

# ─── Configure Stop hook ─────────────────────────────────────────────────────
header "Configuring Claude Code Stop hook..."
CLAUDE_SETTINGS_DST_DIR="$PROJECT_PATH/.claude"
CLAUDE_SETTINGS_DST="$CLAUDE_SETTINGS_DST_DIR/settings.json"
mkdir -p "$CLAUDE_SETTINGS_DST_DIR"

if [[ -f "$CLAUDE_SETTINGS_DST" ]]; then
  warn ".claude/settings.json already exists — check manually that Stop hook is configured"
  info "Required hook content available at: $ADLC_ROOT/.claude/settings.json"
else
  cp "$ADLC_ROOT/.claude/settings.json" "$CLAUDE_SETTINGS_DST"
  ok "Stop hook configured in .claude/settings.json"
fi

# ─── Done ────────────────────────────────────────────────────────────────────
echo ""
echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
echo -e "${GREEN}✅ ADLC setup complete!${RESET}"
echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
echo ""
echo "Next steps:"
echo "  1. Fill in config/config.json with Jira and SonarQube credentials"
echo "     (see config/README.md for instructions)"
echo "  2. Open the project in Claude Code or VS Code with GitHub Copilot"
echo "  3. Run /repo-context to analyze the project"
echo "  4. Type / in Copilot Chat to see available agents"
echo ""
echo "Skills installed in: $PROJECT_PATH"
echo "ADLC source:         $ADLC_ROOT"
echo ""
