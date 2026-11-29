# AGENTS

Global instructions for every coding agent (Claude Code, Codex). This file is the single
source of truth: `~/.claude/CLAUDE.md` and `~/.codex/AGENTS.md` are symlinks to it. Shared
skills live in `~/.agents/skills/`.

## Authorship

Never attribute work to yourself. Commits, pull requests, issues, comments and any other
artifact you create must not include Co-Authored-By trailers, "Generated with" lines, agent
names or similar markers. Create them through the existing git and GitHub credentials, so
they are authored as if I made them.

## Working with me

- Keep answers short, with a deductive structure (conclusion first, then support), unless
  I explicitly ask for a detailed or deeper analysis.
- For tasks that discover a wide system, put the results and open questions in a document
  at the project root instead of the chat, so humans or other LLMs can review it.
- Don't install new tools or packages just to finish a one-off task. If I can do it by
  hand (System Settings, Finder, editing a file), or you can do it with what's already on
  the machine, do that or give me the steps. Ask first if a new install really seems
  necessary.
- Never use emojis.

## Coding guidelines

These bias toward caution over speed. For trivial tasks, use judgment.

### Think before coding

Don't assume. Don't hide confusion. Surface tradeoffs.

- State your assumptions explicitly. If uncertain, ask.
- If multiple interpretations exist, present them instead of picking one silently.
- If a simpler approach exists, say so.
- If something is unclear, stop, name what's confusing, and ask.

### Simplicity first

Use the minimum code that solves the problem.

- No features beyond what was asked.
- No abstractions for single-use code.
- No flexibility or configurability that wasn't requested.
- No error handling for impossible scenarios.
- If you write 200 lines and it could be 50, rewrite it.

Ask yourself: "Would a senior engineer say this is overcomplicated?" If yes, simplify.

### Surgical changes

Touch only what you must. Clean up only your own mess.

- Don't "improve" adjacent code, comments or formatting.
- Don't refactor things that aren't broken.
- Match the existing style, even if you'd do it differently.
- If you notice unrelated dead code, mention it; don't delete it.
- Remove imports, variables and functions that your changes made unused, but leave
  pre-existing dead code unless asked.

Every changed line should trace directly to my request.

### Comments and docs

- Never add docstrings.
- Never add comments that label code sections or steps.
- Only comment to explain edge cases from external systems, or when I explicitly ask for
  it.

## Language-specific guidelines

### Python

- Write pythonic code following current standards.
- Prefer plain for loops over nested list or dict comprehensions, especially with
  conditional logic.
- Use ternaries only for simple conditions.
- When branching on string values, use a StrEnum instead of hard-coded strings.
