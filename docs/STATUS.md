# Vibra — current status

**0.6.1** (in release). The first published prebuilt app: the signed,
notarized universal DMG from 0.6.0, plus a fix to `Vibra --jump`, which now
prefers a running session over a finished one with the same name.

**0.6.0** (not published; superseded by 0.6.1). The first prebuilt app: a universal DMG signed with
the Developer ID of SILEX AI, Inc. and notarized by the tag's release
workflow. Homebrew and source builds stay ad-hoc signed. The Automation dialog
no longer says every copy is ad-hoc signed.

**0.5.1** (2026-12-02). Source-only, as 0.5.0. One fix: a click on a session
running as an Orca chat also switches Orca to the workspace that holds the
chat, instead of only bringing Orca forward.

**0.5.0** (2026-11-27). Source-only, as 0.4.2 was: the Developer ID
certificate does not exist yet, so no signed DMG is attached. Adds, since
0.4.2: `Vibra --wait-stats`, the test-edit sentence in **Code checks**, a
related OWASP category on Review Agent Activity findings, and the release
build scripts. Fixes Codex History listing subagent prompts as your questions,
and a click on a session running as an Orca chat opening History instead of
bringing Orca forward. CI passes 622 tests on macOS 15 (Swift 6.1.2), Apple
Silicon and Intel.

**0.4.2** (2026-11-12). Needs You lists only turns waiting on you. A Codex
app automation run, or a fleet seat that finished a `Dispatch <id>:` prompt,
ends idle. A "your turn" you go back to from the menu or a notification clears
until the session has new activity. An unanswered turn fades after 2 h, not
8 h. CI passes 513 tests on macOS 15 (Swift 6.1.2), Apple Silicon and Intel.

**0.4.1** (2026-11-12). 0.4.0 plus a build fix: 0.4.0 did not compile with
Swift 6.1, which the macOS 15 Homebrew runners use. CI now builds and tests
every push on macOS 15 (Swift 6.1.2), Apple Silicon and Intel: both pass 502
tests and keep the launched app running for 20 seconds.

**0.4.0** (tagged, not released; plan
[PLAN-2026-11-11-release-0.4.0.md](PLAN-2026-11-11-release-0.4.0.md)). Adds,
since 0.3.0: the first-use loop (**Needs You** first, across all agents, without
a restart), Return to Session in Orca terminals, **Code checks** in Session
Details, and **Review Agent Activity** with its local `incidents.json`. Fixes a
vendor usage file with usage after today being compared instead of refused.
Verified **2026-11-11** on macOS 27.0.1 / Swift 6.4: `make test` 502 tests
in 60 suites, including the four privacy canaries; `make install` produced a
bundle whose `CFBundleShortVersionString` reads 0.4.0; the installed binary's
`--incidents --days 7` and `--query` exit 0; `tools/readme-anchors.sh` exits 0.

**2026-10-05 — Idle CPU 27% → <1%.** A self-sustaining refresh loop: Vibra's
own read-only Cursor query wrote SQLite's `-shm` wal-index, FSEvents reported
it, and the `-shm` mtime in the database fingerprint made every refresh look
like a change to the next — about 4 full refreshes a second with Cursor
closed. `-shm` is no longer watched, polled or fingerprinted, and Cursor's
database is polled instead of its whole directory watched. Each refresh is
also cheaper: the Cursor query is limited to the activity horizon, the
Claude/Codex trees are re-listed only where a directory's mtime moved, and
descriptors use a bare `lstat`. Verified **2026-10-05**: `make test` 172
tests (7 new); `--bench` warm refresh 33 ms → 2.5 ms; `--dump-sessions`
identical old vs new; installed app used 0.2 s CPU in 60 s. Record:
[FIX-2026-10-05-cpu.md](FIX-2026-10-05-cpu.md).

