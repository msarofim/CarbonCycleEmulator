# =====================================================================
# fig_flat10mip.R -- esm-flat10-zec vs a ramp-to-negative scenario in CarboTope's model and in FaIR.
#
# Reads the two drivers' outputs (no model run here):
#   calibration/diag_flat10mip.R                          -> ccx_<mode>_flat10mip.csv
#   FaIRtoFrEDI/scripts/run_fair_flat10mip_for_ccx.py     -> fair_v160_flat10mip_stochoff_{summary,percfg}.csv
# ONE FIGURE PER RAMP SCENARIO (FG_ARMS):
#   cdr     the protocol's esm-flat10-cdr (held at -10 GtC/yr to year 300)
#   cdr200  Marcus's variant (2026-12-11): the same ramp, then zero from year 200, so cumulative emissions equal
#           zec's from year 200 on. The main figure since that request.
# Encoding, fixed across panels: COLOUR = scenario (zec, ramp); LINE TYPE = model (CarboTope solid, FaIR median
# dashed with its 5-95 % band). Time axis = years since emissions began; each annual mean is drawn at its midpoint.
# Panels: (a) emissions; (b) CO2 above the control; (c) warming; (d, e) ramp minus zec for CO2 and warming, zoomed,
# each model's first crossing marked; (f) FaIR per config: ZEC50 against ramp minus zec warming in the arm's
# comparison window (cdr: year FG_COMPARE_YR - 1, the last year before cumulative emissions are equal again;
# cdr200: years FG_POST_WIN, shaded in d and e), CarboTope's point on top.
# Usage:  Rscript calibration/fig_flat10mip.R
# =====================================================================
suppressWarnings(suppressMessages({ library(ggplot2); library(patchwork) }))

# ---- named constants: every label and window derives from these ----
FG_DIR        <- file.path("outputs", "diagnostics", "flat10mip_20261211")
FG_CCX_CSV    <- file.path(FG_DIR, "ccx_hilda31fl_flat10mip.csv")
FG_FAIR_SUMM  <- file.path(FG_DIR, "fair_v160_flat10mip_stochoff_summary.csv")
FG_FAIR_PC    <- file.path(FG_DIR, "fair_v160_flat10mip_stochoff_percfg.csv")
FG_FILE_FMT   <- file.path(FG_DIR, "fig_flat10mip_%s_carbotope_vs_fair.png")   # %s = the ramp arm
FG_BRANCH_YR  <- 100
FG_NETZERO_YR <- 150
FG_COMPARE_YR <- 200
FG_POST_WIN   <- c(239, 259)      # years 240-260 counted from 1: 50 yr after cdr200's cumulative emissions equal zec's
FG_ARMS <- list(
  cdr    = list(label = "Ramp to negative (flat10-cdr)", zoom = c(140, 240), pc_col = "d_gmst_cdr_minus_zec_y199_K",
                win = c(FG_COMPARE_YR - 1, FG_COMPARE_YR - 1), win_lab = sprintf("year %d", FG_COMPARE_YR - 1),
                eq_lab = sprintf("cumulative emissions\nequal again (year %d)", FG_COMPARE_YR), shade = FALSE,
                lab_corner = "bottomleft", note = ""),
  cdr200 = list(label = sprintf("Ramp to negative, zero from year %d", FG_COMPARE_YR), zoom = c(140, 320),
                pc_col = "d_gmst_cdr200_minus_zec_post_K", win = FG_POST_WIN,
                win_lab = sprintf("years %d-%d", FG_POST_WIN[1] + 1, FG_POST_WIN[2] + 1),
                eq_lab = sprintf("cumulative emissions\nequal from year %d on", FG_COMPARE_YR), shade = TRUE,
                lab_corner = "topright",
                note = sprintf(paste0(" Ramp scenario: flat10-cdr's ramp (10 - 0.2 (t - %d) GtC/yr) to year %d, then zero; ",
                                      "a variant, not part of the published protocol."), FG_BRANCH_YR, FG_COMPARE_YR)))
