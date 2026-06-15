#!/usr/bin/env node
/**
 * generate-html-report.js — Generate HTML token usage report from usage-log.jsonl
 *
 * Usage:
 *   node scripts/generate-html-report.js
 *   node scripts/generate-html-report.js --log path/to/usage-log.jsonl --out path/to/report.html
 */

'use strict';

const fs = require('fs');
const path = require('path');

// ─── Arg parsing ─────────────────────────────────────────────────────────────
const args = process.argv.slice(2);
const getArg = (flag, def) => {
  const idx = args.indexOf(flag);
  return idx !== -1 ? args[idx + 1] : def;
};

const ROOT = path.join(__dirname, '..');
const LOG_PATH = getArg('--log', path.join(ROOT, 'reports', 'token-usage', 'usage-log.jsonl'));
const OUT_PATH = getArg('--out', path.join(ROOT, 'reports', 'token-usage', 'report.html'));

// ─── Load data ────────────────────────────────────────────────────────────────
if (!fs.existsSync(LOG_PATH)) {
  console.error(`❌ Log file not found: ${LOG_PATH}`);
  console.error('Run at least one Claude Code session with the Stop hook configured.');
  process.exit(1);
}

const records = fs.readFileSync(LOG_PATH, 'utf8')
  .split('\n')
  .filter(Boolean)
  .map(line => { try { return JSON.parse(line); } catch { return null; } })
  .filter(Boolean);

if (records.length === 0) {
  console.error('❌ No records found in usage-log.jsonl');
  process.exit(1);
}

// ─── Aggregate ────────────────────────────────────────────────────────────────
const totalInput = records.reduce((s, r) => s + (r.input_tokens || 0), 0);
const totalOutput = records.reduce((s, r) => s + (r.output_tokens || 0), 0);
const totalCacheRead = records.reduce((s, r) => s + (r.cache_read_tokens || 0), 0);
const totalCacheWrite = records.reduce((s, r) => s + (r.cache_write_tokens || 0), 0);
const totalProcessed = records.reduce((s, r) => s + (r.total_processed || 0), 0);
const totalCost = records.reduce((s, r) => s + (r.estimated_cost_usd || 0), 0);
const totalSavings = records.reduce((s, r) => s + (r.savings_usd || 0), 0);
const avgOptimization = records.length > 0
  ? (records.reduce((s, r) => s + (r.optimization_pct || 0), 0) / records.length).toFixed(1)
  : '0.0';

// Per-model breakdown
const byModel = {};
for (const r of records) {
  const m = r.model || 'unknown';
  if (!byModel[m]) byModel[m] = { sessions: 0, input: 0, output: 0, cost: 0 };
  byModel[m].sessions++;
  byModel[m].input += r.input_tokens || 0;
  byModel[m].output += r.output_tokens || 0;
  byModel[m].cost += r.estimated_cost_usd || 0;
}

// Per-day breakdown
const byDay = {};
for (const r of records) {
  const day = (r.timestamp || '').slice(0, 10);
  if (!day) continue;
  if (!byDay[day]) byDay[day] = { sessions: 0, tokens: 0, cost: 0 };
  byDay[day].sessions++;
  byDay[day].tokens += r.total_processed || 0;
  byDay[day].cost += r.estimated_cost_usd || 0;
}

const fmt = n => n.toLocaleString('en-US');
const fmtCost = n => n != null ? `$${n.toFixed(4)}` : 'N/A';

// ─── Generate HTML ────────────────────────────────────────────────────────────
const generatedAt = new Date().toLocaleString();

const modelRows = Object.entries(byModel)
  .sort((a, b) => b[1].cost - a[1].cost)
  .map(([model, d]) => `
    <tr>
      <td>${model}</td>
      <td>${d.sessions}</td>
      <td>${fmt(d.input)}</td>
      <td>${fmt(d.output)}</td>
      <td>${fmtCost(d.cost)}</td>
    </tr>`).join('');

const dayRows = Object.entries(byDay)
  .sort((a, b) => b[0].localeCompare(a[0]))
  .map(([day, d]) => `
    <tr>
      <td>${day}</td>
      <td>${d.sessions}</td>
      <td>${fmt(d.tokens)}</td>
      <td>${fmtCost(d.cost)}</td>
    </tr>`).join('');

const sessionRows = [...records]
  .sort((a, b) => new Date(b.timestamp) - new Date(a.timestamp))
  .slice(0, 50) // Most recent 50
  .map(r => `
    <tr>
      <td style="white-space:nowrap">${(r.timestamp || '').replace('T', ' ').slice(0, 19)}</td>
      <td>${r.model || 'unknown'}</td>
      <td>${fmt(r.input_tokens || 0)}</td>
      <td>${fmt(r.output_tokens || 0)}</td>
      <td>${fmt(r.cache_read_tokens || 0)}</td>
      <td>${(r.optimization_pct || 0).toFixed(1)}%</td>
      <td>${fmtCost(r.estimated_cost_usd)}</td>
    </tr>`).join('');

