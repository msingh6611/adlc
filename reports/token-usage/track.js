#!/usr/bin/env node
/**
 * track.js — Token usage tracker (run by Claude Code Stop hook)
 *
 * Reads the current session JSONL file, extracts token counts,
 * estimates cost, and appends a record to usage-log.jsonl.
 */

'use strict';

const fs = require('fs');
const path = require('path');
const os = require('os');
const crypto = require('crypto');

// ─── Model pricing (USD per million tokens) ──────────────────────────────────
const PRICING = {
  'claude-haiku-4-5':   { input: 0.80,  output: 4.00,  cacheWrite: 1.00,  cacheRead: 0.08  },
  'claude-sonnet-4-6':  { input: 3.00,  output: 15.00, cacheWrite: 3.75,  cacheRead: 0.30  },
  'claude-opus-4-8':    { input: 15.00, output: 75.00, cacheWrite: 18.75, cacheRead: 1.50  },
  'claude-fable-5':     { input: 3.00,  output: 15.00, cacheWrite: 3.75,  cacheRead: 0.30  },
};

const UNKNOWN_MODEL_PRICING = { input: 0, output: 0, cacheWrite: 0, cacheRead: 0 };

// ─── Locate session file ──────────────────────────────────────────────────────
function findSessionFile() {
  const claudeDir = path.join(os.homedir(), '.claude');
  const projectsDir = path.join(claudeDir, 'projects');

  if (!fs.existsSync(projectsDir)) return null;

  // Find the most recently modified .jsonl file across all project folders
  let newest = null;
  let newestMtime = 0;

  for (const proj of fs.readdirSync(projectsDir)) {
    const projPath = path.join(projectsDir, proj);
    if (!fs.statSync(projPath).isDirectory()) continue;

    for (const file of fs.readdirSync(projPath)) {
      if (!file.endsWith('.jsonl')) continue;
      const fullPath = path.join(projPath, file);
      const mtime = fs.statSync(fullPath).mtimeMs;
      if (mtime > newestMtime) {
        newestMtime = mtime;
        newest = fullPath;
      }
    }
  }

  return newest;
}

// ─── Parse token counts from session JSONL ───────────────────────────────────
function parseTokensFromSession(sessionFile) {
  const lines = fs.readFileSync(sessionFile, 'utf8').split('\n').filter(Boolean);

  let inputTokens = 0;
  let outputTokens = 0;
  let cacheWriteTokens = 0;
  let cacheReadTokens = 0;
  let model = 'unknown';
  let sessionId = null;

  for (const line of lines) {
    let record;
    try { record = JSON.parse(line); } catch { continue; }

    // Extract session ID from the first record
    if (!sessionId && record.sessionId) sessionId = record.sessionId;

    // Look for usage data in assistant messages
    if (record.type === 'assistant' && record.message?.usage) {
      const usage = record.message.usage;
      inputTokens += usage.input_tokens || 0;
      outputTokens += usage.output_tokens || 0;
      cacheWriteTokens += usage.cache_creation_input_tokens || 0;
      cacheReadTokens += usage.cache_read_input_tokens || 0;
    }

    // Extract model name
    if (record.message?.model) model = record.message.model;
  }

  return { sessionId, model, inputTokens, outputTokens, cacheWriteTokens, cacheReadTokens };
}

// ─── Calculate cost ───────────────────────────────────────────────────────────
function calculateCost(model, inputTokens, outputTokens, cacheWriteTokens, cacheReadTokens) {
  // Normalize model name for lookup
  const modelKey = Object.keys(PRICING).find(k => model.includes(k.replace('claude-', ''))) || null;
  const pricing = modelKey ? PRICING[modelKey] : UNKNOWN_MODEL_PRICING;

  const inputCost = (inputTokens / 1_000_000) * pricing.input;
  const outputCost = (outputTokens / 1_000_000) * pricing.output;
  const cacheWriteCost = (cacheWriteTokens / 1_000_000) * pricing.cacheWrite;
  const cacheReadCost = (cacheReadTokens / 1_000_000) * pricing.cacheRead;
  const totalCost = inputCost + outputCost + cacheWriteCost + cacheReadCost;

  // What it would have cost without cache
  const costWithoutCache = ((inputTokens + cacheReadTokens) / 1_000_000) * pricing.input
    + (outputTokens / 1_000_000) * pricing.output;

  return {
    totalCost: parseFloat(totalCost.toFixed(6)),
    costWithoutCache: parseFloat(costWithoutCache.toFixed(6)),
    savings: parseFloat(Math.max(0, costWithoutCache - totalCost).toFixed(6)),
    hasKnownPricing: modelKey !== null,
  };
}

// ─── Resolve output log path ──────────────────────────────────────────────────
function resolveLogPath() {
  // Try to find the log relative to the track.js file's location
  const trackDir = path.dirname(process.argv[1] || __filename);

  // Reports/token-usage/ is the parent of track.js
  const sibling = path.join(trackDir, 'usage-log.jsonl');
  if (fs.existsSync(path.dirname(sibling))) return sibling;

  // Fallback: relative to cwd
  return path.join(process.cwd(), 'reports', 'token-usage', 'usage-log.jsonl');
}

// ─── Main ─────────────────────────────────────────────────────────────────────
function main() {
  const sessionFile = findSessionFile();
  if (!sessionFile) {
    process.exit(0); // No session file — silent exit
  }

  const { sessionId, model, inputTokens, outputTokens, cacheWriteTokens, cacheReadTokens }
    = parseTokensFromSession(sessionFile);

  if (inputTokens === 0 && outputTokens === 0) {
    process.exit(0); // No tokens recorded — silent exit
  }

  const { totalCost, costWithoutCache, savings, hasKnownPricing }
    = calculateCost(model, inputTokens, outputTokens, cacheWriteTokens, cacheReadTokens);

  const totalProcessed = inputTokens + outputTokens;
  const totalWithCache = inputTokens + cacheReadTokens + outputTokens;
  const optimizationPct = totalWithCache > 0
    ? ((cacheReadTokens / totalWithCache) * 100).toFixed(1)
    : '0.0';

  const record = {
    timestamp: new Date().toISOString(),
    session_id: sessionId || crypto.randomUUID(),
    model,
    input_tokens: inputTokens,
    output_tokens: outputTokens,
    cache_write_tokens: cacheWriteTokens,
    cache_read_tokens: cacheReadTokens,
    total_processed: totalProcessed,
    optimization_pct: parseFloat(optimizationPct),
    estimated_cost_usd: hasKnownPricing ? totalCost : null,
    cost_without_cache_usd: hasKnownPricing ? costWithoutCache : null,
    savings_usd: hasKnownPricing ? savings : null,
  };

  const logPath = resolveLogPath();
  fs.appendFileSync(logPath, JSON.stringify(record) + '\n', 'utf8');

  // Print caveman-style summary
  const costStr = hasKnownPricing ? `$${totalCost.toFixed(4)}` : 'unknown';
  const savingsStr = hasKnownPricing ? ` (saved $${savings.toFixed(4)})` : '';
  console.log(`📊 Tokens: ${totalProcessed.toLocaleString()} | Cache: ${optimizationPct}% | Cost: ${costStr}${savingsStr} | Model: ${model}`);
}

try {
  main();
} catch (err) {
  // Hook errors should not interrupt the user — fail silently
  process.exit(0);
}
