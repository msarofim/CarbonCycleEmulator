#!/usr/bin/env Rscript
# diag_flat10mip.R -- the flat10MIP experiments in CarboTope's model (CCX at the canonical mode).
#
# Marcus 2026-12-11: "see if CarboTope could be used to generate the FlatMIP results with constant emissions
# for 100 years followed by zero emissions, compared to the same constant emissions for 100 years followed by
# emissions that gradually slow and turn negative so that they reach the same cumulative carbon as the first
# scenario at year 200 ... I'd also be interested in what FaIR does for the same scenario."
# FaIR's half: FaIRtoFrEDI/scripts/run_fair_flat10mip_for_ccx.py, same arms and definitions.
#
# PROTOCOL (Sanderson et al. 2025, GMD 18, 5699-5724, sec. 2.1):
#   esm-flat10      10 PgC/yr of CO2 from a preindustrial control state (2.1.1); run here for FM_FLAT_YEARS
#   esm-flat10-zec  branches at year 100; zero emissions after (2.1.2)
#   esm-flat10-cdr  branches at year 100; "a linear ramp down of emissions (from a starting point of 10 PgC/yr)
#                   of -0.2 PgC/yr ... such that net-zero emissions are achieved in year 150 and a negative flux
#                   of -10 PgC/yr is achieved in year 200" (2.1.3); held at -10 until cumulative emissions are
#                   zero (year 300), then zero.
#   cdr200          MARCUS'S VARIANT (2026-12-11, second request: "more interesting if the 2nd scenario returned to
#                   zero emissions at the year 200, so it would then have equal cumulative carbon to the 1st
#                   scenario"): cdr's ramp to year FM_CDR200_STOP_YR, then zero. Cumulative emissions equal zec's
#                   (1000 GtC) at every t >= 200. Not part of the published protocol.
# ANNUAL DISCRETIZATION (stated, not in the paper): year n (n = 0, 1, ...; year n runs from t = n to n + 1) carries
# the ramp's value at its MIDPOINT, 10 - 0.2 (n + 0.5 - 100). The ramp's 100 annual values then sum to exactly zero,
# so cumulative emissions are 1000 GtC at t = 100, 1250 at t = 150 and 1000 again at t = 200 (gate G4).
#
# HOW THE MODEL IS SET UP (each a choice; Marcus to confirm):
#   * the canonical mode's parameters and periodic spin-up (APP_SPIN: the central parameter set the app runs);
#   * CO2 emissions ONLY, as a fossil-labelled flux split FM_NH_SHARE / (1 - FM_NH_SHARE) between the two
#     hemispheric boxes ("globally homogeneous"; the two boxes have equal area). No land-use emissions, and the
#     cleared-land fraction stays zero (the emissions table starts at the window start);
#   * no ENSO, no volcanic aerosol (aod_NH/SH = 0), no N deposition, no bomb or reactor 14C;
#   * climate FREE: GMST is the FaIR-fitted climate module's response (R/climate.R, ccx_climate_irf_filter, from a
#     zero initial state) to CO2 forcing ALONE, measured against the control arm's CO2, so the control has exactly
#     zero forcing. No non-CO2 forcing. SST follows GMST by the ratio rule (ccx_pulse_set_climate, hist = NULL),
#     GMST piecewise-constant within each year (causal), T_deep starts at 0 (preindustrial). Iterated to CLIM_TOL.
#   * ⚠ ISOTOPES ARE NOT REPORTED: a negative fossil flux removes 14C-free, fossil-d13C carbon (R/forcing.R's
#     "foss" note), which is not what direct air capture removes. Carbon and temperature are unaffected.
# OUTPUT TIME CONVENTION: "year n" in the CSV is the ANNUAL MEAN over t in [n, n + 1), plotted at n + 0.5.
# GATES (hard stops): G1 control drift (DESIGN sec. 6, 1e-10 relative); G2 carbon conservation in every arm
# (1e-10 relative to the total inventory); G3 causality: zec, cdr and cdr200 equal flat10 before year FM_BRANCH_YR,
# and cdr200 equals cdr before FM_CDR200_STOP_YR, to FM_CAUSAL_TOL_PPM; G4 the emission tables carry the protocol's
# cumulative totals (and cdr200 equals zec's at every t >= 200); G5 every climate loop converged.
# No RNG. Run from the repo root:   Rscript calibration/diag_flat10mip.R
t_start <- Sys.time()
ROOT <- normalizePath(getwd())
stopifnot(file.exists(file.path(ROOT, "app", "global.R")))
setwd(file.path(ROOT, "app"))
invisible(capture.output(suppressMessages(suppressWarnings(
  shiny::loadSupport(getwd(), renv = globalenv(), globalrenv = globalenv())))))