**2026-09-27 — SF Symbols icons on the History controls.** Every History
button keeps its text label and gains an SF Symbol beside it (Copy
`doc.on.doc` in both places, Copy Path `link`, Open `arrow.up.forward`); the
Tasks and Timeline section headers carry `checklist` / `clock` between the
disclosure triangle and the word, through a file-private `NSImage.vibraSymbol`
helper — an unresolvable name yields nil and the control stays text-only.
Menu bar, emoji state dots and the report window untouched. Verified
**2026-09-27**: `swift build` clean, `make test` 165 tests + canary;
`--show-history --snapshot` still 980×568 / 175 chars / 7 lines; a flattened
window snapshot eyeballed all six symbols beside their labels (temporary
selection/expansion driver removed before the gate; live hover check blocked
by the locked screen, recorded in the plan). Plan gate and code gate both
unanimous at round 1. Record:
[PLAN-2026-09-27-icons.md](PLAN-2026-09-27-icons.md).

**2026-09-27 — OpenCode/Hermes rows no longer alert on click.** Those two
agents publish no session→process link, so their menu rows now render gray
with a tooltip explaining why instead of a modal that could only ever repeat
itself; clicking their "waiting for you" notifications clears them silently.
`ProcessLocator.canJump` pins the mapping per agent (exhaustive over
`AgentKind`), 165 tests green; README troubleshooting entry. The alert is
unchanged for Claude Code/Codex, where "the process has exited" is news.
*Superseded 2026-11-08:* a row with no jump path is no longer disabled —
clicking it opens its details, and clicking its notification opens the details
too. The mapping is `ReturnRoute` now, and `canJump` is gone.

**2026-09-27 — History window UI, wave 2 (`the reference dashboard` borrow).** Adds each
question's transcript path row (Copy Path / Open) and its session id in the
detail pane, on-demand **Tasks** and **Timeline** sections for Claude Code
(read only on selection, capped at 12/60 rows, released on close), and
⌘F / ⌘⇧C / ⌘J / Esc inside the History window. Verified **2026-09-27**:
`swift build` clean, `make test` 164 tests + canary (8 new); a temporary
in-process driver passed 40/40 checks (selection metadata, path row, sections,
both disclosure toggles, keyboard handlers, close/reopen clearing) and its
app-rendered snapshots were eyeballed collapsed and with both sections
expanded; `--show-history --snapshot` still prints status and day headers only
(175 chars, 7 lines). Real input injection was blocked when the screen
re-locked mid-session (documented in the plan; keyboard routing covered by
synthetic NSEvents through the real window handlers, window opened earlier via
real AX). Fixes found during verification: section stacks needed explicit
alignment pins, disclosure headers needed their own visible labels, and
programmatic text now refits its frame. Plan gate unanimous at r1 (both
reviewer seats). Record:
[PLAN-2026-09-27-history-ui.md](PLAN-2026-09-27-history-ui.md).

