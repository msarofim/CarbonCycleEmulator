# Plan: CarboTope before Marcus's January Substack round-up (agreed 2026-12-02)

Marcus 2026-12-02: "I'm disappointed in the lack of usage of the model to date, but I will plug it again in my
substack in January when I do my 1 year round-up." He approved two jobs for early January: "Yes, do both in early
January". A local scheduled task (`carbotope-january-prep`, Monday 2027-01-04 09:00 EST) starts the session.
Context: CHANGELOG 2026-12-02 (a) (8 browser visits in 17 days on revision `01a1e15d`); memory
`ccx_connect_cloud_deploy` (the only visible rise in Connections was the week of Substack post 1, 10-15 to 10-21; the
10-28 Reddit post gave none).

Order: job 2 first (a code change Marcus has to publish), then job 1 on the version that will serve the post.

## Job 2: a source tag the visit log can record

**Why.** A visitor who arrives while the app sleeps passes Connect Cloud's wake page and is logged with `ref` = the
app's own host (CHANGELOG 2026-11-11 a), so a Substack arrival cannot be told from any other.

**Build (defaults; the three questions below are Marcus's):**
- A query parameter, e.g. `?src=substack`, read once per session from `session$clientData$url_search` in
  `app_session_log_server()` (`app/R/sessionlog.R`) and written into the `CCX_SESSION` start and end lines as `"src"`.
- Privacy as for `ref`: keep only `[a-z0-9-]`, at most 24 characters; anything else is logged as "other". Nothing
  else from the address is logged.
- Keep it out of shared links: `app_link_keep()` (`app/R/links.R`) must drop `src` from the address bar, so a reader's
  copied link does not carry the tag onward. Test that, as `test-app-session-log.R` does for the referrer input.
- `outputs/diagnostics/usage_20261104/read_visit_log.R`: add the `src` column to `visits.csv` and the printed table.
- Same file, found 2026-12-18, to confirm with Marcus: the phone tab menu `ccx-tab-select` is counted as a control
  change (one per tab switch). Exclude it where `APP_LINK_TAB_INPUT` and `APP_SESSION_REF_INPUT` are excluded.
- Tests first, then the fix, then a mutant in a mutation script (the repo's habit); full suite in a frozen worktree;
  bundle; serve locally and confirm a `?src=substack` visit writes `"src":"substack"`. Recipe: batch A handoff
  (`notes/handoff_2026-11-11_minor_issues_batch_a.md` §3) and `notes/handoff_2026-11-15_group_b_bundle.md` §4.

**Ask Marcus before building:**
1. **The landing page forwards any query straight to the app** (`docs/index.html`: `if (location.search.length > 1)
   location.replace(APP + location.search + location.hash)`). So `carbotope.org/?src=substack` skips the landing page
   and the reader sees Connect Cloud's wake page if the app sleeps. Options: (a) accept that; (b) let the landing page
   stay put for a query holding only `src`, and add the tag to its "Open CarboTope" button; (c) link the Substack post
   to the landing page with no tag and rely on the `carbotope.org` referrer, which is lost on cold starts.
2. The tag's name and values (`src=substack`; one value per post, e.g. `substack-2027-01`?).
3. Whether the app's Under the hood text should mention the anonymous visit log (open since 11-02 a; his wording).

**Before he publishes:** save the live revision's log (`read_visit_log.R` into
`~/ccx_frozen/usage_logs/rev_<id>_read_<date>/`). Corrected 2026-12-18: revision `01a1e15d`'s channel passes the
3,000-line readable limit about 12-20, not mid-January (it grows 578 lines a week since 12-02). The copy
`rev_01a1e15d_read_20261218` holds everything to 12-18 07:02 EST; a later read joins onto it only while fewer than 1,500
lines have been added, until about 01-05 at that rate. A publish starts a new channel.

## Job 1: can the live app take the post's first hour?

**Why.** The 10-20 load test (`outputs/diagnostics/loadtest_20261020/`, README) at 1 CPU / 1 GB: 5 students at once
completed (served in turn, pulse up to 65 s); 10 crashed the app and it was down ~45 min. Settings since then:
4096 MB, 2 CPU, `sched_max_proc` 10, `sched_max_conns` 20, `sched_load_factor` 0.5. Not re-tested.

**Run, after job 2 is live:**
- ⚠ A live load test can take the app down for real visitors. Read the visit log first and start only when no browser
  session is open; pick a quiet hour (the log shows almost no traffic, but visits did come at 23:30 on 11-30).
- `loadtest.py` unchanged for comparability, N = 1, then 5; 10 only if 5 completes with no disconnect; stop at the
  first disconnect. Note: since 10-20 (c) the default pulse is precomputed (~0.5 s), so the October sequence now
  loads the app less than it did; add a non-default pulse arm only with Marcus's agreement, since it changes what is
  compared.
- Record in `outputs/diagnostics/loadtest_2027MMDD/` with a README beside the October one, and a CHANGELOG entry.
- If 10 fails: report, with the October numbers beside it, and stop; settings changes are Marcus's.

## After the post

Read the visit log the day after and a week after; count visits by `src`, and compare with 10-15 to 10-21.
