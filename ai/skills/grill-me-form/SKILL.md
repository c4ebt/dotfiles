---
name: grill-me-form
description: A relentless interview to sharpen a plan or design, asked through the browser interview form instead of chat.
disable-model-invocation: true
---

This skill combines two other skills. Load both before starting:

- `grilling`: the interview process.
- `interview`: the browser form used to ask each round.

How you load them depends on your agent: use its skill mechanism if it has one (in Claude Code, the Skill tool), or read the files directly: `~/.agents/skills/grilling/SKILL.md` and `~/.agents/skills/interview/SKILL.md`. Either way works; don't stop or report an error if one route isn't available.

Run the grilling process, but ask each round through the interview form instead of in chat:
- One form per round. The round's frontier questions become the form's questions.
- Your recommended answer for each question goes in `recommended`, with the reasoning in `context`.
- Use `single`/`multi` when there's a real set of choices, `text` otherwise. Add a table, diagram or code block only when it helps the decision.
- After each form, briefly summarize what was settled in chat, then recompute the frontier and open the next form.
- When the frontier is empty, summarize the shared understanding in chat and wait for the user to confirm before acting on it.
