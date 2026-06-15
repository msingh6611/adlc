# Config Setup Guide

## Overview

`config/config.json` stores credentials for Jira and SonarQube. It is gitignored — never committed to the repository.

## Setup Steps

### 1. Create config.json

Copy the template and fill in your values:

```bash
# Windows
copy config\config.template.json config\config.json

# Unix/Mac
cp config/config.template.json config/config.json
```

### 2. Configure Jira

**Get your Jira API token:**
1. Go to: https://id.atlassian.com/manage-profile/security/api-tokens
2. Click **Create API token**
3. Name it (e.g., "ADLC") and copy the token

**Fill in config.json:**
```json
"jira": {
  "url": "https://your-org.atlassian.net",   ← your Jira cloud URL
  "email": "you@your-org.com",               ← your Atlassian account email
  "token": "paste-your-api-token-here"
}
```

**Test:** Run `/jira-fetch PROJ-1` (use any real ticket ID) — if data loads, you're set.

### 3. Configure SonarQube

**Get your SonarQube token:**
1. Log in to your SonarQube instance
2. Go to: My Account → Security → Generate Tokens
3. Name it "ADLC", select "User Token", copy it

**Find your project key:**
- On your project's SonarQube page, the key is in the URL or under Project Information

**Fill in config.json:**
```json
"sonarqube": {
  "url": "https://your-sonar-server.com",    ← your SonarQube server URL
  "token": "paste-your-sonar-token-here",
  "projectKey": "your-project-key"
}
```

**Test:** Run `/sonar-check` — it will call the SonarQube API to verify connectivity.

### 4. Preferences

```json
"preferences": {
  "defaultModel": "claude-sonnet-4-6",   ← default AI model
  "defaultMode": "standard",             ← "standard" or "caveman"
  "coverageThreshold": 80               ← minimum test coverage % required
}
```

## Security Notes

- `config/config.json` is in `.gitignore` — it will not be committed
- Verify it's excluded before any `git add` or `git commit`
- For CI/CD pipelines, use environment variables or secrets management instead of config.json
- Never share or paste your tokens in chat, code comments, or log files

## Team Setup

Each team member must create their own `config/config.json`. Tokens are personal credentials tied to individual Atlassian and SonarQube accounts. Share the template, not the filled-in file.
