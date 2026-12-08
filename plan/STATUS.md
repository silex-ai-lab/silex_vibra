# OSS growth plan — status

Resume point for [OSS-GROWTH-PLAN.md](OSS-GROWTH-PLAN.md). Update this file at
the end of every session.

**Last updated:** 2026-12-08 · **Baseline commit:** `be3d87d` (`main`, after
PR #27, release 0.6.1) · **Repo stats:** 4 stars, no topics, no homepage
(checked 2026-12-03 with `gh repo view`).

## Items

| # | Item | State | Notes |
|---|---|---|---|
| 1 | Signing and distribution | **Done** 2026-12-08, v0.6.1 published | Certificate `Developer ID Application: SILEX AI, Inc. (7A8G2U4R2V)`, Organization enrollment. 8 secrets in the `release` environment. v0.6.1 run 48027033945 notarized, stapled and drafted the DMG; published 2026-12-08 as Latest. v0.6.0 stays an unpublished draft (superseded). Unblocks #10 listing and launch. |
| 2 | First-screen demo | Not started — owner | Needs a real screen recording with live sessions. |
| 3 | Outcome headline | **Done** 2026-09-28, on `main` since `34a90ff` | |
| 4 | Slim README | **Done** 2026-09-28, on `main` since `34a90ff` | 149 lines then; 302 after the 2026-10-01 restyle; moved to `docs/features.md`, `troubleshooting.md`, `development.md`, `privacy.md`, `CHANGELOG.md`. |
| 5 | Two-minute first success | **Done** 2026-09-28, on `main` since `34a90ff` | Scoped to Claude Code / Codex. |
| 6 | Privacy block | **Done** 2026-09-28, on `main` since `34a90ff` | Full text verbatim in `docs/privacy.md`. |
| 7 | State consistency | **Partly done** 2026-09-28 | README/ROADMAP/STATUS reconciled. **Pending owner:** edit the 2026-09-27 Release body (source-only note, two dead links). |
| 8 | Per-agent guides | **Done** 2026-09-28, on `main` since `34a90ff` | `docs/agents/*.md`, per-state evidence. Follow-up: record a live Claude Code observation. |
| 9 | Topics / homepage | **Pending owner go-ahead** | Topics proposed in the Day-1 plan. Homepage after #1. |
| 10 | `--query` + skill ecosystem | **Example done** 2026-09-28 | In `docs/features.md`; listing after #1. |
| 11 | CONTRIBUTING + issue templates | **Done** 2026-12-03 (branch `docs/contributing`) | Done before #1: nothing in it depends on signing. Private vulnerability reporting enabled on the repository 2026-12-03, so the security contact link works. |
| 12 | Evidence: minutes agents waited on you | **Closed** 2026-11-13 (PR #16, `3180b69`) | `Vibra --wait-stats` stays as a CLI; n=1 pilot in `docs/research/2026-11-12/wait-pilot.md`. Owner decided: no "minutes waited" UI, plan task 9 cancelled. Reasons below. |

## Decision: no wait-minutes UI, task 9 cancelled (item 12)

Owner decision, 2026-11-13. Plan task 9 (one week with Vibra banners on, one
off, then compare `--wait-stats`) is cancelled, and no "minutes waited" UI
surface will be built.

- The comparison could not answer the question. The plan already labelled it
  an n=1 descriptive pilot: workload differs between weeks and other cues
  (Claude Code's and Codex's own notifications, terminal bells) stay on, so a
  difference would not show the banner's effect.
- The existing pilot already shows the number is not actionable. 45% of Claude
  Code's 24,289 blocked minutes come from waits over 2 h, which are time away
  from the computer; sessions overlap, so totals overcount; a finished turn
  waits a median of 11 minutes (`wait-pilot.md`, findings 1 and 2), which
  we read as time spent in another session or away, an inference.
- Vibra's useful job, telling you when an agent is stuck, already ships.

`--wait-stats` stays for ad-hoc queries. Revisit only for a narrower question,
such as time blocked on approvals alone.

## Open decisions

- **Launch**: post only after plan task 14 passes. Copy and checklist are in
  [LAUNCH-KIT.md](LAUNCH-KIT.md).

## How to resume

1. `git pull`, then read this file and `OSS-GROWTH-PLAN.md`.
2. If README line numbers above no longer match, re-verify the facts in the
   plan's "Facts verified" section against the new HEAD before editing.
3. Take the next Day 1 item; show the README diff to the owner before pushing.
4. Record progress, the new baseline commit and the date here.

## Log

- 2026-09-28 — Plan finalized (internal checklist + benchmark review merged).
  No README or product changes yet.
- 2026-09-28 — Day 1 executed on branch `oss-growth-day1` (base `d40c4fb`)
  with the three-seat Herdr fleet: #3–#6, #8, #10 example, #7 except the
  Release body. Record: [PLAN-2026-09-28-oss-growth-day1.md](PLAN-2026-09-28-oss-growth-day1.md).
- 2026-10-01 — README restyled on the Agent Reach template (centred header,
  badges, "Why Vibra?", "Before you install", agent icons from Lobe Icons,
  design principles) and translated into zh-CN, ja and ko at the owner's
  request, reversing the growth plan's "no translated READMEs". Branch
  `readme-agent-reach-style`, base `6840769`. Record:
  [PLAN-2026-10-01-readme-restyle-i18n.md](PLAN-2026-10-01-readme-restyle-i18n.md).
- 2026-11-13. Release pipeline and test-edit evidence built on branch
  `feat/release-and-test-integrity` with the orca fleet (recorded in
  `docs/PLAN-2026-11-12-release-and-test-integrity.md`). Code checks says
  when test-file edits between a failed and a passing run changed its
  test-pattern counts; it fired
  0 times on the owner's 30-day data (plan task 4). Review Agent Activity names
  related OWASP Agentic categories. 563 tests pass. Pending: task 11 live check
  of the hardened build, the code gate, then task 14 after enrollment.
- 2026-11-13. `Vibra --wait-stats` (research direction C) built with the orca
  fleet and merged as PR #16 (`3180b69`); record in
  `docs/PLAN-2026-11-13-wait-minutes.md`, pilot in
  `docs/research/2026-11-12/wait-pilot.md`. 622 tests pass. Next: plan task 9
  (above), owner.
- 2026-11-13. Owner cancelled plan task 9 and decided against a "minutes
  waited" UI; `--wait-stats` stays as a CLI. Reasons in "Decision" above.
- 2026-11-27. Clicking a session that runs as an Orca chat now brings Orca
  forward instead of opening History (PR #18, `5444347`). Released as
  [v0.5.0](https://github.com/silex-ai-lab/silex_vibra/releases/tag/v0.5.0)
  (PR #19, `6795da2`), source only and not Developer ID signed, because item 1
  still waits on the certificate.
- 2026-11-27. Follow-up after the tag: the click also switches Orca to the
  workspace that owns the chat (PR #20, `d23985a`). On `main`, not in any
  release yet.
- 2026-12-03. Added `CONTRIBUTING.md` and issue forms (item 11), linked from
  all four READMEs. Deleted 13 local and 15 remote branches whose work is on
  `main`. Then, on the owner's decision, deleted `chore/notarization` (never
  opened as a PR, superseded by `release.yml`) and `orca-jump-back` (PR #1
  closed unmerged, superseded by `OrcaLocator`). Enabled private
  vulnerability reporting.
- 2026-12-05 to 2026-12-07. Developer ID done (item 1). Enrollment had stopped
  at the Program License Agreement; the owner accepted it and paid on
  2026-12-05, and the account enrolled as SILEX AI, Inc., Team ID
  `7A8G2U4R2V`. The owner created the certificate, the notary API key and the
  8 secrets in the `release` environment (required reviewer: owner; `v*` tags
  only). The first v0.6.0 run (47623284171, attempt 2) timed out: Apple's first
  notarization for the team stayed In Progress past the 30 min `notarytool`
  limit. A later v0.5.1 re-run notarized in 25 s; its draft was deleted
  because 0.5.1 stays source only. v0.6.0 attempt 3 passed; a fresh download
  of the draft DMG matches its `.sha256`, passes `stapler validate`, and both
  the DMG and the app pass `spctl` as Notarized Developer ID, universal
  `x86_64 arm64`, hardened runtime. On this Mac, a copy from a quarantined DMG
  opened with no Gatekeeper block (App Translocation applied because it was
  not moved by hand in Finder), `Vibra --query` exits 0, and
  `Vibra --jump` focused Orca for all four live sessions, all of them Orca
  chats. Not yet checked on the signed build: Return to Session in iTerm2,
  which needs the Automation prompt allowed by the owner.
- 2026-12-08. v0.6.1 published, the first public signed DMG
  (https://github.com/silex-ai-lab/silex_vibra/releases/tag/v0.6.1). It adds
  `19b443b` (`--jump` prefers a running session) to the 0.6.0 build; the
  v0.6.0 draft was left unpublished. PR #27, tag on `be3d87d`, release run
  48027033945. The draft DMG matched its `.sha256`, passed `stapler validate`,
  both `spctl` checks as Notarized Developer ID, hardened runtime, Apple Events
  entitlement, `x86_64 arm64`, version 0.6.1. Installed in /Applications:
  `--query` exits 0; `--jump` focused Orca for silex_vibra and opensilex-b
  (two same-named sessions), and exited 2 with the new message for an exited
  session and for a path. `Vibra --jump vibra-jumptest` focused iTerm2 on the
  signed 0.6.1 build after the screen was unlocked (an earlier try timed out
  while iTerm2 itself did not answer Apple Events). After publish, the public
  DMG download matched its `.sha256` and was byte-identical to the verified
  draft, and `/releases/latest` points at v0.6.1.
