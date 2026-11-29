#!/usr/bin/env node
// Agent-agnostic CLI around pi-interview-tool's web form (vendored in ./vendor).
// Opens the form in the browser, waits for the user, prints the answers, exits.
//
// Usage: node interview.ts <questions.json> [--timeout <seconds>] [--no-open] [--json]
//
// Exit codes: 0 = submitted, 2 = cancelled/skipped, 3 = timed out or tab lost, 1 = error.

import { readFileSync, readdirSync, statSync, rmSync } from "node:fs";
import { resolve, join, dirname } from "node:path";
import { homedir } from "node:os";
import { fileURLToPath } from "node:url";
import { randomUUID } from "node:crypto";
import { execFile } from "node:child_process";
import { startInterviewServer, type ResponseItem, type InterviewServerHandle } from "./vendor/server.ts";
import { validateQuestions, sanitizeLLMJSON, getOptionLabel, type QuestionsFile } from "./vendor/schema.ts";

const USAGE = "Usage: node interview.ts <questions.json> [--timeout <seconds>] [--no-open] [--json]";

const THEME_DIR = join(dirname(fileURLToPath(import.meta.url)), "theme");
const SNAPSHOTS_DIR = join(homedir(), ".agents", "interview", "snapshots"); // must match vendor/server.ts
const SNAPSHOT_MAX_AGE_MS = 90 * 24 * 60 * 60 * 1000;

// Permanently delete submitted-form snapshots older than 90 days. Never fails the interview.
function pruneSnapshots(): void {
	let entries: string[];
	try {
		entries = readdirSync(SNAPSHOTS_DIR);
	} catch {
		return; // no snapshots yet
	}
	const cutoff = Date.now() - SNAPSHOT_MAX_AGE_MS;
	for (const name of entries) {
		const path = join(SNAPSHOTS_DIR, name);
		try {
			if (statSync(path).mtimeMs < cutoff) rmSync(path, { recursive: true, force: true });
		} catch {}
	}
}

function parseArgs(argv: string[]) {
	let file: string | undefined;
	let timeout = 600;
	let open = true;
	let json = false;
	for (let i = 0; i < argv.length; i++) {
		const a = argv[i];
		if (a === "--timeout") timeout = Number(argv[++i]);
		else if (a === "--no-open") open = false;
		else if (a === "--json") json = true;
		else if (a === "-h" || a === "--help") { console.log(USAGE); process.exit(0); }
		else if (!file) file = a;
		else throw new Error(`Unexpected argument: ${a}`);
	}
	if (!file) throw new Error(USAGE);
	if (!Number.isFinite(timeout) || timeout <= 0) throw new Error("--timeout must be a positive number of seconds");
	return { file, timeout, open, json };
}

function loadQuestions(file: string): QuestionsFile {
	const path = resolve(file.startsWith("~/") ? homedir() + file.slice(1) : file);
	const raw = readFileSync(path, "utf-8");
	let data: unknown;
	try {
		data = JSON.parse(raw);
	} catch {
		data = JSON.parse(sanitizeLLMJSON(raw));
	}
	return validateQuestions(data);
}

function openBrowser(url: string): void {
	const [cmd, args] =
		process.platform === "darwin" ? ["open", [url]]
		: process.platform === "win32" ? ["cmd", ["/c", "start", "", url]]
		: ["xdg-open", [url]];
	execFile(cmd, args, (err) => {
		if (err) process.stderr.write(`Could not open a browser (${err.message}). Open this URL manually: ${url}\n`);
	});
}

function formatValue(value: ResponseItem["value"]): string {
	const one = (v: unknown): string => {
		if (typeof v === "string") return v;
		if (v && typeof v === "object" && "option" in v) {
			const { option, note } = v as { option: string; note?: string };
			return note ? `${option} (note: ${note})` : option;
		}
		return JSON.stringify(v);
	};
	return Array.isArray(value) ? value.map(one).join("; ") : one(value);
}