setwd(ROOT)

# ---- named constants: every label, window and file name derives from these ----
FM_DRIVER       <- "calibration/diag_flat10mip.R"
FM_PROTOCOL     <- "Sanderson et al. 2025, GMD 18, 5699 (flat10MIP)"
FM_RATE_GTC     <- 10      # GtC/yr, esm-flat10 (sec. 2.1.1)
FM_BRANCH_YR    <- 100L    # zec and cdr branch here (sec. 2.1.2, 2.1.3)
FM_CDR_SLOPE    <- -0.2    # GtC/yr per yr, the cdr ramp (sec. 2.1.3)
FM_CDR_FLOOR    <- -10     # GtC/yr, reached at year 200 and held (sec. 2.1.3)
FM_CDR_ZERO_YR  <- 300L    # cumulative emissions back to zero; emissions zero after (sec. 2.1.3)
FM_RUN_YEARS    <- 320L    # zec "left to evolve for 220 years" after the branch (sec. 2.1.2)
FM_FLAT_YEARS   <- 150L    # esm-flat10 itself, the length the paper's ensemble used (sec. 2.1.1)
FM_COMPARE_YR   <- 200L    # cumulative emissions equal in zec and cdr (t = 200)
FM_CDR200_STOP_YR <- 200L  # cdr200: emissions zero from here (Marcus's variant)
FM_POST_WIN     <- c(239L, 259L)   # cdr200 vs zec, years 240-260 counted from 1: 50 yr after cumulative emissions
                                   # re-equalise, the analog of ZEC50's window (years 140-160, 50 yr after the branch)
FM_START_YEAR   <- 1750L   # calendar label of t = 0: the spin-up's own year (labels only; nothing time-varying is left)
FM_NH_SHARE     <- 0.5     # globally homogeneous flux over two equal-area boxes
# The coupled loop's tolerance, 100x tighter than the app's CLIM_TOL (1e-4 K). MEASURED 2026-12-11: at CLIM_TOL the
# arms stop after 4 / 5 / 5 passes and G3 reads 2.9e-6 ppm before the branch; at 1e-6 K all three take 6 passes and
# G3 is exactly 0 (at 1e-7 K, 6 / 7 / 7 passes, 1.3e-9). Convergence noise, not an acausal path; no reported number
# moved at any of the four tolerances. A run takes ~1 s, so the tighter loop is free.
FM_TOL          <- 1e-6
FM_MAX_ITER     <- CLIM_MAX_ITER
FM_CONS_TOL     <- 1e-10   # DESIGN sec. 6 gate 1, relative
FM_DRIFT_TOL    <- 1e-10   # DESIGN sec. 6 gate 2 (test-canonical-contracts.R), relative
# G3: arms share their forcing to the branch, but the coupled loop's pass count can differ between arms, so their
# pre-branch states differ by unconverged amounts; diag_zec_vs_pulse.R measured that at <= 2.1e-8 ppm and set 1e-6.
FM_CAUSAL_TOL_PPM <- 1e-6
GTC_PER_PPM     <- ccx_const("GtC_PER_PPM")
FM_OUT_DIR      <- file.path("outputs", "diagnostics", sprintf("flat10mip_%s", format(Sys.Date(), "%Y%m%d")))
FM_STEM         <- sprintf("ccx_%s_flat10mip", CCX_MODE_CANONICAL)
dir.create(FM_OUT_DIR, showWarnings = FALSE, recursive = TRUE)
commit <- ccx_git_stamp(); dirty <- ccx_stamp_dirty(commit)
sink(file.path(FM_OUT_DIR, paste0(FM_STEM, ".log")), split = TRUE)
cat(sprintf("%s | commit %s%s | canonical %s (%s) | %s\n", FM_DRIVER, commit, if (isTRUE(dirty)) " (dirty)" else "",
            CCX_MODE_CANONICAL, basename(dirname(ccx_mode_file())), format(Sys.time(), "%Y-%m-%d %H:%M")))