const html = `<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>ADLC Token Usage Report</title>
<style>
  :root {
    --bg: #0d1117; --card: #161b22; --border: #30363d;
    --text: #e6edf3; --muted: #8b949e; --green: #3fb950;
    --yellow: #d29922; --blue: #58a6ff; --teal: #39d3bb;
  }
  * { box-sizing: border-box; margin: 0; padding: 0; }
  body { background: var(--bg); color: var(--text); font-family: 'Segoe UI', system-ui, monospace; padding: 2rem; }
  h1 { color: var(--blue); font-size: 1.6rem; margin-bottom: 0.25rem; }
  .meta { color: var(--muted); font-size: 0.85rem; margin-bottom: 2rem; }
  .cards { display: grid; grid-template-columns: repeat(auto-fit, minmax(180px, 1fr)); gap: 1rem; margin-bottom: 2rem; }
  .card { background: var(--card); border: 1px solid var(--border); border-radius: 8px; padding: 1.25rem; }
  .card-label { color: var(--muted); font-size: 0.75rem; text-transform: uppercase; letter-spacing: .05em; margin-bottom: 0.5rem; }
  .card-value { font-size: 1.6rem; font-weight: 700; font-family: monospace; }
  .card-value.green { color: var(--green); }
  .card-value.blue { color: var(--blue); }
  .card-value.teal { color: var(--teal); }
  .card-value.yellow { color: var(--yellow); }
  .savings-box { background: #1a2d1a; border: 1px solid var(--green); border-radius: 8px; padding: 1rem 1.5rem; margin-bottom: 2rem; color: var(--green); }
  .savings-box h3 { margin-bottom: 0.25rem; }
  .savings-box p { font-family: monospace; font-size: 0.9rem; }
  section { margin-bottom: 2.5rem; }
  h2 { font-size: 1rem; color: var(--muted); text-transform: uppercase; letter-spacing: .08em; margin-bottom: 0.75rem; border-bottom: 1px solid var(--border); padding-bottom: 0.5rem; }
  table { width: 100%; border-collapse: collapse; font-family: monospace; font-size: 0.85rem; }
  th { text-align: left; color: var(--muted); font-size: 0.75rem; text-transform: uppercase; padding: 0.5rem 0.75rem; border-bottom: 1px solid var(--border); }
  td { padding: 0.5rem 0.75rem; border-bottom: 1px solid #21262d; }
  tr:hover td { background: #1c2128; }
  .footer { color: var(--muted); font-size: 0.75rem; margin-top: 3rem; text-align: center; }
</style>
</head>
<body>

<h1>📊 ADLC Token Usage Report</h1>
<p class="meta">Generated: ${generatedAt} &nbsp;·&nbsp; ${records.length} sessions &nbsp;·&nbsp; Source: ${LOG_PATH}</p>

<div class="cards">
  <div class="card">
    <div class="card-label">Total Tokens Processed</div>
    <div class="card-value blue">${fmt(totalProcessed)}</div>
  </div>
  <div class="card">
    <div class="card-label">Tokens Saved (Cache)</div>
    <div class="card-value green">${fmt(totalCacheRead)}</div>
  </div>
  <div class="card">
    <div class="card-label">Avg Optimization</div>
    <div class="card-value teal">${avgOptimization}%</div>
  </div>
  <div class="card">
    <div class="card-label">Total Estimated Cost</div>
    <div class="card-value yellow">${fmtCost(totalCost)}</div>
  </div>
  <div class="card">
    <div class="card-label">Estimated Savings</div>
    <div class="card-value green">${fmtCost(totalSavings)}</div>
  </div>
  <div class="card">
    <div class="card-label">Sessions</div>
    <div class="card-value">${records.length}</div>
  </div>
</div>

${totalSavings > 0 ? `
<div class="savings-box">
  <h3>✅ Cache Savings</h3>
  <p>${fmt(totalCacheRead)} tokens served from cache · ${fmtCost(totalSavings)} saved vs no-cache pricing</p>
</div>` : ''}

<section>
  <h2>By Day</h2>
  <table>
    <thead><tr><th>Date</th><th>Sessions</th><th>Tokens</th><th>Cost</th></tr></thead>
    <tbody>${dayRows || '<tr><td colspan="4" style="color:var(--muted)">No data</td></tr>'}</tbody>
  </table>
</section>

<section>
  <h2>By Model</h2>
  <table>
    <thead><tr><th>Model</th><th>Sessions</th><th>Input Tokens</th><th>Output Tokens</th><th>Cost</th></tr></thead>
    <tbody>${modelRows || '<tr><td colspan="5" style="color:var(--muted)">No data</td></tr>'}</tbody>
  </table>
</section>

<section>
  <h2>Session Detail (most recent 50)</h2>
  <table>
    <thead><tr><th>Timestamp</th><th>Model</th><th>Input</th><th>Output</th><th>Cache Hit</th><th>Opt %</th><th>Cost</th></tr></thead>
    <tbody>${sessionRows || '<tr><td colspan="7" style="color:var(--muted)">No data</td></tr>'}</tbody>
  </table>
</section>

<div class="footer">ADLC · Token usage data from ~/.claude session files · Costs are estimates based on public pricing</div>

</body>
</html>`;

fs.writeFileSync(OUT_PATH, html, 'utf8');
console.log(`✅ Report generated: ${OUT_PATH}`);
console.log(`   Sessions: ${records.length} | Tokens: ${fmt(totalProcessed)} | Savings: ${fmtCost(totalSavings)}`);
