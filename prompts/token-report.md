<!--
name: token-report
description: Synthesize token usage logs from all sessions into an HTML report showing tokens consumed, optimized, estimated cost, and model breakdown
stage: Token Report [#90A4AE Blue Grey]
command: /token-report
-->

---
<span style="color: #90A4AE">TOKEN REPORT</span>
---

## Purpose

Read all accumulated token usage logs from `reports/token-usage/usage-log.jsonl`, aggregate statistics across sessions, and generate an HTML report with charts, totals, optimization percentages, and estimated cost. Also displays a summary in the chat.

## When to Use

At any time to see how many tokens have been used and how much has been saved through caching. Can be run standalone — no prerequisite stages required.

## Process

### Step 1 — Check for Usage Logs
Read `reports/token-usage/usage-log.jsonl`. Each line is a JSON record:
```json
{
  "timestamp": "2026-06-15T10:30:00Z",
  "session_id": "abc123",
  "model": "claude-sonnet-4-6",
  "input_tokens": 12500,
  "output_tokens": 3200,
  "cache_write_tokens": 8000,
  "cache_read_tokens": 11000,
  "estimated_cost_usd": 0.0342
}
```

If the file is empty or missing:
```
⚠ No token usage data found.
The Stop hook records usage after each session.
Ensure the hook is configured in .claude/settings.json.
Run at least one session, then retry /token-report.
```

### Step 2 — Aggregate Statistics
Compute across all records:
- **Total input tokens**: sum of `input_tokens`
- **Total output tokens**: sum of `output_tokens`
- **Total cache writes**: sum of `cache_write_tokens`
- **Total cache reads**: sum of `cache_read_tokens`
- **Tokens saved**: `cache_read_tokens` (these were not re-processed)
- **Optimization %**: `(cache_read_tokens / (input_tokens + cache_read_tokens)) × 100`
- **Estimated total cost**: sum of `estimated_cost_usd`
- **Estimated savings**: cost that would have been incurred without cache hits
- **Sessions**: count of unique `session_id` values
- **Per-model breakdown**: group by `model`, sum tokens and cost
- **Per-day breakdown**: group by date from `timestamp`

### Step 3 — Display Chat Summary

In Standard mode:
```
<span style="color: #90A4AE">TOKEN USAGE REPORT</span>
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

Sessions analyzed: 12

Token Usage:
  Input tokens:    284,500
  Output tokens:    67,200
  Cache writes:    198,400
  Cache reads:     231,600
  ─────────────────────────
  Total processed: 351,700
  Tokens saved:    231,600 (via cache)
  Optimization:        39.7% ✅

Estimated Cost:
  Actual cost:     $4.82
  Without cache:   $7.97
  Savings:         $3.15 (39.5%)

Model Breakdown:
  claude-sonnet-4-6   $4.12  (85%)
  claude-haiku-4-5    $0.70  (15%)

HTML report: reports/token-usage/report.html
```

In Caveman mode:
```
<span style="color: #90A4AE">Token Report</span>
• Sessions: 12
• Total: 351,700 tokens
• Saved: 231,600 (39.7%)
• Cost: $4.82 (saved $3.15)
• HTML → reports/token-usage/report.html
```

### Step 4 — Generate HTML Report
Run `node scripts/generate-html-report.js` or generate the HTML inline.

The HTML report (`reports/token-usage/report.html`) includes:
- **Header**: Title, generation timestamp, total sessions
- **Summary cards**: 4 cards showing Total Tokens, Tokens Saved, Total Cost, Optimization %
- **Trend table**: Day-by-day breakdown (date, sessions, tokens, cost)
- **Model breakdown table**: Per-model totals and percentages
- **Session detail table**: Each session with timestamp, model, tokens in/out, cache stats, cost
- **Savings callout**: Highlighted box showing cache savings in tokens and dollars

HTML styling: Clean, minimal, readable in any browser. Use inline CSS (no external dependencies). Use a monospace font for tables. Color: green for savings/pass, orange for warnings, red for failures.

### Step 5 — Open Report
Print the path to the HTML file:
```
Report generated: reports/token-usage/report.html
```

For Claude Code, suggest: "Open with: start reports/token-usage/report.html (Windows) or open reports/token-usage/report.html (Mac)"

## Output

```
reports/token-usage/report.html   ← HTML report
(chat summary shown inline)
```

## Notes

- The `track.js` script (run by the Stop hook) appends one record per session to `usage-log.jsonl`
- If no pricing data is available for a model, cost shows as "unknown"
- For GitHub Copilot sessions, token data may not be available (Copilot does not expose token counts via API); those sessions are omitted from cost calculations

--- ✅ Token Report complete ---