cat(sprintf("protocol %s: %g GtC/yr to t = %d; zec 0 after; cdr ramp %+g GtC/yr/yr to %g, zero from t = %d; NH share %.2f\n",
            FM_PROTOCOL, FM_RATE_GTC, FM_BRANCH_YR, FM_CDR_SLOPE, FM_CDR_FLOOR, FM_CDR_ZERO_YR, FM_NH_SHARE))

# ---- the annual emission paths (GtC/yr; element n + 1 is year n) ----
fm_emissions <- function(arm, n_years) {
  n <- seq(0L, n_years - 1L)
  switch(arm,
    control = rep(0, length(n)),
    flat10  = rep(FM_RATE_GTC, length(n)),
    zec     = ifelse(n < FM_BRANCH_YR, FM_RATE_GTC, 0),
    cdr     = ifelse(n < FM_BRANCH_YR, FM_RATE_GTC,
              ifelse(n < FM_CDR_ZERO_YR, pmax(FM_CDR_FLOOR, FM_RATE_GTC + FM_CDR_SLOPE * (n + 0.5 - FM_BRANCH_YR)), 0)),
    cdr200  = ifelse(n < FM_BRANCH_YR, FM_RATE_GTC,
              ifelse(n < FM_CDR200_STOP_YR, pmax(FM_CDR_FLOOR, FM_RATE_GTC + FM_CDR_SLOPE * (n + 0.5 - FM_BRANCH_YR)), 0)))
}
ARM_YEARS <- c(control = FM_RUN_YEARS, flat10 = FM_FLAT_YEARS, zec = FM_RUN_YEARS, cdr = FM_RUN_YEARS,
               cdr200 = FM_RUN_YEARS)

# G4: the protocol's cumulative totals (exact sums of the annual values)
cum_at <- function(e, t) sum(e[seq_len(t)])
e_cdr <- fm_emissions("cdr", FM_RUN_YEARS); e_zec <- fm_emissions("zec", FM_RUN_YEARS)
e_c2 <- fm_emissions("cdr200", FM_RUN_YEARS)
g4 <- c(zec_100 = cum_at(e_zec, 100) - 1000, zec_200 = cum_at(e_zec, 200) - 1000, cdr_150 = cum_at(e_cdr, 150) - 1250,
        cdr_200 = cum_at(e_cdr, 200) - 1000, cdr_300 = cum_at(e_cdr, 300), cdr_netzero = e_cdr[150] - 0.1,
        cdr_floor = e_cdr[201] - FM_CDR_FLOOR,
        cdr200_150 = cum_at(e_c2, 150) - 1250, cdr200_200 = cum_at(e_c2, 200) - 1000,
        cdr200_eq_zec_after_200 = max(abs(cumsum(e_c2) - cumsum(e_zec))[FM_CDR200_STOP_YR:FM_RUN_YEARS]),
        cdr200_eq_cdr_before_200 = max(abs(e_c2 - e_cdr)[seq_len(FM_CDR200_STOP_YR)]),
        cdr200_zero_after = max(abs(e_c2[-seq_len(FM_CDR200_STOP_YR)])))