FG_T100_WIN   <- c(90, 109)       # years 91-110 counted from 1 (Sanderson et al. 2025, sec. 3)
FG_ZEC50_WIN  <- c(139, 159)      # years 140-160 counted from 1 (sec. 2.1.2)
FG_PCT        <- c(5, 95)
FG_MODEL_CCX  <- "CarboTope (hilda31fl, central)"
FG_MODEL_FAIR <- "FaIR 2.2.4 (calib 1.6.0), median of 841"
FG_ZEC_LAB    <- sprintf("Zero after year %d (flat10-zec)", FG_BRANCH_YR)
FG_COL        <- c(zec = "#257de0", ramp = "#f47230")  # dataviz slots 1-2; tools/palette_check.py min dE 26.3
FG_INK        <- "#191919"; FG_INK2 <- "#666666"; FG_GRID <- "#e6e6e6"
FG_W <- 12; FG_H <- 7.6; FG_DPI <- 200

ccx  <- read.csv(FG_CCX_CSV)
fs   <- read.csv(FG_FAIR_SUMM)
fpc  <- read.csv(FG_FAIR_PC)

theme_fg <- theme_minimal(base_size = 11) +
  theme(panel.grid.minor = element_blank(), panel.grid.major = element_line(colour = FG_GRID, linewidth = 0.3),
        axis.text = element_text(colour = FG_INK2), axis.title = element_text(colour = FG_INK),
        plot.title = element_text(colour = FG_INK, size = 11, face = "plain"),
        plot.tag = element_text(colour = FG_INK, face = "bold"), legend.title = element_blank(),
        legend.text = element_text(size = 10, colour = FG_INK), legend.position = "none")
vlines <- function() list(
  geom_vline(xintercept = c(FG_BRANCH_YR, FG_NETZERO_YR, FG_COMPARE_YR), colour = FG_INK2, linewidth = 0.3, linetype = "dotted"))
lt_scale <- scale_linetype_manual(values = setNames(c("solid", "22"), c(FG_MODEL_CCX, FG_MODEL_FAIR)),
                                  guide = guide_legend(order = 2, override.aes = list(colour = FG_INK)))
cx <- function(arm) ccx[ccx$arm == arm, ]
crossing <- function(year, d) {
  k <- which(year > FG_BRANCH_YR + 1 & d < 0)[1]
  (year[k - 1] + 0.5) + d[k - 1] / (d[k - 1] - d[k])
}
f10 <- cx("flat10"); t100 <- mean(f10$gmst[f10$year >= FG_T100_WIN[1] & f10$year <= FG_T100_WIN[2]])
z <- cx("zec"); ccx_zec50 <- mean(z$gmst[z$year >= FG_ZEC50_WIN[1] & z$year <= FG_ZEC50_WIN[2]]) - t100

