# setup.ps1 -- Install ADLC skills into a target project (Windows)
#
# Usage:
#   .\setup.ps1 -ProjectPath C:\path\to\your\project
#   .\setup.ps1 -ProjectPath C:\path\to\your\project -Force

param(
    [Parameter(Mandatory=$true)]
    [string]$ProjectPath,

    [Parameter(Mandatory=$false)]
    [switch]$Force
)

$ADLC_ROOT = Split-Path -Parent $PSScriptRoot
$ErrorActionPreference = "Stop"

# --- Colors ------------------------------------------------------------------
function Write-Header($msg) { Write-Host "`n$msg" -ForegroundColor Cyan }
function Write-Ok($msg)     { Write-Host "  ✅ $msg" -ForegroundColor Green }
function Write-Warn($msg)   { Write-Host "  ⚠  $msg" -ForegroundColor Yellow }
function Write-Fail($msg)   { Write-Host "  ❌ $msg" -ForegroundColor Red }
function Write-Info($msg)   { Write-Host "  -> $msg" -ForegroundColor White }

# --- Prerequisites -----------------------------------------------------------
Write-Header "ADLC Setup -- Checking prerequisites..."

# Check Node.js
try {
    $nodeVersion = & node --version 2>&1
    Write-Ok "Node.js: $nodeVersion"
} catch {
    Write-Fail "Node.js not found. Install from https://nodejs.org (v18+)"
    exit 1
}

# Check project path exists
if (-not (Test-Path $ProjectPath)) {
    Write-Fail "Project path not found: $ProjectPath"
    exit 1
}
Write-Ok "Project path: $ProjectPath"

# --- Sync skills from prompts -------------------------------------------------
Write-Header "Syncing skills from prompts/..."
Push-Location $ADLC_ROOT
try {
    & node scripts/sync-skills.js
    if ($LASTEXITCODE -ne 0) { throw "sync-skills.js failed" }
    Write-Ok "Skills synced"
} finally {
    Pop-Location
}

# --- Copy Claude Code skills --------------------------------------------------
Write-Header "Installing Claude Code skills..."
$claudeSkillsSrc = Join-Path $ADLC_ROOT ".claude\skills"
$claudeSkillsDst = Join-Path $ProjectPath ".claude\skills"

if (-not (Test-Path $claudeSkillsDst)) {
    New-Item -ItemType Directory -Path $claudeSkillsDst -Force | Out-Null
}

$skillFiles = Get-ChildItem $claudeSkillsSrc -Filter "*.md"
foreach ($file in $skillFiles) {
    $dst = Join-Path $claudeSkillsDst $file.Name
    if ((Test-Path $dst) -and -not $Force) {
        Write-Warn "Exists (skipping): .claude/skills/$($file.Name) -- use -Force to overwrite"
    } else {
        Copy-Item $file.FullName $dst -Force
        Write-Ok "Installed: .claude/skills/$($file.Name)"
    }
}

# --- Copy GitHub Copilot agents -----------------------------------------------
Write-Header "Installing GitHub Copilot agents..."
$copilotSrc = Join-Path $ADLC_ROOT ".github\agents"
$copilotDst = Join-Path $ProjectPath ".github\agents"

if (-not (Test-Path $copilotDst)) {
    New-Item -ItemType Directory -Path $copilotDst -Force | Out-Null
}

$agentFiles = Get-ChildItem $copilotSrc -Filter "*.md"
foreach ($file in $agentFiles) {
    $dst = Join-Path $copilotDst $file.Name
    if ((Test-Path $dst) -and -not $Force) {
        Write-Warn "Exists (skipping): .github/agents/$($file.Name) -- use -Force to overwrite"
    } else {
        Copy-Item $file.FullName $dst -Force
        Write-Ok "Installed: .github/agents/$($file.Name)"
    }
}

# --- Copy copilot-instructions.md ---------------------------------------------
Write-Header "Installing Copilot instructions..."
$copilotInstrSrc = Join-Path $ADLC_ROOT ".github\copilot-instructions.md"
$githubDst = Join-Path $ProjectPath ".github"

if (-not (Test-Path $githubDst)) {
    New-Item -ItemType Directory -Path $githubDst -Force | Out-Null
}

$copilotInstrDst = Join-Path $githubDst "copilot-instructions.md"
if ((Test-Path $copilotInstrDst) -and -not $Force) {
    Write-Warn ".github/copilot-instructions.md already exists -- use -Force to overwrite"
} else {
    Copy-Item $copilotInstrSrc $copilotInstrDst -Force
    Write-Ok "Installed: .github/copilot-instructions.md"
}

# --- Copy rules-of-engagement.md ----------------------------------------------
Write-Header "Installing rules-of-engagement.md..."
$roeSrc = Join-Path $ADLC_ROOT "rules-of-engagement.md"
$roeDst = Join-Path $ProjectPath "rules-of-engagement.md"

