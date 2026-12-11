# =====================================================================
# fig_flat10mip.R -- esm-flat10-zec vs esm-flat10-cdr in CarboTope's model and in FaIR.
#
# Reads the two drivers' outputs (no model run here):
#   calibration/diag_flat10mip.R                          -> ccx_<mode>_flat10mip.csv
#   FaIRtoFrEDI/scripts/run_fair_flat10mip_for_ccx.py     -> fair_v160_flat10mip_stochoff_{summary,percfg}.csv
# Encoding, fixed across panels: COLOUR = scenario (zec, cdr); LINE TYPE = model (CarboTope solid, FaIR median
# dashed with its 5-95 % band). Time axis = years since emissions began; each annual mean is drawn at its midpoint.
# Panels: (a) emissions; (b) CO2 above the control; (c) warming; (d, e) cdr minus zec for CO2 and warming, zoomed
# on the crossing, each model's crossing marked; (f) FaIR per config: ZEC50 against cdr minus zec warming in year
# FG_COMPARE_YR - 1 (the last year before cumulative emissions are equal again), CarboTope's point on top.
# Usage:  Rscript calibration/fig_flat10mip.R
# =====================================================================
suppressWarnings(suppressMessages({ library(ggplot2); library(patchwork) }))

# ---- named constants: every label and window derives from these ----
FG_DIR        <- file.path("outputs", "diagnostics", "flat10mip_20261211")
FG_CCX_CSV    <- file.path(FG_DIR, "ccx_hilda31fl_flat10mip.csv")
FG_FAIR_SUMM  <- file.path(FG_DIR, "fair_v160_flat10mip_stochoff_summary.csv")
FG_FAIR_PC    <- file.path(FG_DIR, "fair_v160_flat10mip_stochoff_percfg.csv")
FG_FILE       <- file.path(FG_DIR, "fig_flat10mip_carbotope_vs_fair.png")
FG_BRANCH_YR  <- 100
FG_NETZERO_YR <- 150
FG_COMPARE_YR <- 200
FG_ZOOM       <- c(140, 240)
FG_T100_WIN   <- c(90, 109)       # years 91-110 counted from 1 (Sanderson et al. 2025, sec. 3)
FG_ZEC50_WIN  <- c(139, 159)      # years 140-160 counted from 1 (sec. 2.1.2)
FG_PCT        <- c(5, 95)
FG_MODEL_CCX  <- "CarboTope (hilda31fl, central)"
FG_MODEL_FAIR <- "FaIR 2.2.4 (calib 1.6.0), median of 841"
FG_SCEN       <- c(zec = "Zero after year 100 (flat10-zec)", cdr = "Ramp to negative (flat10-cdr)")
FG_COL        <- c(zec = "#257de0", cdr = "#f47230")   # dataviz slots 1-2; tools/palette_check.py min dE 26.3
FG_INK        <- "#191919"; FG_INK2 <- "#666666"; FG_GRID <- "#e6e6e6"
FG_W <- 12; FG_H <- 7.6; FG_DPI <- 200

ccx  <- read.csv(FG_CCX_CSV)
fs   <- read.csv(FG_FAIR_SUMM)
fpc  <- read.csv(FG_FAIR_PC)

# ---- CarboTope readouts, with the drivers' own definitions ----
cx <- function(arm) ccx[ccx$arm == arm, ]
crossing <- function(year, d) {
  k <- which(year > FG_BRANCH_YR + 1 & d < 0)[1]
  (year[k - 1] + 0.5) + d[k - 1] / (d[k - 1] - d[k])
}
ccx_diff <- data.frame(year = cx("zec")$year, d_co2 = cx("cdr")$d_co2_ppm - cx("zec")$d_co2_ppm,
                       gmst = cx("cdr")$gmst - cx("zec")$gmst)
