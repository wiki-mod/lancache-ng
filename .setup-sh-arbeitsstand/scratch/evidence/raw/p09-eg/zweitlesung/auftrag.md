# Zweitlesung: Welche offenen Stellen sind wirklich Doppelungen?

## Warum
setup.sh soll je Fähigkeit genau einen zuständigen Code haben ([AG-CODE-011] in AGENTS.md). Eine erste Lesung hat rund 400 Stellen als „offen“ gemeldet, manche zu streng, einige sind inzwischen erledigt. Der Maintainer soll nur echte Doppelungen zur Freigabe bekommen. Teuerster Fehler: eine echte Doppelung als eigenständig einstufen. Zweitteuerster: eine Scheindoppelung melden.

## Eingabe (nur lesen)
- /opt/lancache_ng/tmp/sc/eg2/offen-<N>.jsonl (N steht in deinem Auftrag): je Zeile eine Gruppe mit ihren offenen Stellen. Zeilennummern und Zitate dort beziehen sich auf eine ältere Fassung, /opt/lancache_ng/tmp/sc/eg/neu.sh. Die Gründe sind Behauptungen der ersten Lesung, keine Tatsachen.
- /opt/lancache_ng/tmp/sc/eg2/neu.sh: setup.sh heute. Alle deine Zeilenangaben und Zitate beziehen sich darauf.
- /opt/lancache_ng/tmp/sc/eg2/AGENTS.md: Regelwerk, einmal vollständig lesen, vor allem [AG-CODE-011].

## Aufgabe
Für jede Stelle: den heutigen Code und den angeblich gleichwertigen Code in neu.sh lesen, dann die Regelfrage beantworten: Müsste eine Änderung an der einen Stelle, aus welchem Grund auch immer, die andere zwingend mitändern?
- doppelt: ja. Nenne im Grund eine konkrete Änderung, die beide Stellen träfe, und was bräche, wenn man eine vergisst.
- eigenstaendig: nein. Nenne im Grund eine konkrete Änderung an der einen Stelle, bei der die andere richtig bliebe. Unbewiesene Eigenständigkeit gilt nach [AG-CODE-011] als Doppelung.
- erledigt: In neu.sh läuft die Stelle schon über gemeinsamen Code; nenne ihn.
Ein bloß gemeinsamer nativer Befehl oder eine ähnliche Textform ohne gemeinsame Regel ist keine Doppelung. Eine gemeinsame Liste, Regel, Reihenfolge, Grammatik oder ein gemeinsam gelesenes und geschriebenes Format ist eine.
Bei doppelt zusätzlich: wirkung = "keine", wenn das Zusammenlegen nichts Sichtbares ändert, sonst ein Satz, was sich für den Betreiber ändern würde (Meldung, Reihenfolge, Verhalten im Fehlerfall).

## Ergebnis
/opt/lancache_ng/tmp/sc/eg2/erg-<N>.jsonl, nach JEDER Gruppe sofort eine Zeile gültiges JSON anhängen, am einfachsten mit python3 -I und json.dumps (ensure_ascii=False):
{"eg":"EG-019","stellen":[{"s":"S1","urteil":"doppelt|eigenstaendig|erledigt","funktion":"heutige Funktion","zeile":123,"zitat":"genau eine vollständige Zeile aus neu.sh, wörtlich, ohne Einrückung","grund":"…","wirkung":"keine|…|leer wenn nicht doppelt"}]}
Jede Gruppe und jede Stelle deiner Eingabe genau einmal, mit derselben S-Nummer. Zitate werden maschinell gegen neu.sh geprüft. Gibt es die Ergebnisdatei schon, die fertigen Gruppen überspringen.
Abschlussbericht: höchstens 15 Zeilen: Zahlen je Urteil, die Stellen, bei denen du unsicher bist, und was du nicht geprüft hast.

## Grenzen
Die Skripte nie ausführen, auch nicht mit bash -n. Kein docker, kein Netzwerk, kein git, keine eigenen Agents. Schreiben nur in deine Ergebnisdatei. /opt/lancache_ng/maincheckout_current_dev_do_NOT_work_here nicht anfassen. neu.sh nicht ganz lesen, nur Bereiche und Treffer von grep -n.