if ((Test-Path $roeDst) -and -not $Force) {
    Write-Warn "rules-of-engagement.md already exists -- use -Force to overwrite"
} else {
    Copy-Item $roeSrc $roeDst -Force
    Write-Ok "Installed: rules-of-engagement.md"
}

# --- Create/merge CLAUDE.md ---------------------------------------------------
Write-Header "Setting up CLAUDE.md..."
$claudeMdDst = Join-Path $ProjectPath "CLAUDE.md"
$claudeMdSrc = Join-Path $ADLC_ROOT "CLAUDE.md"

if (Test-Path $claudeMdDst) {
    Write-Warn "CLAUDE.md already exists in the project."
    Write-Info "Checking if ADLC reference is present..."
    $existing = Get-Content $claudeMdDst -Raw
    if ($existing -notmatch "rules-of-engagement") {
        Write-Info "Adding ADLC reference to existing CLAUDE.md..."
        $adlcRef = "`n`n---`n`n> **Behavior rules**: [rules-of-engagement.md](./rules-of-engagement.md)`n> Read that file first -- it defines start tokens, modes, stage colors, gate rules, and output conventions.`n"
        Add-Content $claudeMdDst $adlcRef
        Write-Ok "ADLC reference added to existing CLAUDE.md"
    } else {
        Write-Ok "ADLC reference already present in CLAUDE.md"
    }
} else {
    Copy-Item $claudeMdSrc $claudeMdDst
    Write-Ok "CLAUDE.md created"
}

# --- Create reports directory structure ---------------------------------------
Write-Header "Creating reports directory structure..."
$reportDirs = @(
    "reports\repo-context",
    "reports\task-management",
    "reports\test-cases",
    "reports\dev-plans",
    "reports\sonar",
    "reports\code-review",
    "reports\token-usage"
)

foreach ($dir in $reportDirs) {
    $fullPath = Join-Path $ProjectPath $dir
    if (-not (Test-Path $fullPath)) {
        New-Item -ItemType Directory -Path $fullPath -Force | Out-Null
        # Create .gitkeep so directory is tracked by git
        New-Item -ItemType File -Path (Join-Path $fullPath ".gitkeep") -Force | Out-Null
    }
    Write-Ok "Ready: $dir"
}

# --- Copy token tracking script -----------------------------------------------
Write-Header "Installing token tracking script..."
$trackSrc = Join-Path $ADLC_ROOT "reports\token-usage\track.js"
$trackDst = Join-Path $ProjectPath "reports\token-usage\track.js"

if (Test-Path $trackSrc) {
    Copy-Item $trackSrc $trackDst -Force
    Write-Ok "Token tracker installed: reports/token-usage/track.js"
}

$reportScriptSrc = Join-Path $ADLC_ROOT "scripts\generate-html-report.js"
$reportScriptDst = Join-Path $ProjectPath "scripts\generate-html-report.js"

if (Test-Path $reportScriptSrc) {
    $scriptDir = Join-Path $ProjectPath "scripts"
    if (-not (Test-Path $scriptDir)) {
        New-Item -ItemType Directory -Path $scriptDir -Force | Out-Null
    }
    Copy-Item $reportScriptSrc $reportScriptDst -Force
    Write-Ok "HTML report generator installed: scripts/generate-html-report.js"
}

# --- Configure Jira & SonarQube -----------------------------------------------
Write-Header "Configuration setup..."
$configDir = Join-Path $ProjectPath "config"
$configJson = Join-Path $configDir "config.json"
$configTemplate = Join-Path $ADLC_ROOT "config\config.template.json"
$configReadme = Join-Path $ADLC_ROOT "config\README.md"

if (-not (Test-Path $configDir)) {
    New-Item -ItemType Directory -Path $configDir -Force | Out-Null
}

# Copy README
$configReadmeDst = Join-Path $configDir "README.md"
if (-not (Test-Path $configReadmeDst)) {
    Copy-Item $configReadme $configReadmeDst
}

# Copy template
$configTemplateDst = Join-Path $configDir "config.template.json"
if (-not (Test-Path $configTemplateDst)) {
    Copy-Item $configTemplate $configTemplateDst
}