**2026-09-27 — History window UI, wave 1 (`the reference dashboard` borrow).** Merged to
`main` and pushed: `568b008` (approved plan) and `4a9005c` (code), diff
`a530ab8..4a9005c`. Adds per-agent counts in the menu headers
(`Claude Code · 3` style, superseded 2026-11-08 by the cross-agent `Needs You`
and `Running` sections), a side-by-side History detail pane (read-only,
selectable question text, in-place Copy, close/reopen clears it), tab-separated
Copy of the visible rows, per-agent counts in the filter popup, and an
empty-state label. Verified **2026-09-27**: `swift build` clean, `make test`
156 tests + canary; menu structure read back over AX (header followed by
exactly N rows); the History window opened from the menu on a fresh bundle at
980×568 with both Copy messages, popup counts and the empty state exercised on
the real window by a temporary selftest driver (38 checks PASS, both live and
non-live branches, driver removed afterwards); `--show-history --snapshot`
prints status and day headers only, no question text; live-window OCR matches
the status line and `All agents (83)`. Gates were unanimous at every round:
plan r1–r4, code gate r1 (both reviewer seats `IMPL-APPROVED` plus the
implementer's written vote against diff `7e421da8`), final text confirmed.
Record: [PLAN-2026-09-27-history-ui.md](PLAN-2026-09-27-history-ui.md).

**0.3.0** (released 2026-11-07, tag `v0.3.0`). Verified
**2026-09-26** on macOS 15 / Swift 6.1.2: `make test` 156 tests, `make bench`
PASS (0 bytes on an unchanged refresh; cold 0.47 s, 254 sessions), History,
Settings and `--query` checked against this machine's real data, Hermes
discovery checked against a real `state.db`. Adds Phase 4: History,
`--query`, Settings, Hermes. The same tag also shipped the performance
suggestions and the Claude Code token-count fix, verified in
[PLAN-2026-11-03-perf-suggestions.md](PLAN-2026-11-03-perf-suggestions.md).

**0.2.0.** Last verified **2026-09-21** on macOS 15.7.3 / Swift 6.1.2 from a
clean clone and a full clean rebuild; before that, **2026-09-20** on a Mac mini
(M4, macOS 26.6.2) against a 488-file, 339 MB session corpus, with `.build`,
`build/` and `/Applications/Vibra.app` all deleted first.

Changes in 0.2.0 are in the next section; older measurements below it still
refer to the 2026-09-20 run.

## Verdict

**Usable day to day.** Phases 0, 0b, 1 and P2.1 are closed: Vibra runs
continuously (0.4.0 averaged 0.7% CPU over one 60 s sample with agents
writing, measured below), reports live agent state, alerts when a session
wants you, focuses the terminal a session runs in, and produces a rolling
usage report.

Homebrew distribution ships as a source formula (P3.3), and Sparkle was cut
because an updater is network egress (P3.2). What remains on the roadmap is
Developer ID signing (P3.1), blocked on a paid Apple Developer account, and the
deferred OpenClaw adapter (P4.5). *(Earlier this line also
listed P2.2 as having no viable target; P2.2 has since been done — Cursor and
VS Code Copilot Chat, see the table below.)*

| Phase | Step | State |
|---|---|---|
| 0 | P0.1 Stop re-parsing the world | ✅ Done |
| 0 | P0.2 Bounded-memory parsing | ✅ Done |
| 0 | P0.3 OpenCode permission column | ⊘ Cut — already implemented |
| 0b | P0b.1 Make the notifier testable | ✅ Done |
| 1 | P1.1 Terminal jump-back | ✅ Done (v1) |
| 1 | P1.2 Usage figures stay local | ✅ Decided — no network, ever |
| 1 | P1.3 Weekly report card | ✅ Done |
| 2 | P2.1 Auto-detect installed agents | ✅ Done |
| 2 | P2.2 More adapters | ✅ Done — Cursor, VS Code Copilot Chat |
| 4 | P4.1 History window (no storage) | ✅ Done 2026-09-26 |
| 4 | P4.2 `--query` JSON | ✅ Done 2026-09-26 |
| 4 | P4.3 Attention-rule settings | ✅ Done 2026-09-26 |
| 4 | P4.4 Hermes adapter | ✅ Done 2026-09-26 — states fixture-only |
| 4 | P4.5 OpenClaw adapter | ⏸ Deferred — not installed here |
| 4 | P4.6 Code checks in Session Details | ✅ Done 2026-11-08 |
| 4 | P4.7 Review Agent Activity | ✅ Done 2026-11-09 |
| 3 | P3.1 Developer ID signing | ⛔ Blocked on a user decision |
| 3 | P3.2 Sparkle auto-update | ⊘ Cut — an updater is network egress |
| 3 | P3.3 Homebrew distribution | ✅ Done (source formula) — a signed cask still needs P3.1 |

## Measured

Measured **2026-11-11** on 0.4.0, macOS 27.0.1, one run each unless noted, with three
agent sessions writing to disk during the run.

| Metric | Value | Target | |
|---|---|---|---|
| CPU, running app | 0.44 s of CPU in 60 s (0.7%) | < 2% | ✅ |
| RSS, running app | 78 MB | < 60 MB | ⚠️ over |
| Cold refresh | 7.53 s, 176 MB read, 332 sessions | — | not compared with 0.3.0 on this corpus |
| Unchanged refresh | **0 bytes** on a frozen copy of the transcripts (2 runs); 22 KB live, the bytes agents appended between refreshes | 0 bytes | ✅ |
| Tests | 502 in 60 suites | — | ✅ |
| Bundle | 3300 KB (`du -sk`), ad-hoc signed | Developer ID | ⚠️ |

Reproduce with `make bench` and `make test`. On a machine where agents are
writing, `make bench` reports the bytes they append; point `VIBRA_HOME` at a
frozen copy (`cp -Rc`) to measure an unchanged refresh. The table before 0.4.0
showed idle CPU 0.0%, RSS 43–76 MB, cold start 0.64 s with 13 MB read, and a
632 KB bundle, on a smaller corpus; the 0.2.0 verification below measured 42–46
MB RSS.

Two notes from those earlier measurements, not rechecked on 0.4.0. **RSS was a
range**: 43, 68, 70, 75 and 76 MB across runs, so the single 0.4.0 value above
is one sample. **CPU spiked to 5–12%** when an agent wrote to disk and FSEvents
fired a refresh, and returned to 0.0% idle right after.

## 0.2.0 — 2026-09-21, macOS 15.7.3 / Swift 6.1.2

A clean clone, `make build`, `make test`, `make probe`, `make install`. Build is
warning-free, **76 tests** pass (66 before), adapters read live sessions, the
app idles at 0.0–0.1% CPU and 42–46 MB RSS. Four bugs, all found on macOS 15
where the macOS 26 pass could not have shown them, and all fixed.

### 1. `--test-notification` trapped instead of reporting

`dispatch_assert_queue_fail`, SIGTRAP, exit 133, and **no output at all** —
it died before the first `print` could flush. Top-level code in `main.swift`
is `@MainActor` under Swift 6, so the UserNotifications callbacks inherited
that isolation while being invoked on a background dispatch queue. Both
handlers are `@Sendable` now. This mattered beyond itself: the README points
at this command as *the* way to find out whether notifications work, so while
it crashed there was no way to answer that question. (`c788703`)

### 2. Delivered notifications were never withdrawn

`NotificationSink` had only `deliver`; `removeDeliveredNotifications` was
called nowhere. A "your turn" banner for a session you had already answered
stayed in Notification Center for the whole login. It could not have been
fixed by adding the call alone — `deliver` used `UUID().uuidString` per post,
so there was no stable handle to withdraw by, and repeat alerts for one
session stacked as separate entries.

Notifications are keyed by session id now, and pulled when the session leaves
the attention state, disappears, or Vibra quits. The debounce is deliberately
**not** cleared on withdrawal: it exists for state flicker, and clearing it
would let a flickering session re-alert. Seven new tests, including the two
that would silently undo the feature (still-waiting must not withdraw, flicker
must not re-alert). (`801b6d8`, `cb12a97`)

Verified live against the Notification Center database, not by eye: a real
alert carried a Claude Code session id as its identifier; re-posting replaced
the entry instead of stacking; a session still in `awaitingInput` kept its
notification; quitting removed it; three `--test-notification` runs left one
notification instead of three.

### 3. Terminal jump-back never worked, and blamed tmux for it

Clicking a session reported *"No terminal owns ttysNNN — the session is
probably inside a multiplexer such as tmux, screen or herdr"*. On a plain
iTerm2 tab that is false, and it sent the user looking for a problem they did
not have.

The real chain: `Info.plist` had no `NSAppleEventsUsageDescription`, so macOS
refused the Apple Event outright and **never prompted**, which meant Vibra
could never be granted Automation permission at all. `NSAppleScript` returned
-1743, `runAppleScript` collapsed every error into `false`, and the caller read
that as "no terminal owns this tty".

Three fixes: the Info.plist declares why it sends Apple Events, so the first
click prompts; `errAEEventNotPermitted` is distinguished from an ordinary miss
and surfaces with the settings path; and when no tab really does own the tty,
the explanation comes from **walking the process ancestry** rather than being
assumed. `--locate` prints the verdict too, so the question a failed jump turns
on can be answered without clicking anything:

```
   pid=5957 tty=ttys000 cwd=/Users/…/workplace
   tty owner: emulator iTerm2 - jumpable
```

(`b45f0ad`)

### 4. TCC grants did not survive a rebuild, and a failed signature was silent

An ad-hoc bundle has no identity, so macOS pins its TCC grants to the exact
code hash. Measured: the Automation grant's `csreq` was 40 bytes — `fade0c00…`
followed directly by the cdhash. Every rebuild that changes a byte of the
binary revokes it. Reverting the source does not undo that either: change a
string literal, rebuild, cdhash changes; revert it, rebuild, and **the cdhash
does not come back**. A release build stops being byte-reproducible once the
build cache has been disturbed.

`SIGN_IDENTITY` signs with a named certificate instead — a self-signed
code-signing certificate in the login keychain is enough, no Apple account and
no network. The designated requirement then names the certificate, and the
re-issued grant's `csreq` is 76 bytes containing `ai.silexlab.vibra` plus the
certificate hash, **with no cdhash in it**. Unset, the build is ad-hoc exactly
as before, so a fresh clone and CI are unaffected.

Signing failure is also fatal now, and its stderr is no longer hidden. An
unsigned bundle still launches, so a swallowed error there does not look like a
build problem — it looks like notifications and jump-back being mysteriously
broken, days later. That is not hypothetical: it happened during this work and
cost a full round of debugging the wrong layer. The recipe additionally checks
what it *produced*, because asking for an identity and silently getting ad-hoc
is the failure that hides best. (`6bd5131`, `6e7adee`)

### Measured on the rebuild test

| | before rebuild | after rebuild |
|---|---|---|
| cdhash | `050f3998…` | `cba7f543…` (changed, as ad-hoc would need) |
| TCC grant row | `fade0c00…f067ca2a…` | **byte-identical, not re-issued** |
| `codesign --verify` | satisfies its DR | satisfies its DR |

### Two traps worth carrying forward

- **Notification Center's `record` table retains rows after a notification is
  removed.** `delivered` is the live list (one row per app, a blob of raw
  16-byte UUIDs). Reading `record` said a withdrawal had failed when it had
  succeeded, and that misreading produced a whole `.terminateLater` barrier for
  a race that does not exist — reverted before it was committed. Full account
  in `docs/FIX-PLAN-notifications.md`.
- **Two bundles with the same id means LaunchServices picks one, and not
  necessarily the installed one.** A permission check was run against the
  `build/` copy without anyone noticing and read as "the permission does not
  work"; the two copies have different code hashes and do not share TCC grants.
  `make install` now deletes the build copy.

### Still not verified

Notification *authorization* had to be enabled by hand (System Settings →
Notifications → Vibra) — ad-hoc signing refuses it by default, and that
remains true for a fresh clone. Automation permission likewise needs one
approval; the certificate is what makes that approval outlive rebuilds.

## Verified on the current install

- `--agents` — three agents detected, with source counts and last write.
- `--probe` — 5 live sessions, states correct.
- `--bench` — unchanged refresh reads **0 bytes**.
- `--test-notification` — authorization granted, notification posted.
- `--report` — per-day figures matched an **independent** recomputation
  straight from the raw transcripts, on every day in the window.
- Menu bar item and the `Usage Report…` window — **confirmed by the user**.

## What works, verified against real data

- **Six adapters** — Claude Code, Codex and VS Code Copilot Chat JSONL logs; OpenCode, Cursor and Hermes SQLite. Hermes states are checked against fixtures only.
- **Agents are detected, not assumed.** An agent with no state on disk is never
  polled, so supporting one nobody installed costs nothing.
- **Live state classification.** Verified by driving a real Codex session:
  `working` at t+2s → `awaitingInput` at t+4s.
- **Terminal jump-back**, via an exact chain — session id → pid → tty → tab —
  with no working-directory guessing. Verified on the hard case: two Claude
  sessions sharing one directory resolved to *different* ttys.
- **Rolling 7-day usage report**, attributing tokens to the day they were
  incurred rather than to the day a session happened to end.
- **Notifications**, after the user enables them in System Settings.
- **Usage and cost** per model, reporting `n/a` rather than a guess for
  unpriced models.
- **Robustness.** Torn final lines, binary garbage, empty files, a corrupt
  SQLite file and a fully absent agent all degrade cleanly, each under test.

## Safety properties

- **No network egress at all.** No account, no telemetry, no update ping.
- **Vibra installs nothing into your agents.** No hooks, no plugins, no
  statusline, no wrapper binaries. It only reads files the agents already
  write. This matters: the commercial tool this project was written against
  installed 14 hooks into `~/.claude/settings.json`, 10 into
  `~/.codex/hooks.json`, a Copilot hook, an OpenCode plugin, and replaced the
  Claude Code status line — all of which survived uninstalling its app, and
  kept executing on every tool call. Vibra is a passive reader by design, so
  removing it leaves no hook behind. Deleting the app leaves its saved data,
  which `rm -rf ~/Library/Application\ Support/Vibra` and
  `defaults delete ai.silexlab.vibra` remove.
- **Credential stores are not queried, and secrets are not kept or emitted.**
  `opencode.db` holds auth tokens beside session data, and `~/.claude/sessions/`
  holds `.key` files beside the JSON; the adapters open them read-only with
  explicit column and file allowlists. Some features read more in memory than
  they keep: incident and Code checks parsing reads raw tool records, and Return
  to Session in Orca reads the agent's start-up environment, which can hold a
  hook token, to keep only `ORCA_TERMINAL_HANDLE`. **Canary tests** assert
  sentinel secrets reach no output. `make test` fails if a canary did
  not run. The canary assertions and the did-not-run check are both
  mutation-tested.

## Known gaps

| Gap | Impact | Fix |
|---|---|---|
| RSS sometimes exceeds the 60 MB target | Minor. Flat within a run, not leaking. | AppKit + cold-parse high water |
| **Notch overlay has never executed** | Unknown. `makeIfSupported()` returns nil on this hardware, so the code path has never run once. | Needs a notched Mac |
| **Terminal.app jump path unexercised** | Unknown. It was not running during testing; only iTerm2 was verified. | Run Terminal.app and retest |
| Jump-back unavailable inside tmux and screen | tmux and screen own their panes' ptys, so the emulator never sees them. Vibra refuses to guess. *(herdr was listed here too; herdr panes are now jumpable via `HerdrLocator` — see [troubleshooting.md](troubleshooting.md).)* | Inherent; documented |
| OpenCode not locatable | Its sessions cannot be jumped to at all. | Needs a published pid link |
| OpenCode usage cannot be dated | Its tokens appear on a separate "undated" line in the report. | Needs per-record timestamps |
| OpenCode `ev=unknown` | Rarely reports `needs approval`. The column is read and tested; the live transition has never been observed. | Observe a real approval prompt |
| Ad-hoc signed | macOS refuses notification authorization until enabled by hand. | P3.1 — needs a paid Apple account |
| ~~Repo is private~~ | *Resolved:* the repository is public under Apache 2.0. Install is still source-only — see P3.1. | — |

## Honest note on the cost figures

Dollar figures are token counts times published per-model rates: an
**estimated API-equivalent value**, not a bill. On a subscription you pay a
flat fee, and these numbers say what the same usage would have cost at list
price. A model with no published rate is reported as unpriced, never as $0 —
free and unknown must not look alike.