if (max(abs(g4)) > 1e-9) stop("G4 FAIL: cumulative emissions off protocol: ", paste(names(g4), signif(g4, 3), collapse = "; "))
cat(sprintf("G4 cumulative emissions: zec %g at t=100; cdr %g at 150, %g at 200, %g at 300 (max |error| %.1e)\n",
            cum_at(e_zec, 100), cum_at(e_cdr, 150), cum_at(e_cdr, 200), cum_at(e_cdr, 300), max(abs(g4))))
cat(sprintf("G4 cdr200: %g at 150, %g at 200, %g at %d; equal to zec's at every t >= %d\n",
            cum_at(e_c2, 150), cum_at(e_c2, 200), cum_at(e_c2, FM_RUN_YEARS), FM_RUN_YEARS, FM_CDR200_STOP_YR))

# ---- the quiet preindustrial forcing table ----
p <- APP_SPIN$params
fm_forcing <- function(n_years) {
  yrs <- c(FM_START_YEAR, FM_START_YEAR + n_years - 1L)
  em0 <- data.frame(year = seq(yrs[1], yrs[2]), fossil_GtC = 0, luc_GtC = 0)
  F <- suppressWarnings(ccx_build_forcing("historical", yrs, prod_c14 = APP_SPIN$prod_c14, emissions = em0,
                                          emis_method = "constant", bomb_total_kmol = 0, luc_scale = APP_LUC_SCALE,
                                          enso_index = ccx_enso_index_of(p), aod_mode = ccx_aod_mode_of(p),
                                          nuc_share = ccx_nuc_share_of(p)))
  for (cc in c("e_foss_NH", "e_foss_SH", "e_luc_NH", "e_luc_SH", "cum_luc_NH", "cum_luc_SH", "enso",
               "c14_bomb", "c14_nuclear", "aod_NH", "aod_SH", "sink_ocean")) F[[cc]] <- 0
  F <- ccx_pulse_hold_ndep(F, NULL, " (flat10MIP)")
  if (nrow(F) != 12L * n_years) stop("forcing table has ", nrow(F), " rows for ", n_years, " years")
  F
}
fm_set_emissions <- function(F, e_annual) {
  m <- rep(e_annual, each = 12L)                        # GtC/yr, constant within each year
  F$e_foss_NH <- m * FM_NH_SHARE; F$e_foss_SH <- m * (1 - FM_NH_SHARE)
  F
}

sp0 <- APP_SPIN
sp0$tdeep0 <- 0                                          # preindustrial: no stratification history
co2_of <- function(o) (o$co2_NH + o$co2_SH) / 2
annual <- function(t, x) as.numeric(tapply(x, floor(t + 1e-9), mean))
mod <- ccx_climate_module()

# The control arm first: its CO2 is the forcing reference, and its drift is G1.
F_ctrl <- ccx_pulse_set_climate(fm_forcing(FM_RUN_YEARS), rep(0, FM_RUN_YEARS), NULL)
r_ctrl <- ccx_run_fast(sp0, F_ctrl)
co2_ctrl <- annual(r_ctrl$out$t, co2_of(r_ctrl$out))
g1 <- max(abs(co2_ctrl / co2_ctrl[1] - 1))
if (!(g1 < FM_DRIFT_TOL)) stop(sprintf("G1 FAIL: the control's annual CO2 drifts %.2e relative over %d yr (> %.0e)",
                                       g1, FM_RUN_YEARS, FM_DRIFT_TOL))
cat(sprintf("G1 control: annual-mean CO2 %.4f ppm, max relative drift %.1e over %d yr (bound %.0e)\n",
            co2_ctrl[1], g1, FM_RUN_YEARS, FM_DRIFT_TOL))
