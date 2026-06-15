# Project Context Folder

## Purpose

This folder stores project-specific context documents that ADLC skills read automatically to get additional background on the work being done.

**Contents of this folder are gitignored** — each developer/team keeps their own local copies of project context.

## What to Put Here

| File Type | Examples | Used By |
|-----------|---------|---------|
| Product requirements | `PRD-feature-X.md`, `requirements.md` | `/task-manage`, `/test-plan` |
| Architecture docs | `system-design.md`, `data-model.md` | `/repo-context`, `/develop` |
| Domain glossary | `glossary.md`, `domain-terms.md` | All skills |
| API specifications | `api-spec.yaml`, `endpoints.md` | `/test-plan`, `/develop` |
| Business rules | `business-rules.md`, `policies.md` | `/task-manage`, `/test-plan` |
| Meeting notes | `sprint-planning.md` | `/task-manage` |
| Existing bugs | `known-issues.md` | `/develop`, `/test-plan` |

## How Skills Use This Folder

When a skill starts, it checks `docs/project-context/` for relevant files:
1. Lists all `.md` and `.txt` files in the folder
2. Reads files whose names or content relate to the current task keywords
3. Uses the content to supplement Jira/task data with business context

You can also explicitly tell skills to read a specific file:
- "Read docs/project-context/api-spec.yaml before generating tests"
- "Use the PRD in docs/project-context/ for this task"

## Recommended Naming

Use descriptive, searchable names:
- `feature-{name}.md` for feature descriptions
- `api-{service}.md` for API specs
- `domain-glossary.md` for terminology
- `architecture-overview.md` for system design

## Team Sync

Since this folder is gitignored, coordinate with your team via your usual channels (Confluence, Notion, SharePoint) to share context documents. Each team member adds the documents relevant to their current work.