function isAnswered(r: ResponseItem): boolean {
	const v = r.value;
	const empty = v === "" || v == null || (Array.isArray(v) && v.length === 0);
	return !empty || (r.attachments?.length ?? 0) > 0;
}

function render(status: string, questions: QuestionsFile, responses: ResponseItem[], json: boolean): string {
	const answered = responses.filter(isAnswered);
	if (json) {
		const byId = new Map(questions.questions.map((q) => [q.id, q]));
		return JSON.stringify({
			status,
			responses: answered.map((r) => ({ ...r, question: byId.get(r.id)?.question })),
		}, null, 2);
	}
	const lines = [`status: ${status}`];
	const byId = new Map(responses.map((r) => [r.id, r]));
	for (const q of questions.questions) {
		if (q.type === "info") continue;
		const r = byId.get(q.id);
		const recommended = q.recommended === undefined ? "" : ` [recommended: ${Array.isArray(q.recommended) ? q.recommended.join(", ") : q.recommended}]`;
		const answer = r && isAnswered(r) ? formatValue(r.value) : "(no answer)";
		const attachments = r?.attachments?.length ? ` [attachments: ${r.attachments.join(", ")}]` : "";
		lines.push(`- ${q.id}: ${answer}${attachments}`);
		lines.push(`  Q: ${q.question}${recommended}`);
		if (q.options && (!r || !isAnswered(r))) lines.push(`  options: ${q.options.map(getOptionLabel).join(" | ")}`);
	}
	return lines.join("\n");
}

async function main() {
	const { file, timeout, open, json } = parseArgs(process.argv.slice(2));
	const questions = loadQuestions(file);
	pruneSnapshots();

	let handle: InterviewServerHandle | undefined;
	let submitted: ResponseItem[] | undefined;
	let done = false;

	const finish = (status: string, responses: ResponseItem[], code: number) => {
		if (done) return;
		done = true;
		process.stdout.write(render(status, questions, responses, json) + "\n");
		// Let the browser receive its last response before the server goes away.
		setTimeout(() => {
			handle?.close();
			process.exit(code);
		}, 300);
	};

	handle = await startInterviewServer(
		{
			questions,
			sessionToken: randomUUID(),
			sessionId: randomUUID(),
			cwd: process.cwd(),
			timeout,
			autoSaveOnSubmit: true,
			theme: {
				mode: "auto", // follow the system light/dark setting
				lightPath: join(THEME_DIR, "minimal-light.css"),
				darkPath: join(THEME_DIR, "minimal-dark.css"),
			},
			canGenerate: false, // AI "generate/review/ask" buttons intentionally disabled
			askModels: [],
		},
		{
			onSubmit: (responses) => {
				submitted = responses;
				// The form saves a snapshot and then calls /finish. Don't wait on it forever.
				setTimeout(() => finish("submitted", responses, 0), 15_000);
			},
			onFinish: async () => {
				if (submitted) finish("submitted", submitted, 0);
			},
			onDismiss: () => {
				if (submitted) finish("submitted", submitted, 0);
			},
			onCancel: (reason, partial) => {
				const responses = partial ?? [];
				if (reason === "timeout") finish("timeout", responses, 3);
				else if (reason === "stale") finish("lost (browser tab closed or disconnected)", responses, 3);
				else finish(responses.some(isAnswered) ? "cancelled with partial answers" : "skipped", responses, 2);
			},
		},
	);

	process.stderr.write(`Interview form: ${handle.url}\n`);
	if (open) openBrowser(handle.url);

	for (const sig of ["SIGINT", "SIGTERM"] as const) {
		process.on(sig, () => finish("aborted", [], 2));
	}
}

main().catch((err) => {
	process.stderr.write(`interview: ${err instanceof Error ? err.message : String(err)}\n`);
	process.exit(1);
});
