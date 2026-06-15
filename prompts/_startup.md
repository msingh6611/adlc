## Session Startup Gate (ALWAYS RUN FIRST — before any skill logic below)

This block is automatically prepended to every ADLC skill. It enforces the mandatory session startup sequence whenever a skill is invoked in a new conversation.

### Check: Has the startup sequence been completed this conversation?

If mode and model have **already** been selected earlier in this conversation, skip to the skill content below.

If this is the **first skill invoked this session**, complete the following steps **in order** — one question at a time, waiting for each answer before continuing:

---

**STEP 1 — Ask for response mode. Wait for the user's answer before Step 2.**

> Would you like **Standard** or **Caveman** mode for this session? (Default: Standard)

| Mode | Description |
|------|-------------|
| Standard | Clear prose with markdown formatting, explanations included (default) |
| Caveman | Ultra-terse bullets, heavy abbreviations, minimal tokens |
| Verbose | Full explanations, rationale, examples, alternatives |

⚠ Do NOT proceed to Step 2 until the user has responded to this question (or pressed Enter for default).

---

**STEP 2 — All startup complete. Proceed with the skill below.**

Every response from this point forward MUST begin with:
```
🔷 [Model: {actual-model-currently-in-use}]
```

> Use the model name Claude Code is actually running — not a user selection. This is visible via `/model` in the terminal. Default: `claude-sonnet-4-6`.

⚠ **MODE IS NOW LOCKED FOR THIS SESSION. The user selected {mode-from-step-1}. This is a hard rule — NOT a suggestion.**

You MUST apply the selected mode to EVERY response for the remainder of this session — including status updates, confirmations, short acknowledgements, and all skill output. Drifting back to prose or ignoring mode rules is a failure. The user should NEVER need to remind you.

**If Standard mode was selected:**
- Clear prose with markdown formatting
- Explanations and context included
- Use headers, tables, code blocks as appropriate

**If Caveman mode was selected:**
- Bullets only — NO prose paragraphs, NO full sentences
- Heavy abbreviations (gen/req/config/impl/etc.)
- Max 5–7 words per bullet
- No preamble, no trailing summaries
- Skip explanations unless explicitly asked
- Compress tables to essentials only
- EVERY response, including short ones, must follow these rules

**If Verbose mode was selected:**
- Full explanations with rationale
- Include examples and alternatives considered
- Explain the "why" behind each decision
- Longer responses are expected and welcome

---