render <- function(arm) {
  A <- FG_ARMS[[arm]]
  scen_lab <- c(zec = FG_ZEC_LAB, ramp = A$label)
  scen_of <- function(a) if (a == "zec") "zec" else "ramp"
  fg_file <- sprintf(FG_FILE_FMT, arm)

  # ---- CarboTope readouts, with the drivers' own definitions ----
  ccx_diff <- data.frame(year = cx("zec")$year, d_co2 = cx(arm)$d_co2_ppm - cx("zec")$d_co2_ppm,
                         gmst = cx(arm)$gmst - cx("zec")$gmst)
  ccx_x <- c(d_co2 = crossing(ccx_diff$year, ccx_diff$d_co2), gmst = crossing(ccx_diff$year, ccx_diff$gmst))
  in_win <- ccx_diff$year >= A$win[1] & ccx_diff$year <= A$win[2]
  ccx_dwin <- mean(ccx_diff$gmst[in_win])
  fair_x <- c(d_co2 = median(fpc$cross_co2_t), gmst = median(fpc$cross_gmst_t))   # cdr200 = cdr before year 200
  y_f <- fpc[[A$pc_col]]
  n_below <- sum(y_f < 0); n_cfg <- nrow(fpc)
  r_zec <- cor(fpc$ZEC50_K, y_f)

  # ---- long tables ----
  lines_ccx <- function(var_ccx) do.call(rbind, lapply(c("zec", arm), function(a)
    data.frame(scen = scen_of(a), t = cx(a)$year + 0.5, y = cx(a)[[var_ccx]], model = FG_MODEL_CCX)))
  lines_fair <- function(var_fair) do.call(rbind, lapply(c("zec", arm), function(a) {
    d <- fs[fs$arm == a & fs$var == var_fair, ]
    data.frame(scen = scen_of(a), t = d$year + 0.5, y = d$median, lo = d$p05, hi = d$p95, model = FG_MODEL_FAIR) }))
  emis <- do.call(rbind, lapply(c("zec", arm), function(a)
    data.frame(scen = scen_of(a), t = cx(a)$year + 0.5, y = cx(a)$emis_GtC_yr)))
  scen_scale <- list(scale_colour_manual(values = FG_COL, labels = scen_lab, breaks = names(scen_lab),
                                         guide = guide_legend(order = 1)),
                     scale_fill_manual(values = FG_COL, guide = "none"))

  pa <- ggplot(emis, aes(t, y, colour = scen)) + vlines() + geom_hline(yintercept = 0, colour = FG_INK2, linewidth = 0.3) +
    geom_step(linewidth = 0.8, direction = "mid") + scen_scale +
    annotate("text", x = FG_NETZERO_YR + 6, y = -9.5, label = "net zero", angle = 90,
             hjust = 0, size = 2.9, colour = FG_INK2) +
    annotate("text", x = FG_COMPARE_YR + 6, y = 2, label = A$eq_lab, hjust = 0, size = 2.9, colour = FG_INK2) +
    labs(x = "Years since emissions began", y = "CO₂ emissions (GtC/yr)", title = "Emissions") + theme_fg

  panel_level <- function(var_ccx, var_fair, ylab, title) {
    fl <- lines_fair(var_fair); cl <- lines_ccx(var_ccx)
    ggplot() + vlines() + geom_hline(yintercept = 0, colour = FG_INK2, linewidth = 0.3) +
      geom_ribbon(data = fl, aes(t, ymin = lo, ymax = hi, fill = scen), alpha = 0.16) +
      geom_line(data = fl, aes(t, y, colour = scen, linetype = model), linewidth = 0.7) +
      geom_line(data = cl, aes(t, y, colour = scen, linetype = model), linewidth = 0.9) +
      scen_scale + lt_scale + labs(x = "Years since emissions began", y = ylab, title = title) + theme_fg
  }
  pb <- panel_level("d_co2_ppm", "d_co2", "CO₂ above preindustrial (ppm)", "Atmospheric CO₂") +
    theme(legend.position = "top", legend.box = "vertical", legend.box.just = "left",
          legend.spacing.y = unit(0, "pt"))   # the one panel whose legend is shown (collected into the guide area)
  pc <- panel_level("gmst", "gmst", "Warming above preindustrial (°C)", "Global mean temperature")

  panel_diff <- function(var_ccx, var_fair, ylab, title) {
    zm <- A$zoom
    d <- fs[fs$arm == paste0(arm, "_minus_zec") & fs$var == var_fair & fs$year + 0.5 >= zm[1] & fs$year + 0.5 <= zm[2], ]
    c <- ccx_diff[ccx_diff$year + 0.5 >= zm[1] & ccx_diff$year + 0.5 <= zm[2], ]
    xs <- data.frame(t = c(ccx_x[[var_ccx]], fair_x[[var_ccx]]), model = c(FG_MODEL_CCX, FG_MODEL_FAIR))
    ylim <- range(c(d$p05, d$p95, c[[var_ccx]]))
    p <- ggplot()
    if (A$shade) p <- p + annotate("rect", xmin = A$win[1], xmax = A$win[2] + 1, ymin = -Inf, ymax = Inf,
                                   fill = FG_GRID, alpha = 0.7) +
      annotate("text", x = mean(c(A$win[1], A$win[2] + 1)), y = ylim[1], label = A$win_lab, vjust = 0,
               size = 2.7, colour = FG_INK2)
    p + geom_vline(xintercept = c(FG_NETZERO_YR, FG_COMPARE_YR), colour = FG_INK2, linewidth = 0.3, linetype = "dotted") +
      geom_hline(yintercept = 0, colour = FG_INK2, linewidth = 0.4) +
      geom_ribbon(data = d, aes(year + 0.5, ymin = p05, ymax = p95), fill = FG_INK2, alpha = 0.16) +
      geom_line(data = d, aes(year + 0.5, median, linetype = FG_MODEL_FAIR), colour = FG_INK, linewidth = 0.7) +
      geom_line(data = c, aes(year + 0.5, .data[[var_ccx]], linetype = FG_MODEL_CCX), colour = FG_INK, linewidth = 0.9) +
      geom_point(data = xs, aes(t, 0), shape = 21, fill = "white", colour = FG_INK, size = 2.6, stroke = 0.8) +
      annotate("text", size = 3, colour = FG_INK, hjust = 0,
               x = if (A$lab_corner == "topright") FG_COMPARE_YR + 6 else zm[1] + 2,
               y = if (A$lab_corner == "topright") ylim[2] else ylim[1] + 0.06 * diff(ylim),
               vjust = if (A$lab_corner == "topright") 1 else 0,
               label = sprintf("First falls below zero at year %.1f\n(CarboTope) and %.1f (FaIR median)",
                               ccx_x[[var_ccx]], fair_x[[var_ccx]])) +
      lt_scale + coord_cartesian(xlim = zm) +
      labs(x = "Years since emissions began", y = ylab, title = title) + theme_fg
  }
  pd <- panel_diff("d_co2", "d_co2", "CO₂, ramp minus zero (ppm)", "Difference in CO₂")
  pe <- panel_diff("gmst", "gmst", "Warming, ramp minus zero (°C)", "Difference in temperature")

  pf <- ggplot(data.frame(x = fpc$ZEC50_K, y = y_f), aes(x, y)) +
    geom_hline(yintercept = 0, colour = FG_INK2, linewidth = 0.4) + geom_vline(xintercept = 0, colour = FG_INK2, linewidth = 0.3) +
    geom_point(colour = FG_INK2, alpha = 0.35, size = 1.1, stroke = 0) +
    annotate("point", x = ccx_zec50, y = ccx_dwin, shape = 21, fill = "white", colour = FG_INK, size = 3, stroke = 1) +
    annotate("text", x = ccx_zec50, y = ccx_dwin, label = "  CarboTope", hjust = 0, vjust = 1.4, size = 3, colour = FG_INK) +
    annotate("text", x = Inf, y = -Inf, hjust = 1.05, vjust = -0.4, size = 3, colour = FG_INK,
             label = sprintf("FaIR configs (grey): r = %.2f\n%d of %d below zero", r_zec, n_below, n_cfg)) +
    labs(x = "ZEC50 (°C)", y = sprintf("Warming difference, %s (°C)", A$win_lab),
         title = "Temperature difference tracks ZEC") + theme_fg

  prov <- sprintf("Protocol: Sanderson et al. 2025, GMD 18, 5699 (flat10MIP); 10 GtC/yr of CO₂ from preindustrial, CO₂ only.%s CarboTope: %s. FaIR: %s; band = %d-%d %% of 841 configs, deterministic, each arm minus its control. Annual means. Sources: %s.",
                  A$note, sub(";.*", "", ccx$provenance[1]), sub(";.*", "", fs$provenance[1]), FG_PCT[1], FG_PCT[2],
                  paste(basename(c(FG_CCX_CSV, FG_FAIR_SUMM, FG_FAIR_PC)), collapse = ", "))
  fig <- (guide_area() / ((pa | pb | pc) / (pd | pe | pf))) + plot_layout(guides = "collect", heights = c(0.11, 1)) +
    plot_annotation(tag_levels = "a", caption = paste(strwrap(prov, 210), collapse = "\n"),
                    theme = theme(plot.caption = element_text(size = 7.5, colour = FG_INK2, hjust = 0)))
  ggsave(fg_file, fig, width = FG_W, height = FG_H, dpi = FG_DPI, device = ragg::agg_png, bg = "white")
  cat(sprintf(paste0("wrote %s | first crossings CO2 %.1f / %.1f, GMST %.1f / %.1f (CarboTope / FaIR median); ",
                     "warming difference, %s: CarboTope %+.4f K, FaIR median %+.4f K, %d of %d configs below zero; r %.3f\n"),
              fg_file, ccx_x[["d_co2"]], fair_x[["d_co2"]], ccx_x[["gmst"]], fair_x[["gmst"]], A$win_lab, ccx_dwin,
              median(y_f), n_below, n_cfg, r_zec))
}
for (arm in names(FG_ARMS)) render(arm)