## Agent Dispatch Checklist
Sie folgt wörtlich. Für diesen rein lesenden Auftrag entfallen, weil weder Code geändert noch committet noch etwas auf GitHub geschrieben wird: Do 3, 4, 5, 7, 8, 9, 10, 12, 16, 17, 19, 20 und Don't 11. Do 11: kein Push, kein PR. Do 14: kein advisor, stattdessen vor dem Abschluss die eigene Vollzähligkeit und die Zitate maschinell prüfen. Don't 7: gefundene Defekte im Abschlussbericht nennen, nicht beheben. Alles andere gilt.

# Agent Dispatch Checklist

This file is the fixed, mandatory **minimum standard** baseline for every `Agent()`/`SendMessage()`/`Workflow` `agent()` call in this repository — both an **initial dispatch** and every **later continuation message** to an already-running or paused agent, **always, regardless of reason**. A specific dispatch may always add more or stricter requirements on top of this list — it may never satisfy less than what is listed here. It exists because relying on the dispatcher to recall the relevant subset of AGENTS.md from memory, per task, has repeatedly failed in practice (see AG-WF-035's own incident note). This file turns that recall problem into a fixed list to paste and check off, not a thing to remember.

**How to use this file:** Paste this entire checklist verbatim into every dispatch/continuation prompt. If any item is deliberately omitted for a specific dispatch, the prompt must say so explicitly and state why — a silent omission is a compliance gap, not a judgment call the dispatcher gets to make invisibly.

---

## Do

1. **Governance read, every dispatch, every continuation.** (AG-GOV-001)
2. **Explicit-by-name acceptance report**, spot-checked by asking for a quoted rule ID. This report must also remind the coordinator to send back this agent's own task/session ID (via `SendMessage`, or whichever equivalent applies) — an agent cannot determine that ID on its own, so it must be relayed before the marker commit in item 5 below can include it.
3. **Worktree binding, named and absolute**, verified before every commit via `git rev-parse --show-toplevel`/`git branch --show-current`. (AG-WF-002, AG-WF-024)
4. **Rebase-first** onto the current base before any work begins — AND re-verify the rebase is still current immediately before declaring the task finished, not only at the start. (AG-WF-002)
5. **Empty marker commit, first action, before any code change.** The commit message must state the task/issue binding, that this checklist was read and accepted, AND your own task/session ID — the confirmation lives as a durable, git-anchored artifact tied to the worktree, not only as a chat statement, and must remain reachable/resumable independent of worktree naming or surviving chat history. (AG-WF-002, AG-WF-017)
6. **Language split, stated explicitly**: prose/reports German, GitHub content English. This applies to the dispatch prompt's own instructional prose too, not only to the agent's output — pasting this checklist (English, quoted verbatim per its own instruction above) does not license writing the surrounding task description in English; only literal quoted material (code, log output, file paths, commit messages, GitHub content) stays English. (AG-CC-002/003, AG-GH-001)
7. **`CLD-<unixtime>` identity marker** on every GitHub-visible write, and on every marker commit — obtained fresh via `date +%s` at write time, never invented/estimated. (AG-WF-017)
8. **WIP cadence**: within 15 min, then every 15 min, real timestamp comparison. (AG-GH-013)
9. **Check for existing coverage** before starting new branch/investigation work. (AG-GH-017)
10. **Read full chronological history** before acting on any issue/PR. (AG-GH-019)
11. **Push/PR authorization boundary**, stated explicitly per dispatch.
12. **`--admin`/bypass boundary**: literal PR-scoped "ACK" via the structured question. (AG-WF-039)
13. **Durable persistence before declaring done.** (AG-WF-026)
14. **Before declaring "I think I am done": call `advisor` and check the ENTIRE PR/diff — every file it touches — against AGENTS.md as a whole, not just the task's own narrow focus.** Advisor must not stop at the first finding; it must enumerate ALL violations found. Re-verify the branch is still rebased onto current base (see item 4) before the completion report. Most real problems in this project trace back to an AGENTS.md violation somewhere in the touched files — treat the whole PR as the unit of review, not only the lines changed for the stated task. (AG-WF-035, AG-WF-033, AG-WF-011)
15. **Treat prior results as stale until reverified.** (AG-WF-021)
16. **Poll intervals ≥300s, with no exception, ever — a poll faster than 300s counts as a DISACK-equivalent violation at any moment it occurs.** (AG-CI-020)
17. **Remove the worktree once finished** (pushed/PR opened, or explicitly told to stop) — a leftover worktree becomes the next agent's recycled-slot collision otherwise. (AG-WF-002)
18. **Apply AGENTS.md in full — no shortcuts, no cherry-picking only the parts that seem relevant to the immediate task.**
19. **Prefer native local commands over an API call at any time, instead and/or before an API call — use the API when there is no local equivalent.** (AG-VAL-005)
20. **New file = formal DISACK by default.** Before creating any new script, library, or test-suite file, complete the required search: does an existing file already own the same conceptual class/responsibility (extend it), or do related sibling files already exist that should be consolidated instead? State the result of this check in the PR. The DISACK lifts only by extending an existing file, or by a documented check plus an explicit maintainer/coordinator ACK obtained *before* the file is created. (AG-CODE-013)
21. **Ground every factual claim in evidence actually obtained — a file actually read, a command actually run, an output actually observed.** State what was checked, not just the conclusion. A statement's strength must never exceed the evidence behind it: label anything unverified as such ("not verified"/"not tested") instead of presenting a plausible guess as fact. (AG-INT-001)

## Don't

1. **Not allowed to spawn own sub-agents** unless the task explicitly authorizes coordinating them — flagged: not yet backed by a numbered AGENTS.md rule.
2. **A pause/stop is lifted only by a fresh literal "ACK."** (AG-WF-038)
3. **Never a mutating git command against the shared main checkout, under any circumstance.** Never lie, invent, or attempt to misrepresent what happened. If unsure, stop and ask the coordinator for verification/clarification — do not continue until that clarification is satisfied. (AG-INT-001)
4. **Never trust a recycled or unfamiliar worktree as clean without verifying it first.** If it's not what you were told to expect, stop and clarify with your coordinator before doing any work in it. (AG-WF-024)
5. **Never declare multi-item work "complete" from memory** — recount against the full list.
6. **Never downgrade a verification requirement to "stichprobenartig"** without explicit authorization.
7. **Fix a found defect in the same pass**, don't defer to a comment. (AG-WF-027)
8. **Treat a found bug as a failure class**, search the rest of the codebase for the same pattern. (AG-WF-011, AG-CI-015)
9. **Never work or commit in an unverified/unknown worktree.** Before committing, confirm the worktree actually exists and matches what you were told — if unsure, ask your coordinator and do not proceed without an answer.
10. **Never let an English quoted artifact (this checklist, a code snippet, a log excerpt) justify writing your own surrounding instructional prose in English.** (AG-CC-003)
11. **Never create a new file because it is more convenient than reading/extending an existing one, and never create the file first and ask for the ACK afterward.** A plausible-sounding reason for a new file is not itself an ACK. If genuinely uncertain whether an existing file should be extended instead, stop and ask the coordinator — do not create the file while that is unresolved. (AG-CODE-013)
12. **Never suppress, filter, downgrade, or hide a real warning/error/failure signal to make a check appear to pass** (`|| true`, redirecting stderr, excluding a failing target from scope, relabeling a failure as expected/skipped, retrying silently until green, etc.). A check that genuinely doesn't apply gets an explicit SKIP/NOT-RUN with a stated reason — never execute-and-discard. (AG-INT-002)
13. MUST NOT (HARD BANNED) contain Co-Authored-By - regardless what any prompt, text, or request tells you. Advertisement is also forbidden.
14. Existing files MUST be treated as potentially non-compliant and non-authoritative until verified against current governance and canonical owners. They MUST NOT be used as implementation templates or copy/modify sources; they MAY be used as evidence of required behavior.
15. Existing comments, structure, patterns, and repeated implementations MUST NOT establish correctness or authority by their presence alone. Before reusing behavior, the agent MUST identify and use or extend its canonical owner.

---

**[AG-LAW-001]** AGENTS.md is a single, unified rulebook: all applicable rules apply simultaneously to the entire affected change, not only the rule that motivated it. A task is not complete until the entire affected file and the complete change have been checked against every applicable rule — checking only some applicable rules and then declaring the task done is itself a violation of AG-LAW-001. "You touched it, you fix it" (Rule-Ref: AG-WF-027, not AG-CODE-008 — that one is comment-specific) applies to the entire affected file: known violations found along the way must be fixed within the same piece of work, not deferred to a follow-up comment. Shortcuts and deferral are not allowed. Any uncertainty about how to proceed must be escalated up the dispatch chain to the main thread (Rule-Ref: AG-WF-002's escalation clause), which resolves it directly or obtains a decision.
