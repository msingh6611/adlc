<!--
name: test-plan
description: Generate test cases and BDD scenarios from Jira or task-manage data, with user confirmation before creating files
stage: Test Planning [#66BB6A Green]
command: /test-plan
-->

---
<span style="color: #66BB6A">TEST PLANNING</span>
---

## Purpose

Generate a comprehensive test plan including unit tests, BDD scenarios (Gherkin), edge cases, and negative tests. Tests are based on acceptance criteria from Jira or task-manage output. User confirms the proposed tests before any files are created.

## When to Use

After `/jira-fetch` or `/task-manage` has saved task data locally. This skill generates the test files that `/develop` will then make pass.

## Input

```
/test-plan            ← reads most recent task file automatically
/test-plan PROJ-123   ← reads reports/task-management/jira-PROJ-123.md
/test-plan story-01   ← reads reports/task-management/{epic}/stories/story-01.md
```

## Dependency Guard

**Run before anything else:**

Check for task data in `reports/task-management/`:
- Look for `jira-{ID}.md` files
- Look for `{epic}/stories/*.md` files
- Look for any `.md` file in `reports/task-management/`

If **nothing found**:
```
⚠ No task data found locally.

Run one of the following first:
  • /jira-fetch PROJ-123   → fetches from Jira and saves locally
  • /task-manage "..."     → create task details manually

Then retry: /test-plan
```
Stop — do not proceed.

If found: display which file will be used and the task title. Confirm with user if multiple files are present.

## Process

### Step 1 — Read Task Data
Read the identified task file. Extract:
- Summary/title
- Description
- Acceptance criteria (may be null)
- Tech stack (from `reports/repo-context/` if available, otherwise ask user)

### Step 2 — Handle Acceptance Criteria

**If AC is present in the task file:**
Display it and ask:
```
Found acceptance criteria:
1. {AC 1}
2. {AC 2}
...

Options:
  [1] Use these as-is for test generation
  [2] Supplement with additional AC I provide
  [3] Replace entirely with AC I provide

Choose [1/2/3]:
```

**If AC is NOT present:**
Generate proposed AC based on the task description. Display:
```
No acceptance criteria found in the task. I've generated the following based on the description:

Proposed Acceptance Criteria:
1. {generated AC 1}
2. {generated AC 2}
...

Options:
  [1] Accept proposed AC
  [2] Modify the proposed AC (provide changes)
  [3] Provide my own AC from scratch

Choose [1/2/3]:
```

### Step 3 — Generate Test Plan
Based on confirmed AC, generate:

**Unit Tests** (per AC item):
- Happy path test
- Edge case (boundary values, empty inputs, max values)
- Negative test (invalid input, unauthorized access, missing required fields)

**BDD Scenarios** (Gherkin format):
```gherkin
Feature: {Feature Name}

  Scenario: {AC 1 happy path}
    Given {precondition}
    When {action}
    Then {expected outcome}

  Scenario: {AC 1 edge case}
    Given {edge condition}
    When {action}
    Then {boundary outcome}
```

**Integration Test Stubs** (marked as TODO):
- Identify any tests that require database, API, or external service
- Create stub files with `// TODO: Integration test — run against real dependencies`

### Step 4 — Display Proposed Tests and Confirm
Show the complete proposed test list:
```
<span style="color: #66BB6A">Proposed Tests for PROJ-123 — {Title}</span>

Unit Tests (18 total):
  auth.service.test.ts
    ✦ should authenticate user with valid OAuth2 token
    ✦ should reject expired OAuth2 token
    ✦ should rate-limit after 5 failed attempts
    ...

BDD Scenarios (6 total):
  auth.feature
    ✦ User logs in with valid Google account
    ✦ User login rejected with invalid credentials
    ...

Integration Stubs (2 total):
  auth.integration.test.ts — TODO

Confirm test generation? [y/N]
```

**Wait for explicit 'y' or 'yes' before creating any files.**

### Step 5 — Generate Test Files
After confirmation:
1. Determine test file location from `reports/repo-context/` context OR project conventions
2. Create test files following the project's naming convention and framework
3. All tests should **initially fail** (red) — no implementation yet
4. Use the project's test framework syntax (detected from Step 2)

Framework examples:
- **TypeScript/Jest**: `describe()` / `it()` / `expect()`
- **Java/JUnit 5**: `@Test` / `Assertions.assertEquals()`
- **Python/pytest**: `def test_()` / `assert`
- **Go**: `func Test()` / `t.Errorf()`
- **Ruby/RSpec**: `describe` / `it` / `expect().to`

### Step 6 — Run Tests to Confirm Red State
Run the test suite and confirm all new tests fail (not due to errors, but due to missing implementation):
```
Running: npm test / mvn test / pytest / go test ./...

✅ 18 new tests found
✅ 18 tests failing (expected — no implementation yet)
⚠  If any tests pass unexpectedly, investigate before proceeding
```

### Step 7 — Save Test Plan Summary
Save to `reports/test-cases/{JIRA-ID-or-epic-slug}-test-plan.md`:
```markdown
# Test Plan: {ID} — {Title}

**Generated**: {timestamp}
**Source**: {task file path}

## Acceptance Criteria Used
1. {AC}
...

## Test Files Created
- `{path/to/test-file.ts}` — {n} tests
- `{path/to/feature-file.feature}` — {n} scenarios

## Test Summary
| Category | Count |
|----------|-------|
| Unit tests | 18 |
| BDD scenarios | 6 |
| Integration stubs | 2 |
| **Total** | **26** |

## Test Results (pre-implementation)
✅ All 18 unit tests confirmed failing (red state)
```

## Output

```
{project}/tests/{...}                              ← generated test files
reports/test-cases/{id}-test-plan.md              ← test plan summary
```

## Gate Check

Before marking complete, verify:
- [ ] Dependency guard passed (task data found)
- [ ] AC confirmed with user
- [ ] Test list confirmed by user before file creation
- [ ] Test files generated in correct project location
- [ ] All new tests fail (red state confirmed by running tests)
- [ ] Test plan summary saved

--- ✅ Test Planning complete ---
