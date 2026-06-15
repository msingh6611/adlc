<!--
name: task-manage
description: Create epics, stories, tasks, and subtasks with acceptance criteria from a description, stored as markdown files
stage: Task Management [#FFA726 Amber]
command: /task-manage
-->

---
<span style="color: #FFA726">TASK MANAGEMENT</span>
---

## Purpose

Break down a feature, bug, or initiative into a structured hierarchy: Epic → Stories → Tasks → Subtasks. Each item includes acceptance criteria and effort estimates. Output is stored as markdown files for later reference by other ADLC skills.

## When to Use

Use when you have a feature/task description but **no Jira ticket**, or when you want to plan work before creating Jira tickets. If you already have a Jira ticket, use `/jira-fetch` instead.

## Input

Invoke as:
- `/task-manage "description of the work to be done"`
- Or just `/task-manage` — the skill will ask for the description

Also reads `docs/project-context/` for any relevant context documents (PRDs, domain docs, API specs).

## Process

### Step 1 — Gather Context
1. Check `docs/project-context/` — list any `.md` or `.txt` files found
2. If context documents exist, read the most relevant ones (match by topic keywords)
3. Ask: "Do you want me to read any specific files in docs/project-context/ for additional context?"

### Step 2 — Collect Description
If not provided in the command, ask:
> "Please describe the feature/task/bug to be worked on. Include business context if available."

### Step 3 — Generate Breakdown
Create a structured hierarchy:

```
Epic
  ├── Story 1
  │     ├── Task 1.1
  │     │     ├── Subtask 1.1.1
  │     │     └── Subtask 1.1.2
  │     └── Task 1.2
  └── Story 2
        └── Task 2.1
```

For each item, generate:
- **ID**: `EPIC-001`, `STORY-001-01`, `TASK-001-01-01`, `SUB-001-01-01-01`
- **Title**: concise, action-oriented ("Add user authentication", not "Authentication")
- **Description**: what needs to be done and why
- **Acceptance Criteria**: numbered list of testable conditions (minimum 3 per story)
- **Dependencies**: list any blocking items
- **Effort Estimate**: XS/S/M/L/XL (story points or hours)
- **Priority**: P1/P2/P3/P4

### Step 4 — Confirm with User
Display the full breakdown structure and ask:
> "Does this breakdown look correct? Anything to add, remove, or change before I save the files?"

Wait for explicit confirmation or revisions before proceeding.

### Step 5 — Save Files
Create `reports/task-management/{epic-slug}/`:
- `epic.md` — epic overview with all stories listed
- `stories/story-{n}.md` — one file per story, with tasks/subtasks embedded
- `README.md` — index listing all files with one-line summaries

**epic.md format:**
```markdown
# Epic: {Title}
**ID**: EPIC-001
**Priority**: P1
**Estimate**: L

## Description
{description}

## Stories
- [Story 1](stories/story-01.md) — {title}
- [Story 2](stories/story-02.md) — {title}
```

**story-{n}.md format:**
```markdown
# Story: {Title}
**ID**: STORY-001-01
**Epic**: EPIC-001
**Priority**: P2
**Estimate**: M

## Description
{description}

## Acceptance Criteria
1. {testable condition}
2. {testable condition}
3. {testable condition}

## Tasks
### Task 1.1: {Title}
**Estimate**: S
**Subtasks**:
- [ ] {subtask}
- [ ] {subtask}
```

## Output

```
reports/task-management/{epic-slug}/
  README.md
  epic.md
  stories/
    story-01.md
    story-02.md
    ...
```

## Gate Check

Before marking complete, verify:
- [ ] Every story has at least 3 acceptance criteria
- [ ] All items have estimates and priorities
- [ ] Files saved to `reports/task-management/`
- [ ] User confirmed the breakdown
- [ ] `README.md` index created

--- ✅ Task Management complete ---
