# Handoff 2026-12-11: group B is live; usage is low; January prep is scheduled

Supersedes `notes/handoff_2026-11-15_group_b_bundle.md` (marked DONE there) for the app's current state. Read with
`CLAUDE.md`, `~/.claude/CLAUDE.md` (word-choice and significant-figure rules apply to every string a reader sees), and
CHANGELOG 2026-11-15 (f)–(i), 2026-11-21 (a), 2026-12-02 (a). Nothing is uncommitted; `main` = `origin/main` at
`5ff6c18d` plus this note.

## 1. What this session did (2026-11-15 to 12-02)

- **Card 4's "sooner" question, T1 and T2** (`calibration/diag_card4_enso_knockouts.R`, log
  `outputs/diagnostics/card4_enso_knockouts_20261115_hilda31fl.log`, write-up `notes/drafts_2026-11-15_group_b.md`
  §1c, memory `ccx_card4_early_side_not_sooner`). On the estimator the ENSO settings were fitted to, model and record
  peak at the same lag (6 and 5 months; +1, 90 % −1 to +2) and the miss is uncorrelated there. They differ on the
  early side (index six months after the growth), which is where card 4a's calendar-year index sits. The land term
  carries the model's positive early-side r; the ocean limb opposes it at about a third of its size.
- **Group B shipped.** Card 4a's caption keeps the 11-month lag with "where both peak" (printed only when both series
  peak there; test B19 and a mutant). Card 4's second draft approved by Marcus ("Approve the second draft").
  Suite at `8ba6c320` 9,892 / 0 / 1 standing skip; mutations 18/18. Marcus published
  `~/ccx_frozen/bundle_20261115_8ba6c320` as revision `01a1e15d` (11-15 22:39 UTC); live checks pass
  (`outputs/diagnostics/live_20261115_groupb/live_browser_checks.md`); `main` pushed; the landing page title (B9.9)
  is live on carbotope.org.
- **Refit list item 3**, "a better fit to ENSO's timing" (Marcus: "add an improved ENSO fit to the refit list"), in
  `notes/next_refit_candidates.md`. A re-run of the four ENSO settings would not change it (a second pass gains
  +0.017); candidates need a new degree of freedom or a changed objective. None priced.
- **Usage reads** (Marcus asked three times): 11-15 (h), 11-21 (a), 12-02 (a). Revision `01a1e15d`: 8 browser visits
  in 17 days, one with control changes (11-15 18:00, a Build-your-own run 10 min after the live checks). The previous
  revision had 7 in 4 days. Marcus 12-02: "I'm disappointed in the lack of usage of the model to date, but I will plug
  it again in my substack in January when I do my 1 year round-up." He has no time for Reddit or forums.
- **January plan** (Marcus: "Yes, do both in early January"): `notes/plan_2027-01_substack_roundup_prep.md`.

## 2. Decisions and their reasons

| Decision | Marcus's words / reason | Where |
|---|---|---|
| Card 4a quotes the 11-month lag | "use 11 months with 'where both peak'"; both series peak there | `app/R/review.R` `RV_GROWTH_ENSO_LAG_MO`, `RV_GROWTH_ENSO_SCAN_MO` |
| Card 4's paragraph = second draft | "Approve the second draft" | drafts note §1b |
| ENSO timing goes on the refit list, not into the app | "add an improved ENSO fit to the refit list" | `notes/next_refit_candidates.md` §3 |
| Source tag before load test | test the version that will serve the post | plan note |
| Marcus publishes, never Claude | the auto-mode classifier refuses `deployApp()`; standing practice | memory `ccx_connect_cloud_deploy` |

## 3. Files

- Created: `calibration/diag_card4_enso_knockouts.R`; `outputs/diagnostics/card4_enso_knockouts_20261115_hilda31fl.{log,rds}`;
  `outputs/diagnostics/groupb_bundle_20261115/`; `outputs/diagnostics/live_20261115_groupb/`;
  `outputs/diagnostics/suite_20261115_8ba6c320{.log,_perfile.csv}`; `notes/plan_2027-01_substack_roundup_prep.md`; this note.
