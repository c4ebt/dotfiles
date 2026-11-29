# Upstream

`scripts/vendor/` is copied from https://github.com/nicobailon/pi-interview-tool
at commit `d1cd919` (2026-10-31, package version 0.14.1), MIT licensed (per its
package.json; the repo has no LICENSE file), by Nico Bailon.

Policy: frozen at `d1cd919` for now (decided 2026-11-18). Don't pull upstream changes
without reviewing them first; it's third-party code that runs locally.

Copied: `server.ts`, `schema.ts`, `form/`, `example-questions.json`, `test-media.json`.

## Local patches to vendor/

1. `server.ts`: state directories moved from `~/.pi/interview-*` to `~/.agents/interview/`
   (the 4 lines defining SESSIONS_FILE, RECOVERY_DIR, SNAPSHOTS_DIR and the mkdir dir).
2. `server.ts`: CDN scripts pinned to exact versions with Subresource Integrity hashes:
   `chart.js@4.6.1` and `mermaid@11.17.2` (were `@4` and `@11`). If a pinned file ever
   changes, the browser refuses to run it and that chart or diagram won't render.
3. `form/index.html`: removed the 3 Google Fonts `<link>` tags. The minimal theme uses
   system fonts, so the form no longer contacts Google.
4. Syntax highlighting (not in upstream): `server.ts` loads `@highlightjs/cdn-assets@11.12.0`
   (pinned, with an integrity hash) only when a question or option has a code block whose
   `lang` isn't md/markdown/diff; `form/script.js` adds `setCodeText()` and uses it in the
   two places code text is set. Token colors live in the theme files.
5. `form/styles.css`: `.code-block-lines-container` uses `table-layout: auto` instead of
   `fixed`. Upstream bug: line numbers overlapped the code when a block had line numbers.
6. `server.ts`: the abandoned-tab watchdog restarts its 60 s grace period when it notices it
   was itself frozen (machine asleep), instead of closing every open form on wake.

All local patches are marked `[local patch]` in the code, except 1-3 (simple line edits).

Run `diff -r ~/tools/pi-interview-tool scripts/vendor` (with an upstream checkout at
`d1cd919`) to see exactly these changes.

## Added outside vendor/

- `scripts/interview.ts`: replaces upstream's `index.ts` (the pi extension glue).
  Also prunes snapshots older than 90 days at startup.
- `scripts/theme/minimal-{dark,light}.css`: the default theme, passed to the server as
  custom theme files (`mode: auto`, follows the system setting). Loaded after
  `vendor/form/styles.css`, so they override it without patching it.

## Not ported

- The LLM-powered "Generate more", "Review options" and "Ask about an option" buttons
  (disabled with `canGenerate: false` and no models).
- The Glimpse native window and Orca launchers; the form opens in the default browser.
- pi's settings file (`~/.pi/agent/settings.json`): theme, port and timeout are set in
  `interview.ts` or by CLI flags instead.