erf_ref <- ccx_erf_co2(co2_ctrl, mod)

run_arm <- function(arm) {
  ny <- ARM_YEARS[[arm]]
  e <- fm_emissions(arm, ny)
  F0 <- fm_set_emissions(fm_forcing(ny), e)
  g <- rep(0, ny); it <- 0L; delta <- Inf
  repeat {
    it <- it + 1L
    r <- ccx_run_fast(sp0, ccx_pulse_set_climate(F0, g, NULL))
    co2 <- annual(r$out$t, co2_of(r$out))
    erf <- ccx_erf_co2(co2, mod) - erf_ref[seq_len(ny)]
    gn <- ccx_climate_irf_filter(erf, mod)
    delta <- max(abs(gn - g)); g <- gn
    if (delta < FM_TOL || it >= FM_MAX_ITER) break
  }
  # the returned run must be the one integrated on the FINAL climate: re-run once on it
  r <- ccx_run_fast(sp0, ccx_pulse_set_climate(F0, g, NULL))
  co2 <- annual(r$out$t, co2_of(r$out))
  # G2: conservation -- the inventory changes by exactly the cumulative emission
  added <- sum(e)
  d_tot <- ccx_total(r$state) - ccx_total(sp0$y)
  g2 <- abs(d_tot - added) / ccx_total(sp0$y)
  if (!(g2 < FM_CONS_TOL)) stop(sprintf("G2 FAIL: %s: inventory changed %.6f GtC for %.6f emitted (%.1e relative)",
                                        arm, d_tot, added, g2))
  out <- data.frame(arm = arm, year = seq(0L, ny - 1L), emis_GtC_yr = e, cum_emis_GtC = cumsum(e),
                    co2_ppm = co2, d_co2_ppm = co2 - co2_ctrl[seq_len(ny)],
                    atm_GtC = (co2 - co2_ctrl[seq_len(ny)]) * GTC_PER_PPM,
                    ocean_GtC = annual(r$out$t, r$out$ocean_C) - annual(r_ctrl$out$t, r_ctrl$out$ocean_C)[seq_len(ny)],
                    land_GtC = annual(r$out$t, r$out$land_C) - annual(r_ctrl$out$t, r_ctrl$out$land_C)[seq_len(ny)],
                    erf_co2 = ccx_erf_co2(co2, mod) - erf_ref[seq_len(ny)], gmst = g)
  attr(out, "gates") <- c(g2 = g2, iter = it, delta = delta, converged = delta < FM_TOL)
  attr(out, "monthly") <- data.frame(t = r$out$t, co2 = co2_of(r$out))
  cat(sprintf("  %-7s %3d yr | climate loop %d passes, last |dT| %.1e K | G2 conservation %.1e relative\n",
              arm, ny, it, delta, g2))
  out
}

arms <- lapply(c(flat10 = "flat10", zec = "zec", cdr = "cdr", cdr200 = "cdr200"), run_arm)
# G5: every loop converged
nc <- names(arms)[!vapply(arms, function(a) isTRUE(as.logical(attr(a, "gates")[["converged"]])), logical(1))]
if (length(nc)) stop("G5 FAIL: climate loop did not converge for ", paste(nc, collapse = ", "))
# G3: causality -- zec and cdr equal flat10 (monthly global CO2) before the branch
pre_m <- function(a, y = FM_BRANCH_YR) { m <- attr(a, "monthly"); m$co2[m$t < FM_START_YEAR + y] }
g3 <- max(abs(pre_m(arms$zec) - pre_m(arms$flat10)), abs(pre_m(arms$cdr) - pre_m(arms$flat10)),
          abs(pre_m(arms$cdr200) - pre_m(arms$flat10)))