- Changed: `app/R/review.R`, `app/R/plots_review.R`, `tests/testthat/test-app-review-20261115.R`,
  `outputs/diagnostics/groupb_build_20261115/mutate_group_b.py` (18 mutants), `notes/next_refit_candidates.md`,
  `notes/drafts_2026-11-15_group_b.md`, `notes/handoff_2026-11-15_group_b_bundle.md`, `CHANGELOG.md`.
- Outside the repo (private; the repository is public): visit-log copies in `~/ccx_frozen/usage_logs/`
  (`rev_01a1cc55_read_20261115`, `rev_01a1e15d_read_20261121`, `rev_01a1e15d_read_20261202`, each with a README and the
  log-channel id where recorded); bundles `~/ccx_frozen/bundle_20261111_64d91397` (previous live) and
  `bundle_20261115_8ba6c320` (live).
- Memory: `ccx_card4_early_side_not_sooner` (new), `ccx_january_substack_prep` (new), `ccx_connect_cloud_deploy`
  (usage-read notes), pointers in `INDEX_ccx_app.md`.

## 4. Open items and next steps

1. **Scheduled task `carbotope-january-prep`** fires once at 2027-01-04 14:00 UTC (9:00 EST; the app lists it as
   6:00 AM because this Mac is on Pacific time now). Saved in Auto mode. It runs the plan note: the source tag first
   (three questions for Marcus before building: the landing page's query forwarding, the tag's values, and whether
   Under the hood should mention the visit log), then the live load test after he publishes. It runs only while the
   Claude app is open; otherwise at next launch.
2. **Visit-log limit.** `read_visit_log.R` reads only the first and last 1,500 lines of a revision's log. Revision
   `01a1e15d`'s channel was 1,535 lines on 12-02 and grows ~250 a week, so its middle becomes unreadable around
   mid-January. (Corrected 12-18: 2,872 lines, 578 a week, limit about 12-20; copy saved, CHANGELOG 12-18 a.) A read and a dated private copy before then, or before the January publish, keeps the record. An old
   revision's channel stays readable after a publish (checked 11-15 i, first 15 minutes).
3. **B13** (group B): open; Marcus asked what option (b) takes, answered in the sheet. Build nothing until he decides.
4. **Refit list** (`notes/next_refit_candidates.md`): (1) a wider `hs_asx_frac` prior, (2) refresh the pins, (3) ENSO
   timing. T3 (miss at every lag) and T4 (leave out 1982–83, 1997–98, 2015–16) are the cheap first tests for (3); not
   run, and only on his word.
5. **After the January post:** read the log the day after and a week later; compare with 10-15 to 10-21 (the only
   visible rise in Connections, the week of Substack post 1).

## 5. Non-obvious state and traps

- **Live revision `01a1e15d`**: 4096 MB, 2 CPU, timeouts 1200 / 1800 / idle 5, init 60 (`host_revision_20261115.json`).
  The host moved to Connect 2026.11.1 in late November; no effect seen. A container stops ~6 min after its last
  session; a visit to a sleeping app is logged with `ref` = the app's own host.
- **A 1,219 s session with no changes** is a tab left open to the 20-minute connection timeout.
- **`phone_check.json`'s pulse step waits a fixed 6 s**; a non-default pulse takes 10–12 s on the host. Poll instead
  (`live_20261115_groupb/pulse_poll_actions.json`).
- **Copy in a collapsed `<details>`** is absent from `innerText`; check live copy with `textContent`.
- **`with(df, …)` inside a loop** resolves the loop variable to a same-named column (the knockout script's first print
  bug, CHANGELOG 11-15 f).
- **macOS has no `timeout`**; use `run_in_background`.
- The 11-15 session scratchpad is gone; anything needed from it is in `~/ccx_frozen/usage_logs/`.