ccx_x <- c(d_co2 = crossing(ccx_diff$year, ccx_diff$d_co2), gmst = crossing(ccx_diff$year, ccx_diff$gmst))
f10 <- cx("flat10"); t100 <- mean(f10$gmst[f10$year >= FG_T100_WIN[1] & f10$year <= FG_T100_WIN[2]])
z <- cx("zec"); ccx_zec50 <- mean(z$gmst[z$year >= FG_ZEC50_WIN[1] & z$year <= FG_ZEC50_WIN[2]]) - t100
ccx_d199 <- ccx_diff$gmst[ccx_diff$year == FG_COMPARE_YR - 1]
fair_x <- c(d_co2 = median(fpc$cross_co2_t), gmst = median(fpc$cross_gmst_t))
n_before <- sum(fpc$cross_gmst_t < FG_COMPARE_YR); n_cfg <- nrow(fpc)
r_zec <- cor(fpc$ZEC50_K, fpc$d_gmst_cdr_minus_zec_y199_K)

# ---- long tables ----
lines_ccx <- function(var_ccx) do.call(rbind, lapply(c("zec", "cdr"), function(a)
  data.frame(scen = a, t = cx(a)$year + 0.5, y = cx(a)[[var_ccx]], model = FG_MODEL_CCX)))
lines_fair <- function(var_fair) do.call(rbind, lapply(c("zec", "cdr"), function(a) {
  d <- fs[fs$arm == a & fs$var == var_fair, ]
  data.frame(scen = a, t = d$year + 0.5, y = d$median, lo = d$p05, hi = d$p95, model = FG_MODEL_FAIR) }))
emis <- do.call(rbind, lapply(c("zec", "cdr"), function(a) data.frame(scen = a, t = cx(a)$year + 0.5, y = cx(a)$emis_GtC_yr)))

theme_fg <- theme_minimal(base_size = 11) +
  theme(panel.grid.minor = element_blank(), panel.grid.major = element_line(colour = FG_GRID, linewidth = 0.3),
        axis.text = element_text(colour = FG_INK2), axis.title = element_text(colour = FG_INK),
        plot.title = element_text(colour = FG_INK, size = 11, face = "plain"),
        plot.tag = element_text(colour = FG_INK, face = "bold"), legend.title = element_blank(),
        legend.text = element_text(size = 10, colour = FG_INK), legend.position = "none")
vlines <- function() list(
  geom_vline(xintercept = c(FG_BRANCH_YR, FG_NETZERO_YR, FG_COMPARE_YR), colour = FG_INK2, linewidth = 0.3, linetype = "dotted"))
scen_scale <- list(scale_colour_manual(values = FG_COL, labels = FG_SCEN, breaks = names(FG_SCEN),
                                       guide = guide_legend(order = 1)),
                   scale_fill_manual(values = FG_COL, guide = "none"))
lt_scale <- scale_linetype_manual(values = setNames(c("solid", "22"), c(FG_MODEL_CCX, FG_MODEL_FAIR)),
                                  guide = guide_legend(order = 2, override.aes = list(colour = FG_INK)))

pa <- ggplot(emis, aes(t, y, colour = scen)) + vlines() + geom_hline(yintercept = 0, colour = FG_INK2, linewidth = 0.3) +
  geom_step(linewidth = 0.8, direction = "mid") + scen_scale +
  annotate("text", x = FG_NETZERO_YR + 6, y = -9.5, label = "net zero", angle = 90,
           hjust = 0, size = 2.9, colour = FG_INK2) +
  annotate("text", x = FG_COMPARE_YR + 6, y = 2, label = sprintf("cumulative emissions\nequal again (year %d)", FG_COMPARE_YR),
           hjust = 0, size = 2.9, colour = FG_INK2) +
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