if (!(g3 <= FM_CAUSAL_TOL_PPM)) stop(sprintf("G3 FAIL: arms differ before t = %d by %.2e ppm", FM_BRANCH_YR, g3))
g3b <- max(abs(pre_m(arms$cdr200, FM_CDR200_STOP_YR) - pre_m(arms$cdr, FM_CDR200_STOP_YR)))
if (!(g3b <= FM_CAUSAL_TOL_PPM)) stop(sprintf("G3 FAIL: cdr200 differs from cdr before t = %d by %.2e ppm",
                                              FM_CDR200_STOP_YR, g3b))
cat(sprintf(paste0("G3 causality: zec, cdr, cdr200 equal flat10 before t = %d to %.1e ppm; cdr200 equals cdr before ",
                   "t = %d to %.1e ppm (bound %.0e); G5 all loops converged\n"),
            FM_BRANCH_YR, g3, FM_CDR200_STOP_YR, g3b, FM_CAUSAL_TOL_PPM))

res <- do.call(rbind, arms)
rownames(res) <- NULL
# warn (once, here) if CO2 left the CO2->forcing fit range
# (both ends: the cdr arm's negative-emission tail takes CO2 below preindustrial, under the fit's lower end)
for (a in unique(res$arm)) {
  x <- res[res$arm == a, ]
  lo <- x$year[x$co2_ppm < mod$co2_erf_range[1] - CLIM_ERF_RANGE_SLACK]
  hi <- x$year[x$co2_ppm > mod$co2_erf_range[2] + CLIM_ERF_RANGE_SLACK]
  if (length(lo) || length(hi))
    cat(sprintf("NOTE: %s leaves the %.0f-%.0f ppm CO2->forcing fit range (forcing extrapolated): %s%s\n", a,
                mod$co2_erf_range[1], mod$co2_erf_range[2],
                if (length(lo)) sprintf("below in years %d-%d (min %.0f ppm) ", min(lo), max(lo), min(x$co2_ppm)) else "",
                if (length(hi)) sprintf("above in years %d-%d (max %.0f ppm)", min(hi), max(hi), max(x$co2_ppm)) else ""))
}

# ---- headline readouts ----
at <- function(arm, y, col) res[[col]][res$arm == arm & res$year == y]
# crossing: first annual-mean year after the branch at which cdr < zec, interpolated linearly between year midpoints
crossing <- function(col, arm = "cdr") {
  z <- res[res$arm == "zec", ]; c <- res[res$arm == arm, ]
  d <- c[[col]] - z[[col]]; k <- which(z$year > FM_BRANCH_YR + 1L & d < 0)[1]
  if (is.na(k)) return(NA_real_)
  (z$year[k - 1] + 0.5) + d[k - 1] / (d[k - 1] - d[k])
}
cat("\n=== annual means (year n = mean over t in [n, n+1)) ===\n")
for (y in c(99L, 149L, 189L, 199L, 249L, 299L, 319L)) {
  cat(sprintf("  year %3d | cum emis zec %5.0f cdr %5.0f GtC | CO2 zec %6.1f cdr %6.1f ppm (cdr-zec %+6.1f) | GMST zec %.3f cdr %.3f K (cdr-zec %+.3f)\n",
              y, at("zec", y, "cum_emis_GtC"), at("cdr", y, "cum_emis_GtC"), at("zec", y, "co2_ppm"), at("cdr", y, "co2_ppm"),
              at("cdr", y, "co2_ppm") - at("zec", y, "co2_ppm"), at("zec", y, "gmst"), at("cdr", y, "gmst"),
              at("cdr", y, "gmst") - at("zec", y, "gmst")))
}
x_co2 <- crossing("co2_ppm"); x_T <- crossing("gmst")
cat(sprintf("\ncdr falls below zec: CO2 at t = %.1f, GMST at t = %s (cumulative emissions equal at t = %d)\n",
            x_co2, if (is.na(x_T)) "never in the run" else sprintf("%.1f", x_T), FM_COMPARE_YR))
