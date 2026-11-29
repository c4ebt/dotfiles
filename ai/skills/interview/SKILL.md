---
name: interview
description: Ask the user a batch of structured questions through a rich browser form (single/multi choice with recommended answers, free text, image upload, code/diff blocks, tables, charts, Mermaid diagrams), and wait for their answers. Use when you need several decisions or clarifications from the user at once, when questions benefit from visuals, or when another skill (e.g. grilling) runs question rounds and the user asked for the form.
---

# Interview form

A browser form for asking the user questions, ported from [pi-interview-tool](https://github.com/nicobailon/pi-interview-tool). You write a questions JSON file, run the CLI, the form opens in the user's browser, and the CLI prints the answers when they submit.

## How to run it

1. Write the questions to a JSON file in a temp/scratch location, never in the user's repo. Schema below.
2. Run (Node >= 23.6, which runs TypeScript directly):

   ```bash
   node ~/.agents/skills/interview/scripts/interview.ts /path/to/questions.json
   ```

   - **Claude Code:** run it with the Bash tool's `run_in_background: true`. You're notified when it exits, and you then read its output. Don't poll, and don't use a foreground call (the user may take longer than the 10-minute tool limit).
   - **Other agents:** run it in the foreground with a long timeout, or in the background and wait for the process to exit.
   - Tell the user in one line that the form is open in their browser. The URL is printed to stderr in case it didn't open (e.g. over SSH; use `--no-open` there).
3. Read stdout. Exit codes: `0` submitted, `2` skipped/cancelled (possibly with partial answers), `3` timed out or tab closed, `1` error (bad JSON or schema; message on stderr, fix and rerun).

Options: `--timeout <seconds>` (default 600; resets while the user is active), `--json` (machine-readable output), `--no-open`.

Output looks like:

```
status: submitted
- framework: Svelte (note: team knows it)
  Q: Which framework should we use? [recommended: React]
- notes: Needs SSO
  Q: Any additional requirements or constraints?
```

If the user skipped or cancelled, use answers they gave, and your recommended answers for the rest, unless a question was critical. Then ask about that one again.

## Questions file

```json
{
  "title": "Project Setup",
  "description": "Optional intro shown at the top.",
  "questions": [
    { "id": "ctx", "type": "info", "question": "Background", "context": "Non-interactive panel." },
    {
      "id": "framework", "type": "single",
      "question": "Which framework?",
      "options": ["React", "Vue", "Svelte"],
      "recommended": "React", "conviction": "strong", "weight": "critical",
      "context": "Why this matters / why you recommend it."
    },
    { "id": "features", "type": "multi", "question": "Which features?", "options": ["Auth", "DB", "API"], "recommended": ["Auth", "DB"] },
    { "id": "notes", "type": "text", "question": "Anything else?" },
    { "id": "mockup", "type": "image", "question": "Upload a mockup (optional)" }
  ]
}
```

Question fields:

| Field | Notes |
|---|---|
| `id` | Unique string. |
| `type` | `single`, `multi`, `text`, `image`, or `info` (display-only, no answer). |
| `question` | The question (light Markdown allowed). |
| `options` | Required for `single`/`multi`. Strings, or `{ "label": "...", "content": {code block} }`. The form adds an "Other" free-text choice automatically. |
| `recommended` | Exact option label (or list of labels for `multi`). Shows a badge and pre-selects it. |
| `conviction` | `"strong"` (default behaviour) or `"slight"`: badge without pre-selecting. Needs `recommended`. |
| `weight` | `"critical"` (prominent) or `"minor"` (compact). |
| `context` | Help text under the question. |
| `content` | Code/diff/Markdown block: `{ "source": "...", "lang": "ts" \| "diff" \| "md", "file"?, "lines"?, "highlights"?: [n], "title"? }`. |
| `media` | One object or a list. `{ "type": "image", "src": "path or URL" }`, `{ "type": "table", "table": { "headers": [...], "rows": [[...]], "highlights"?: [rowIndex] } }`, `{ "type": "chart", "chart": {Chart.js config} }`, `{ "type": "mermaid", "mermaid": "graph LR\n A-->B" }`, `{ "type": "html", "html": "..." }`. All accept `caption` and `position` (`above`, `below`, `side`). |

Examples: `scripts/vendor/example-questions.json` and `scripts/vendor/test-media.json`.

Rules of thumb:
- Ask everything that is answerable *now* in one form. Questions that depend on another answer go in the next form.
- Always give a `recommended` answer and a one-line `context` explaining it, unless you truly have no view.
- Use visuals only when they help someone decide (comparison table, flow diagram, code diff). Don't decorate.
- Don't put secrets, credentials or customer personal data in questions: snapshots are saved to disk, and questions with charts or diagrams load those libraries from a public CDN (jsDelivr).
- Color in the form means something: amber edge = `"weight": "critical"`, blue = selected/recommended, red = error, green/red = diff lines. Mark a question critical only when it really matters.

## Files it writes

- `~/.agents/interview/snapshots/`: an HTML snapshot of each submitted form. Snapshots older than 90 days are deleted when the CLI starts.
- `~/.agents/interview/recovery/`: the questions of timed-out forms, kept 7 days.
- `~/.agents/interview/sessions.json`: active forms (for the multi-form queue).
- Uploaded images go to the system temp dir; their paths appear in the answers.
