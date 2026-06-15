<!--
name: jira-fetch
description: Fetch Jira task details via REST API and save locally for use by other ADLC skills
stage: Jira Integration [#EF5350 Red]
command: /jira-fetch
-->

---
<span style="color: #EF5350">JIRA INTEGRATION</span>
---

## Purpose

Retrieve a Jira issue's full details — summary, description, acceptance criteria, subtasks, priority, sprint, and labels — using the Jira REST API. Save the details locally so `/test-plan` and `/develop` can use them without requiring a Jira connection later.

## When to Use

Run this when you have a Jira ticket ID and want to base your test plan and development on the Jira requirements. This is the primary alternative to `/task-manage`.

## Input

```
/jira-fetch PROJ-123
```

If no ID is provided, ask: "Please provide the Jira issue ID (e.g., PROJ-123):"

## Prerequisites

- `config/config.json` must exist with valid Jira credentials
- If missing: stop and show the contents of `config/README.md` for setup instructions

## Security Rules

- Read `jiraUrl`, `jiraEmail`, `jiraToken` from `config/config.json` at runtime
- **Never** display the token in output
- **Never** write the token to any file
- Pass the token only as an HTTP Authorization header

## Process

### Step 1 — Load Config
Read `config/config.json`. If file does not exist:
```
❌ config/config.json not found.
See config/README.md for setup instructions.
```
Stop — do not proceed.

### Step 2 — Fetch Issue
Call the Jira REST API:
```
GET {jiraUrl}/rest/api/3/issue/{JIRA-ID}?expand=renderedFields,names
Authorization: Basic base64({email}:{token})
Content-Type: application/json
```

Handle errors:
- `401` → "Authentication failed. Check your Jira email and token in config/config.json"
- `403` → "Access denied. Ensure your token has read access to this project"
- `404` → "Issue {JIRA-ID} not found. Check the issue ID and Jira URL"
- Network error → "Cannot reach Jira at {jiraUrl}. Check the URL and your network"

### Step 3 — Extract Data
Extract from the API response:
- **Summary**: `fields.summary`
- **Description**: `fields.description` (Atlassian Document Format — convert to plain text)
- **Status**: `fields.status.name`
- **Priority**: `fields.priority.name`
- **Assignee**: `fields.assignee.displayName`
- **Sprint**: `fields.sprint.name` (if available)
- **Labels**: `fields.labels`
- **Subtasks**: `fields.subtasks[].fields.summary` + status for each
- **Acceptance Criteria**: Check in order:
  1. Custom field named "Acceptance Criteria" or "AC" (search `fields` object for matching key)
  2. Lines in description starting with "AC:", "Acceptance Criteria:", "Given", "When", "Then"
  3. Numbered list items in description that look like acceptance conditions
  4. If none found, mark as `acceptanceCriteria: null` — `/test-plan` will handle this

### Step 4 — Also Fetch Subtask Details
For each subtask in `fields.subtasks`:
```
GET {jiraUrl}/rest/api/3/issue/{subtask-key}
```
Extract subtask description and AC if present.

### Step 5 — Display Structured Output
Show a clean, readable summary (not the raw API response):

```
<span style="color: #EF5350">JIRA: PROJ-123</span>
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

Title:    Add user authentication with OAuth2
Status:   In Progress
Priority: High
Sprint:   Sprint 23
Labels:   auth, security, backend

Description:
{clean description text}

Acceptance Criteria:
1. User can log in with Google OAuth2
2. Session token expires after 24 hours
3. Invalid credentials show a clear error message
4. Login is rate-limited to 5 attempts per minute

Subtasks:
  ✅ PROJ-124  Implement OAuth2 callback handler (Done)
  ⏳ PROJ-125  Add session management middleware (In Progress)
  ○ PROJ-126  Write integration tests (To Do)

Saved to: reports/task-management/jira-PROJ-123.md
```

### Step 6 — Save to File
Save complete details to `reports/task-management/jira-{JIRA-ID}.md`:

```markdown
# Jira: {JIRA-ID} — {Summary}

**Status**: {status}
**Priority**: {priority}
**Sprint**: {sprint}
**Labels**: {labels}
**Fetched**: {timestamp}

## Description
{description}

## Acceptance Criteria
{AC list, or "Not specified in Jira — /test-plan will generate based on description"}

## Subtasks
| Key | Summary | Status |
|-----|---------|--------|
| PROJ-124 | ... | Done |
...
```

## Output

```
reports/task-management/jira-{JIRA-ID}.md
```

## Gate Check

Before marking complete, verify:
- [ ] API call succeeded (no error response)
- [ ] Data saved to `reports/task-management/jira-{JIRA-ID}.md`
- [ ] Credentials NOT in the saved file
- [ ] Acceptance criteria field noted (even if empty/null)
- [ ] Subtasks included

--- ✅ Jira Integration complete ---
