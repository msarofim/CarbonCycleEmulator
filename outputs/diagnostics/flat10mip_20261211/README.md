# flat10MIP zero-emissions vs negative-emissions branches: CarboTope and FaIR, 2026-12-11

The question (Marcus): can CarboTope produce the flat10MIP results, with constant emissions for 100 years followed by
zero emissions (esm-flat10-zec), compared with the same 100 years followed by emissions that ramp down and turn
negative so that cumulative emissions are equal again at year 200 (esm-flat10-cdr)? Does the second path drop below
the first before year 200? And what does FaIR do?

Protocol: Sanderson et al. 2025, GMD 18, 5699-5724, sec. 2.1 (https://gmd.copernicus.org/articles/18/5699/2025/).
10 GtC/yr of CO2 from a preindustrial control for 100 years. zec: zero after year 100. cdr: 10 - 0.2 (t - 100) GtC/yr,
net zero at year 150, -10 GtC/yr at year 200, held at -10 until cumulative emissions are zero at year 300, then zero.
Each year carries the ramp's mid-year value, so cumulative emissions are 1000 GtC at year 100, 1250 at 150, 1000 at 200.

## Answer

CO2 drops below the zero-emissions path about 10 years before cumulative emissions are equal again, in both models.
Temperature crosses at about year 199.5, essentially when cumulative emissions become equal. In FaIR, whether a
configuration crosses before year 200 follows the sign of its zero-emissions commitment (ZEC50): r = 0.93 across the
841 configurations, and 477 of 841 cross before year 200.

| | CarboTope (hilda31fl, central) | FaIR 2.2.4 (calib 1.6.0), median [5-95 %] of 841 |
|---|---|---|
| cdr falls below zec, CO2 (year) | 190.4 | 191.4 [190.5, 192.3] |
| cdr falls below zec, temperature (year) | 199.5 | 199.5 [195.9, 205.4] |
| CO2, cdr minus zec, year 199 (ppm) | -21.5 | -18.3 [-21.2, -16.9] |
| warming, cdr minus zec, year 199 (°C) | -0.0003 | -0.0002 [-0.046, 0.101] |
| cdr peak warming (year) | 149 | 149 [138, 163] |
| T100yr, warming at 1000 GtC, years 91-110 (°C) | 1.46 | 1.42 [1.05, 2.02] |
| airborne fraction, year 100 | 0.405 | 0.407 [0.391, 0.431] |
| ZEC50 (°C) | -0.024 | -0.020 [-0.131, 0.204] |

A linear estimate with the Joos et al. (2013) multi-model impulse response puts the CO2 crossing at year 189. Carbon
emitted in years 100-150 has had 50-100 years to be taken up by the ocean and land when it is matched by removals in
years 150-200, and the recently removed carbon has had little time to be replaced from those reservoirs. In CarboTope
at year 199, with 1000 GtC emitted in both paths, the cdr path holds 26 GtC more in the ocean and 25 GtC more on land,
and 46 GtC less in the atmosphere.

Temperature responds to a CO2 pulse with a short delay and then changes slowly, so the timing of the temperature
crossing depends on whether warming declines (negative ZEC) or rises (positive ZEC) after emissions stop. The paper
reports a related result across ESMs: ZEC50 and the temperature at 1000 GtC on the cdr branch are highly correlated
(sec. 3.2.3).

## Comparison with the paper (sec. 3, 3.1)

- T100yr: ESMs 1.1-2.4 K; FaIR in the paper (an AR6 ensemble) 1.1-2.1 K (10th-90th percentile). Both models here fall
  inside.
- Airborne fraction at year 100: ESMs 0.45-0.55. CarboTope (0.405) and FaIR (0.407) are both below that range.

## How the runs were set up

- CarboTope: canonical mode hilda31fl, central parameter set, periodic preindustrial spin-up. CO2 emissions only,
  split equally between the hemispheres. No land use, ENSO, volcanic aerosol, N deposition or bomb 14C. Temperature
  is the FaIR-fitted climate module's response to CO2 forcing alone, relative to the control run, fed back to the
  carbon cycle and iterated to 1e-6 K.
- FaIR: all 841 configurations, CO2 FFI only, every other species at its baseline emissions, solar, volcanic, land-use
  and irrigation forcing zero, deterministic (stochastic_run off). Every arm is differenced against a control arm per
  configuration. The run with the posterior's stochastic setting gives the same answer to within 0.03 years on both
  median crossings (files `*_stochposterior_*`).
- CarboTope's temperature module is fitted to FaIR's ensemble mean, so the temperature agreement between the two
  models is partly by construction. The CO2 agreement is not: the two carbon cycles are independent.
- After about year 255 the cdr path takes CO2 below preindustrial (CarboTope minimum 212 ppm), outside the
  278-1797 ppm range the CarboTope CO2-to-forcing curve was fitted over. Results after that are extrapolated.
- Isotopes are not reported: a negative fossil flux in CarboTope removes fossil-signature carbon.

## Files

| File | What |
|---|---|
| `ccx_hilda31fl_flat10mip.csv` / `.log` | CarboTope, annual means per arm: emissions, CO2, atmosphere / ocean / land carbon change, CO2 forcing, warming |
| `fair_v160_flat10mip_stochoff_summary.csv` | FaIR median, mean, 5th and 95th percentiles per arm, year and variable, including cdr minus zec |
| `fair_v160_flat10mip_stochoff_percfg.csv` | FaIR per configuration: T100yr, airborne fraction, ZEC50, ZEC90, peak years, crossing years, year-199 differences, seed |
| `fair_v160_flat10mip_stochposterior_*` | The same with the posterior's stochastic setting |
| `fig_flat10mip_carbotope_vs_fair.png` | The six-panel comparison |

Drivers: `calibration/diag_flat10mip.R` (CarboTope; gates G1-G5), `FaIRtoFrEDI/scripts/run_fair_flat10mip_for_ccx.py`
(FaIR; gates G1-G4), `calibration/fig_flat10mip.R` (figure). Every gate was mutation-tested, and both drivers
reproduce their outputs byte for byte on a second run. Commits are stamped in each file's provenance column.