pk <- res[res$arm == "cdr", ]
cat(sprintf("cdr peak: CO2 %.1f ppm in year %d; GMST %.3f K in year %d (net zero at t = 150)\n",
            max(pk$co2_ppm), pk$year[which.max(pk$co2_ppm)], max(pk$gmst), pk$year[which.max(pk$gmst)]))
f10 <- res[res$arm == "flat10", ]
cat(sprintf("flat10: T100yr (years 91-110, sec. 3) %.3f K; airborne fraction at t = 100 %.3f\n",
            mean(f10$gmst[f10$year >= 90 & f10$year <= 109]), at("flat10", 99, "atm_GtC") / at("flat10", 99, "cum_emis_GtC")))
zec <- res[res$arm == "zec", ]
T_branch <- mean(f10$gmst[f10$year >= 90 & f10$year <= 109])
# the paper counts years from 1 (sec. 2.1.2: ZEC50 = years 140-160, ZEC90 = 180-200); this table counts from 0
cat(sprintf("ZEC50 (zec years 140-160 minus T100yr) %+.3f K; ZEC90 (180-200) %+.3f K\n",
            mean(zec$gmst[zec$year >= 139 & zec$year <= 159]) - T_branch,
            mean(zec$gmst[zec$year >= 179 & zec$year <= 199]) - T_branch))

cat(sprintf("\n=== cdr200 (Marcus's variant: the ramp, then zero from t = %d; cumulative = zec's from then on) ===\n",
            FM_CDR200_STOP_YR))
for (y in c(199L, 209L, 229L, 249L, 279L, 319L)) {
  cat(sprintf("  year %3d | cum emis zec %5.0f cdr200 %5.0f GtC | CO2 cdr200-zec %+6.1f ppm | GMST cdr200-zec %+.3f K\n",
              y, at("zec", y, "cum_emis_GtC"), at("cdr200", y, "cum_emis_GtC"),
              at("cdr200", y, "co2_ppm") - at("zec", y, "co2_ppm"), at("cdr200", y, "gmst") - at("zec", y, "gmst")))
}
c2 <- res[res$arm == "cdr200", ]; w <- c2$year >= FM_POST_WIN[1] & c2$year <= FM_POST_WIN[2]
cat(sprintf("cdr200 falls below zec: CO2 at t = %.1f, GMST at t = %.1f; years %d-%d (counted from 1) mean difference: CO2 %+.1f ppm, GMST %+.3f K\n",
            crossing("co2_ppm", "cdr200"), crossing("gmst", "cdr200"), FM_POST_WIN[1] + 1L, FM_POST_WIN[2] + 1L,
            mean(c2$co2_ppm[w] - zec$co2_ppm[w]), mean(c2$gmst[w] - zec$gmst[w])))

res$provenance <- sprintf(paste0("%s @ %s%s; CCX canonical %s (%s), central parameter set; %s; CO2-only, NH share %.2f, ",
                                 "no LUC/ENSO/AOD/Ndep/bomb; climate module %s (FaIR 2.2.4 calib 1.6.0 fit), CO2 ERF vs control; ",
                                 "coupled tol %.0e K; GtC/ppm %.3f; no RNG; %s"),
                          FM_DRIVER, commit, if (isTRUE(dirty)) " (dirty)" else "", CCX_MODE_CANONICAL,
                          basename(dirname(ccx_mode_file())), FM_PROTOCOL, FM_NH_SHARE, CLIMATE_MODULE_FILE,
                          FM_TOL, GTC_PER_PPM, format(Sys.Date()))
utils::write.csv(res, file.path(FM_OUT_DIR, paste0(FM_STEM, ".csv")), row.names = FALSE)
cat(sprintf("gates G1-G5 passed; wrote %s.csv | %.1f min\n", file.path(FM_OUT_DIR, FM_STEM),
            as.numeric(difftime(Sys.time(), t_start, units = "mins"))))
sink()