panel_diff <- function(var_ccx, var_fair, ylab, title, digits) {
  d <- fs[fs$arm == "cdr_minus_zec" & fs$var == var_fair & fs$year + 0.5 >= FG_ZOOM[1] & fs$year + 0.5 <= FG_ZOOM[2], ]
  c <- ccx_diff[ccx_diff$year + 0.5 >= FG_ZOOM[1] & ccx_diff$year + 0.5 <= FG_ZOOM[2], ]
  xs <- data.frame(t = c(ccx_x[[var_ccx]], fair_x[[var_ccx]]), model = c(FG_MODEL_CCX, FG_MODEL_FAIR))
  ylim <- range(c(d$p05, d$p95, c[[var_ccx]]))
  ggplot() + geom_vline(xintercept = c(FG_NETZERO_YR, FG_COMPARE_YR), colour = FG_INK2, linewidth = 0.3, linetype = "dotted") +
    geom_hline(yintercept = 0, colour = FG_INK2, linewidth = 0.4) +
    geom_ribbon(data = d, aes(year + 0.5, ymin = p05, ymax = p95), fill = FG_INK2, alpha = 0.16) +
    geom_line(data = d, aes(year + 0.5, median, linetype = FG_MODEL_FAIR), colour = FG_INK, linewidth = 0.7) +
    geom_line(data = c, aes(year + 0.5, .data[[var_ccx]], linetype = FG_MODEL_CCX), colour = FG_INK, linewidth = 0.9) +
    geom_point(data = xs, aes(t, 0), shape = 21, fill = "white", colour = FG_INK, size = 2.6, stroke = 0.8) +
    annotate("text", x = FG_ZOOM[1] + 2, y = ylim[1] + 0.06 * diff(ylim), hjust = 0, vjust = 0, size = 3, colour = FG_INK,
             label = sprintf("Falls below zero at year %.1f (CarboTope)\nand %.1f (FaIR median)", ccx_x[[var_ccx]], fair_x[[var_ccx]])) +
    lt_scale + coord_cartesian(xlim = FG_ZOOM) +
    labs(x = "Years since emissions began", y = ylab, title = title) + theme_fg
}
pd <- panel_diff("d_co2", "d_co2", "CO₂, ramp minus zero (ppm)", "Difference in CO₂")
pe <- panel_diff("gmst", "gmst", "Warming, ramp minus zero (°C)", "Difference in temperature")

pf <- ggplot(fpc, aes(ZEC50_K, d_gmst_cdr_minus_zec_y199_K)) +
  geom_hline(yintercept = 0, colour = FG_INK2, linewidth = 0.4) + geom_vline(xintercept = 0, colour = FG_INK2, linewidth = 0.3) +
  geom_point(colour = FG_INK2, alpha = 0.35, size = 1.1, stroke = 0) +
  annotate("point", x = ccx_zec50, y = ccx_d199, shape = 21, fill = "white", colour = FG_INK, size = 3, stroke = 1) +
  annotate("text", x = ccx_zec50, y = ccx_d199, label = "  CarboTope", hjust = 0, vjust = 1.4, size = 3, colour = FG_INK) +
  annotate("text", x = Inf, y = -Inf, hjust = 1.05, vjust = -0.4, size = 3, colour = FG_INK,
           label = sprintf("FaIR configs (grey): r = %.2f\n%d of %d below zero", r_zec, n_before, n_cfg)) +
  labs(x = "ZEC50 (°C)", y = sprintf("Warming, ramp minus zero, year %d (°C)", FG_COMPARE_YR - 1),
       title = "Temperature crossing tracks ZEC") + theme_fg

prov <- sprintf("Protocol: Sanderson et al. 2025, GMD 18, 5699 (flat10MIP); 10 GtC/yr of CO₂ from preindustrial, CO₂ only. CarboTope: %s. FaIR: %s; band = %d-%d %% of 841 configs, deterministic, each arm minus its control. Annual means. Sources: %s.",
                sub(";.*", "", ccx$provenance[1]), sub(";.*", "", fs$provenance[1]), FG_PCT[1], FG_PCT[2], paste(basename(c(FG_CCX_CSV, FG_FAIR_SUMM, FG_FAIR_PC)), collapse = ", "))
fig <- (guide_area() / ((pa | pb | pc) / (pd | pe | pf))) + plot_layout(guides = "collect", heights = c(0.11, 1)) +
  plot_annotation(tag_levels = "a", caption = paste(strwrap(prov, 210), collapse = "\n"),
                  theme = theme(plot.caption = element_text(size = 7.5, colour = FG_INK2, hjust = 0)))
ggsave(FG_FILE, fig, width = FG_W, height = FG_H, dpi = FG_DPI, device = ragg::agg_png, bg = "white")
cat(sprintf("wrote %s | crossings CO2 %.1f / %.1f, GMST %.1f / %.1f (CarboTope / FaIR median); FaIR %d of %d before %d; r %.3f\n",
            FG_FILE, ccx_x[["d_co2"]], fair_x[["d_co2"]], ccx_x[["gmst"]], fair_x[["gmst"]], n_before, n_cfg, FG_COMPARE_YR, r_zec))