if (Test-Path $configJson) {
    Write-Ok "config/config.json already exists"
} else {
    Write-Warn "config/config.json not found -- creating from template"
    Copy-Item $configTemplate $configJson

    Write-Host "`n  Would you like to configure Jira and SonarQube now? [y/N] " -NoNewline -ForegroundColor Yellow
    $response = Read-Host
    if ($response -match "^[Yy]") {
        Write-Host "`n  Jira Configuration" -ForegroundColor Cyan
        Write-Host "  -----------------"
        Write-Host "  Jira URL (e.g. https://your-org.atlassian.net): " -NoNewline
        $jiraUrl = Read-Host
        Write-Host "  Jira email: " -NoNewline
        $jiraEmail = Read-Host
        Write-Host "  Jira API token: " -NoNewline
        $jiraToken = Read-Host -AsSecureString
        $jiraTokenPlain = [Runtime.InteropServices.Marshal]::PtrToStringAuto(
            [Runtime.InteropServices.Marshal]::SecureStringToBSTR($jiraToken))

        Write-Host "`n  SonarQube Configuration" -ForegroundColor Cyan
        Write-Host "  -----------------------"
        Write-Host "  SonarQube URL (e.g. https://your-sonar-server.com): " -NoNewline
        $sonarUrl = Read-Host
        Write-Host "  SonarQube token: " -NoNewline
        $sonarToken = Read-Host -AsSecureString
        $sonarTokenPlain = [Runtime.InteropServices.Marshal]::PtrToStringAuto(
            [Runtime.InteropServices.Marshal]::SecureStringToBSTR($sonarToken))
        Write-Host "  SonarQube project key: " -NoNewline
        $sonarProjectKey = Read-Host

        $config = @{
            jira = @{
                url = $jiraUrl
                email = $jiraEmail
                token = $jiraTokenPlain
            }
            sonarqube = @{
                url = $sonarUrl
                token = $sonarTokenPlain
                projectKey = $sonarProjectKey
            }
            preferences = @{
                defaultModel = "claude-sonnet-4-6"
                defaultMode = "standard"
                coverageThreshold = 80
            }
        }
        $config | ConvertTo-Json -Depth 3 | Set-Content $configJson -Encoding utf8
        Write-Ok "config/config.json configured"
    } else {
        Write-Warn "Skipped -- edit config/config.json manually before using /jira-fetch or /sonar-check"
        Write-Info "See config/README.md for setup instructions"
    }
}

# --- Update .gitignore --------------------------------------------------------
Write-Header "Checking .gitignore..."
$gitignorePath = Join-Path $ProjectPath ".gitignore"
$requiredEntries = @("config/config.json", "reports/token-usage/usage-log.jsonl")

if (Test-Path $gitignorePath) {
    $gitignoreContent = Get-Content $gitignorePath -Raw
    $toAdd = $requiredEntries | Where-Object { $gitignoreContent -notmatch [regex]::Escape($_) }
    if ($toAdd.Count -gt 0) {
        Add-Content $gitignorePath "`n# ADLC -- secrets and generated outputs"
        foreach ($entry in $toAdd) {
            Add-Content $gitignorePath $entry
            Write-Ok "Added to .gitignore: $entry"
        }
    } else {
        Write-Ok ".gitignore already covers ADLC entries"
    }
} else {
    Write-Warn ".gitignore not found -- create one and add:"
    foreach ($entry in $requiredEntries) {
        Write-Info "  $entry"
    }
}

# --- Configure Stop hook ------------------------------------------------------
Write-Header "Configuring Claude Code Stop hook..."
$claudeSettingsSrc = Join-Path $ADLC_ROOT ".claude\settings.json"
$claudeSettingsDstDir = Join-Path $ProjectPath ".claude"
$claudeSettingsDst = Join-Path $claudeSettingsDstDir "settings.json"

if (-not (Test-Path $claudeSettingsDstDir)) {
    New-Item -ItemType Directory -Path $claudeSettingsDstDir -Force | Out-Null
}

if (Test-Path $claudeSettingsDst) {
    Write-Warn ".claude/settings.json already exists -- check manually that Stop hook is configured"
    Write-Info "Required hook content available at: $claudeSettingsSrc"
} else {
    Copy-Item $claudeSettingsSrc $claudeSettingsDst
    Write-Ok "Stop hook configured in .claude/settings.json"
}

# --- Done ---------------------------------------------------------------------
Write-Host "`n==============================================" -ForegroundColor Green
Write-Host "✅ ADLC setup complete!" -ForegroundColor Green
Write-Host "==============================================`n" -ForegroundColor Green
Write-Host "Next steps:" -ForegroundColor Cyan
Write-Host "  1. Fill in config/config.json with Jira and SonarQube credentials"
Write-Host "     (see config/README.md for instructions)"
Write-Host "  2. Open the project in Claude Code or VS Code with GitHub Copilot"
Write-Host "  3. Run /repo-context to analyze the project"
Write-Host "  4. Type / in Copilot Chat to see available agents"
Write-Host ""
Write-Host "Skills installed in: $ProjectPath" -ForegroundColor Gray
Write-Host "ADLC source:         $ADLC_ROOT" -ForegroundColor Gray
Write-Host ""
