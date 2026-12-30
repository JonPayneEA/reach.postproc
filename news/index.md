# Changelog

## reach.postproc 0.16.1

### Bug fixes

- It installs with S7 before 1.0 again. Installing stopped with “object
  ‘autoplot’ not found”.

## reach.postproc 0.16.0

### Bug fixes

- **Lead times are lengths of time, not numbers of rows.**
  [`fixed_lead_ar()`](https://jonpayneea.github.io/reach.postproc/reference/fixed_lead_ar.md),
  [`fixed_lead_arma()`](https://jonpayneea.github.io/reach.postproc/reference/fixed_lead_arma.md)
  and
  [`single_origin_ar_update()`](https://jonpayneea.github.io/reach.postproc/reference/single_origin_ar_update.md)
  counted rows, so after a gap they used errors older than the lead
  time: with 5 hours of observations missing, a “1 hour” update started
  from an error 6 hours old. They now put the series on every model step
  first, and a step that is missing is missing. Scores over a record
  with gaps change. An aligned series leaves out rows with no
  observation unless `join = "full"`, so most real records were
  affected.
- Data that do not step by `time_step_minutes` are refused. Hourly data
  used to be scored as if they were 15-minute.
- `fixed_lead_ar(method = "roots")` works the projection out from the
  roots, as its help said. It returned the recurrence with another name
  on it.
- [`score_lead_times()`](https://jonpayneea.github.io/reach.postproc/reference/score_lead_times.md)
  returns the `metrics` asked for, with `"maximum_absolute_error"` and
  `"outperformance_rate"` now among them. The default gives the same
  table as before.
- `align_forecast_series(duplicate_action = "mean")` gives `NA`, not
  `NaN`, where every duplicate is missing.

## reach.postproc 0.15.1

### Bug fixes

- [`fit_ar_from_events()`](https://jonpayneea.github.io/reach.postproc/reference/fit_ar_from_events.md)
  left the event weights in the residual standard error it records as
  `fit_residual_se`, so with `weighting = "variance"` (the default) or
  `"equal_event"` it was far too small. It is now in the units of the
  errors, as
  [`fit_arma_from_events()`](https://jonpayneea.github.io/reach.postproc/reference/fit_arma_from_events.md)
  gives it. The coefficients were not affected. Fit again before quoting
  the figure.
- [`plot_lead_times()`](https://jonpayneea.github.io/reach.postproc/reference/plot_lead_times.md)
  ignored `common_period_only`. By default the chart now covers only the
  period when every lead has an update, as its help said.
  [`plot()`](https://rdrr.io/r/graphics/plot.default.html) and
  `autoplot()` take it too.

## reach.postproc 0.15.0

- Every result prints a short summary in place of its internals:
  parameter sets, roots, assessments, forecasts, aligned series,
  lead-time results, and ET-AR triggers and configurations.
- [`plot()`](https://rdrr.io/r/graphics/plot.default.html) and
  [`ggplot2::autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
  draw roots, AR, TJ-AR and ET-AR forecasts, and lead-time results. The
  two draw the same chart.
  [`plot_ar()`](https://jonpayneea.github.io/reach.postproc/reference/plot_ar.md)
  and
  [`plot_lead_times()`](https://jonpayneea.github.io/reach.postproc/reference/plot_lead_times.md)
  remain, and return what `autoplot()` does.
- [`as.data.frame()`](https://rdrr.io/r/base/as.data.frame.html) gives
  the table of any result that holds one.
- Needs `reach.viz` 0.4.0 and ggplot2 4.0.0. No calculation changes.

## reach.postproc 0.14.0

- The charts are drawn in the `reach.viz` style, which is now needed.
  Observed is black, simulated blue and updated orange, as in the other
  packages. No result changes.
- [`plot_ar()`](https://jonpayneea.github.io/reach.postproc/reference/plot_ar.md)
  gives each verdict on a root its own shape as well as its colour.
- [`plot_lead_times()`](https://jonpayneea.github.io/reach.postproc/reference/plot_lead_times.md)
  lists the leads from shortest to longest.
- [`plot_single_origin_update()`](https://jonpayneea.github.io/reach.postproc/reference/plot_single_origin_update.md)
  names the AR correction in the key when it is drawn.

## reach.postproc 0.13.1

### Bug fixes

- [`standard_family_ar_table()`](https://jonpayneea.github.io/reach.postproc/reference/standard_family_ar_table.md)
  no longer fails at long time steps. The family cannot represent a
  principal decay shorter than about 4.88 steps, so at 60 minutes the “3
  hours” set (3 steps) has no member. The table now leaves such rows out
  and warns, naming them.
- [`plot_jump_sensitivity()`](https://jonpayneea.github.io/reach.postproc/reference/plot_jump_sensitivity.md)
  no longer says an omitted jump was numerically singular when it failed
  for another reason, such as too little history. The warning now says
  the projection could not be computed; the reason is in
  `attr(plot, "failed_jumps")`, as before.

### Tests

- Class checks use
  [`S7::S7_inherits()`](https://rconsortium.github.io/S7/reference/S7_inherits.html).
  S7 1.0.0 qualifies class names with the package
  (`reach.postproc::ARParameterSet`), so `inherits(x, "ARParameterSet")`
  no longer matched.
- The infinite-principal-decay ranking test builds an exact unit root.
  [`default_et_ar_steady_parameters()`](https://jonpayneea.github.io/reach.postproc/reference/default_et_ar_steady_parameters.md)’s
  published coefficients are rounded, and give a principal decay of
  about 3.2 million steps; a new test pins that value by closed form,
  and the help page now says so.
- The jump-sensitivity test reads the plot from the call rather than
  from `expect_warning()`, which in testthat edition 3 returns the
  warning. A new test covers a jump whose modal weights cannot be
  scaled.

## reach.postproc 0.13.0

### New functions

- [`fit_arma_from_events()`](https://jonpayneea.github.io/reach.postproc/reference/fit_arma_from_events.md):
  AR and MA coefficients fitted together from event windows, the ARMA
  counterpart of
  [`fit_ar_from_events()`](https://jonpayneea.github.io/reach.postproc/reference/fit_ar_from_events.md).
  Weighted conditional least squares: each event’s innovations restart
  at its start, and the weights are
  [`fit_ar_from_events()`](https://jonpayneea.github.io/reach.postproc/reference/fit_ar_from_events.md)’s.
  The search starts from the Hannan-Rissanen estimate. With
  `ma_order = 0` it gives
  [`fit_ar_from_events()`](https://jonpayneea.github.io/reach.postproc/reference/fit_ar_from_events.md)’s
  fit exactly. It is not constrained, and warns when its MA part is not
  invertible.
- `ARMAParameterSet` and
  [`arma_parameters()`](https://jonpayneea.github.io/reach.postproc/reference/arma_parameters.md):
  an AR set with its MA coefficients (`b_1`, `b_2`, …), in the additive
  form
  [`forecast_arma()`](https://jonpayneea.github.io/reach.postproc/reference/forecast_arma.md)
  already evaluates.
- [`ma_invertibility()`](https://jonpayneea.github.io/reach.postproc/reference/ma_invertibility.md):
  the zeros of an MA part, and whether all lie inside the unit circle.
- [`arma_innovations()`](https://jonpayneea.github.io/reach.postproc/reference/arma_innovations.md):
  the innovations an ARMA set recovers from an error series, restarting
  after each gap.
- [`fixed_lead_arma()`](https://jonpayneea.github.io/reach.postproc/reference/fixed_lead_arma.md):
  an ARMA set’s corrections at fixed lead times, as
  [`fixed_lead_ar()`](https://jonpayneea.github.io/reach.postproc/reference/fixed_lead_ar.md)
  gives an AR set’s, returned as an `ARLeadTimeResult` for
  [`score_lead_times()`](https://jonpayneea.github.io/reach.postproc/reference/score_lead_times.md).
  The correction is linear in the errors and innovations at the origin,
  so it is worked out for the whole series at once; a year of 15-minute
  steps takes well under a second. With no MA part it gives
  [`fixed_lead_ar()`](https://jonpayneea.github.io/reach.postproc/reference/fixed_lead_ar.md)’s
  corrections exactly.

### Why

- pdmS7’s `7_postprocessing` module is to score a fitted ARMA set as a
  candidate beside the AR sets (its 0.77.0), as IMFS takes MA terms. A
  second, narrow exception to this package having no estimator of its
  own, for the same reason as
  [`fit_ar_from_events()`](https://jonpayneea.github.io/reach.postproc/reference/fit_ar_from_events.md):
  fitting to flood events alone, reviewably.

### Documentation

- “AR and ARMA for Flood Forecasting” gains a section on fitting,
  checking and scoring an ARMA set.

## reach.postproc 0.12.2

### Documentation

- Added a red “In development” banner (matching the `#D4351C`
  unstable-root colour
  [`plot_ar()`](https://jonpayneea.github.io/reach.postproc/reference/plot_ar.md)
  already uses) at the top of “Event Triggered and Time Jumped AR” and
  directly above the ET-AR option in “Setting AR Parameters for a New
  Model”, so the status from 0.12.1 is visible before reading, not just
  stated in prose partway through. Deliberately not added to “AR and
  ARMA for Flood Forecasting” or “Characteristic Roots for Novice Flood
  Forecast Modellers”: ET-AR is a single passing mention in each, and a
  page-width banner there would misrepresent the rest of those
  vignettes’ content as being “in development” too.

## reach.postproc 0.12.1

### Documentation

- ET-AR’s status was previously inconsistent across the docs: clearly
  flagged as “currently untested and not deployable in IMFS” in “Setting
  AR Parameters for a New Model”, but only vaguely gestured at (“marks
  trigger choice… as experimental”) in its own dedicated vignette, and
  unflagged entirely in the roxygen docs for
  [`et_ar_configuration()`](https://jonpayneea.github.io/reach.postproc/reference/et_ar_configuration.md),
  [`event_ar_parameters()`](https://jonpayneea.github.io/reach.postproc/reference/event_ar_parameters.md),
  [`forecast_et_ar()`](https://jonpayneea.github.io/reach.postproc/reference/forecast_et_ar.md)
  and
  [`forecast_et_tj_ar()`](https://jonpayneea.github.io/reach.postproc/reference/forecast_et_tj_ar.md).
  All of these, plus the README vignette list, the pkgdown “Advanced
  methods” article group, and the passing mentions in “AR and ARMA for
  Flood Forecasting” and “Characteristic Roots for Novice Flood Forecast
  Modellers”, now state consistently: ET-AR is in development, untested
  and not yet applied operationally (not currently deployable in IMFS).
  TJ-AR’s narrower, separate caveat (trigger and jump-size selection not
  yet site-independent) is kept distinct rather than merged into this,
  since it is not the same claim and isn’t established to the same
  degree. No code or function behaviour changed.

## reach.postproc 0.12.0

### New functions

- [`feh_time_to_peak()`](https://jonpayneea.github.io/reach.postproc/reference/feh_time_to_peak.md)
  and
  [`feh_lag()`](https://jonpayneea.github.io/reach.postproc/reference/feh_lag.md):
  estimate FEH (Flood Estimation Handbook) time-to-peak and lag from
  standard catchment descriptors (`PROPWET`, `DPLBAR`, `DPSBAR`,
  `URBEXT`). Ported from a team member’s standalone analysis script.
  This is the “proper FEH… time-to-peak calculation”
  [`response_time_steps_from_tp()`](https://jonpayneea.github.io/reach.postproc/reference/response_time_steps_from_tp.md)’s
  own documentation has flagged as missing since that function was
  written;
  [`response_time_steps_from_tp()`](https://jonpayneea.github.io/reach.postproc/reference/response_time_steps_from_tp.md)
  itself is unchanged, and its time-to-peak/AR-decay-time approximation
  is exactly as provisional as before – this only gives its input a
  traceable source instead of a guess.
- [`single_origin_ar_update()`](https://jonpayneea.github.io/reach.postproc/reference/single_origin_ar_update.md)
  and
  [`plot_single_origin_update()`](https://jonpayneea.github.io/reach.postproc/reference/plot_single_origin_update.md):
  project one AR update forward from a single forecast origin to the end
  of an aligned series, and plot it against the observed and simulated
  hydrograph. Deliberately not a replacement for
  [`fixed_lead_ar()`](https://jonpayneea.github.io/reach.postproc/reference/fixed_lead_ar.md):
  [`fixed_lead_ar()`](https://jonpayneea.github.io/reach.postproc/reference/fixed_lead_ar.md)
  reconstructs what a fixed-lead update would have said at *every*
  timestep, retrospectively, for scoring; this issues exactly *one*
  forecast, from *one* origin, projected forward uninterrupted – closer
  to what an operational forecaster sees at a single point in time. Also
  ported from a team member’s script, which pulled its own series
  directly from the WISKI API; that part is out of scope here (see
  README “Scope”) and stays in `reach.io` – this covers only the part
  downstream of that pull, starting from an already-aligned series.

### Documentation

- “Using reach.postproc” gains a worked “Project a single update from
  one forecast origin” section using
  [`single_origin_ar_update()`](https://jonpayneea.github.io/reach.postproc/reference/single_origin_ar_update.md),
  and the top-of-vignette task-flow diagram now includes that path
  alongside
  [`fixed_lead_ar()`](https://jonpayneea.github.io/reach.postproc/reference/fixed_lead_ar.md).
- “Setting AR Parameters for a New Model” now points to
  [`feh_lag()`](https://jonpayneea.github.io/reach.postproc/reference/feh_lag.md)
  where it already named FEH lag as example evidence for option 3.

## reach.postproc 0.11.2

### Documentation

- “Selecting a Default-Family Parameter Set” gains a plain-English
  walkthrough alongside the formal maths, a fully worked nine-hour
  example showing every intermediate number by hand (matched against the
  package’s own output), and a new “Where does 1.765 come from?”
  section. That section is deliberately honest rather than invented:
  `1.765` is not derived anywhere in this package; it is the first AR
  coefficient both the EA’s 2024 default and the steady ET-AR default
  already independently publish, and this family’s construction was
  reverse-engineered from noticing that agreement, not the other way
  round. The underlying calibration that originally produced `1.765` is
  not recorded in this repository; flagged as a documentation gap to
  close if that provenance exists in EA governance material.

## reach.postproc 0.11.1

### Changes

- [`fit_ar_from_events()`](https://jonpayneea.github.io/reach.postproc/reference/fit_ar_from_events.md)
  gains two guardrails against an estimator that could otherwise hand
  back an unstable or ill-conditioned fit without complaint.
  `minimum_rows_per_parameter` (default `10`, always enforced) rejects a
  pooled fit with too few regression rows relative to `order`, the same
  category of guard as the existing per-event length check, just applied
  to the pooled total. `strict` (default `FALSE`, opt-in) runs
  [`assess()`](https://jonpayneea.github.io/reach.postproc/reference/assess.md)
  internally and errors rather than returning a fit that fails it,
  reusing the package’s single root-acceptance criteria rather than
  duplicating any of its thresholds inside the estimator. `strict`
  defaults to `FALSE`, not `TRUE`, to keep this function’s contract
  consistent with every other construction path, where
  [`assess()`](https://jonpayneea.github.io/reach.postproc/reference/assess.md)
  is always a separate, explicit step. Extra arguments are forwarded to
  [`assess()`](https://jonpayneea.github.io/reach.postproc/reference/assess.md)
  via `...` when `strict = TRUE`, and ignored (with a warning)
  otherwise.

## reach.postproc 0.11.0

### New functions

- [`fit_ar_from_events()`](https://jonpayneea.github.io/reach.postproc/reference/fit_ar_from_events.md):
  fits AR coefficients directly from a set of event windows, by weighted
  least squares across all of them at once, with event boundaries
  respected by construction (each event builds its own lagged design
  matrix in isolation; no regression row is ever formed across an event
  boundary, unlike naively concatenating events into one series first).
  This is a deliberate, narrow exception to `reach.postproc` otherwise
  having no AR estimator of its own: everywhere else, coefficients come
  from published defaults, a default-family construction, or Performance
  Testing (PT), which fits across a model’s whole residual record with
  no way to restrict to events. Defaults to `weighting = "variance"`
  (each event’s rows weighted by `1 / (n_rows * variance)`) rather than
  the more obvious-looking `weighting = "equal_event"` (`1 / n_rows`),
  because a stress test run before this function was written showed
  row-count weighting alone barely protects a pooled fit from being
  dominated by one atypical, much-larger-magnitude event, while variance
  weighting does. Returns an ordinary `ARParameterSet` with per-event
  fit diagnostics attached (`fit_weighting`, `fit_total_rows`,
  `fit_n_events`, `fit_residual_se`, `fit_per_event`), so a fit
  dominated by one event is visible rather than silently trusted.

### Documentation

- Two new vignettes: “Event-Pooled AR Fitting: Mathematics and
  Validation” (the weighted least squares derivation and the executable
  stress test behind the default weighting scheme) and “Event-Pooled AR
  Fitting for Novice Flood Forecast Modellers” (the same material in
  plain English).

## reach.postproc 0.10.2

### Documentation

- New vignette, “Setting AR Parameters for a New Model”
  (`setting-parameters-for-a-new-model.Rmd`): a decision guide for a
  model with no existing calibration, covering PT-fitted coefficients,
  the standard and continuous default-family constructions, fully custom
  timescale construction, and ET-AR (flagged explicitly as untested and
  not yet deployable in IMFS). Frames the four deployable paths as a
  lifecycle rather than a flat menu: PT cannot run until a model has
  been live long enough to accumulate a residual series, so an a-priori
  default-family or custom-timescale choice is the deliberate,
  provisional bridge to go-live, intended to be superseded by a PT refit
  once that history exists. Includes a Mermaid decision tree and a
  validation checklist shared by every path.

## reach.postproc 0.10.1

### Documentation

- “Selecting a Default-Family Parameter Set” gains two plots:
  [`plot_ar()`](https://jonpayneea.github.io/reach.postproc/reference/plot_ar.md)
  on the worked nine-hour example’s roots, and a new “Visualising the
  family” section with a custom plot overlaying the principal, middle
  and fast roots of five standard members (3 hours to Infinite) on one
  unit circle. Makes the “why the coefficients change so little” claim
  visible rather than asserted: the principal root visibly compresses
  towards `1` as decay time lengthens, numerically confirmed (the
  3-hours-to-12-hours gap in the principal root is roughly 91x the
  16-days-to-Infinite gap, despite the second pair spanning far more
  decay time).

## reach.postproc 0.10.0

### New functions

- [`default_family_ar_parameters()`](https://jonpayneea.github.io/reach.postproc/reference/default_family_ar_parameters.md):
  constructs a continuous analytical family of default AR(3) parameter
  sets from a single principal decay timescale, holding the first
  coefficient and fast root fixed and solving the middle root so the
  three roots sum to the fixed `a_1`. Verified by hand and numerically
  against the test suite: the “1 day” and “Infinite” members reproduce
  [`default_ar_parameters()`](https://jonpayneea.github.io/reach.postproc/reference/default_ar_parameters.md)’s
  and
  [`default_et_ar_steady_parameters()`](https://jonpayneea.github.io/reach.postproc/reference/default_et_ar_steady_parameters.md)’s
  published coefficients almost to the last digit, which is strong
  evidence the construction is correct and that those two
  previously-independent hard-coded defaults are in fact the same
  analytical family.
- [`standard_family_ar_parameters()`](https://jonpayneea.github.io/reach.postproc/reference/standard_family_ar_parameters.md)
  and
  [`standard_family_ar_table()`](https://jonpayneea.github.io/reach.postproc/reference/standard_family_ar_table.md):
  the published standard catalogue (3 hours to 64 days, plus Infinite)
  as named lookups on the same construction, for governance recognition
  rather than bespoke calibration.
- New vignette, “Selecting a Default-Family Parameter Set”
  (`default-parameter-family-section.Rmd`), covering the practical
  workflow and the full mathematical derivation, including a worked
  nine-hour example.

### Bug fixes

- [`default_family_ar_parameters()`](https://jonpayneea.github.io/reach.postproc/reference/default_family_ar_parameters.md)’s
  fast root was taken via `Re(root_from_timescale(...))` with no check
  that the result was actually real. Any `fast_period_steps` other than
  `Inf` or `2` would have been genuinely complex, and
  [`Re()`](https://rdrr.io/r/base/complex.html) would have silently
  discarded the imaginary half rather than error, producing a subtly
  wrong, truncated root with no indication anything was lost. Now
  validated explicitly.
- [`standard_family_ar_parameters()`](https://jonpayneea.github.io/reach.postproc/reference/standard_family_ar_parameters.md)
  and
  [`standard_family_ar_table()`](https://jonpayneea.github.io/reach.postproc/reference/standard_family_ar_table.md)
  hard-coded a 15-minute model timestep regardless of what the caller’s
  model actually used, even though the principal decay labels (“12
  hours”, say) only translate to a specific number of model steps – and
  therefore specific AR coefficients – once the timestep is known. Both
  now take and forward `time_step_minutes`, defaulting to 15 for
  backward compatibility.

### Governance

- `R/14-default-parameter-family.R` now carries the mandatory header
  block (it had none), and explanatory comments at each non-obvious
  decision: the tighter-than-default `1e-12` tolerance passed to
  [`roots_to_parameters()`](https://jonpayneea.github.io/reach.postproc/reference/roots_to_parameters.md),
  the [`attr()`](https://rdrr.io/r/base/attr.html)-based provenance
  metadata’s limits (informational only, not guaranteed to survive
  further transformation elsewhere in the package), and the family’s
  implicit shortest representable principal decay (around 1.2 hours at
  default settings, scaling with `time_step_minutes`).
- Added validation and regression tests to `test-default-family-ar.R`:
  invalid `principal_decay`/`time_step_minutes`, the new
  `fast_period_steps` guard, the too-short-principal-decay failure path,
  a `units = "days"` check, and regression coverage for the
  `time_step_minutes` forwarding fix.

## reach.postproc 0.9.5

### Documentation

- `developer-mathematics.Rmd` gains “Floating-point residuals on real
  roots”, immediately after the modal-vs-reciprocal-lag section: why a
  mathematically real root prints with a nonzero imaginary part at the
  $`10^{-15}`$–$`10^{-16}`$ scale (different routes to the same true
  value accumulate different, unrelated floating-point rounding noise),
  and why
  [`roots()`](https://jonpayneea.github.io/reach.postproc/reference/roots.md)’s
  `tolerance = sqrt(.Machine$double.eps)` default correctly classifies
  it as real anyway. Prompted by exactly this showing up while comparing
  the modal and reciprocal-lag worked example.
- `roots-for-novices.Rmd`’s “Try it yourself” section now has a short,
  plain-English note on the same residual, since its own third example
  produces one, with a link through to the full explanation.

## reach.postproc 0.9.4

### Documentation

- `developer-mathematics.Rmd` gains a new section, “Modal roots versus
  reciprocal lag roots”, recording the mathematical contract between
  `reach.postproc`’s modal-root convention
  (`root_real`/`root_imaginary`, stable inside the unit circle) and the
  Box-Jenkins/ARIMA backshift-operator convention
  (`lag_root_real`/`lag_root_imaginary`, stable outside it). The two are
  reciprocals of the same model, not competing answers, and this had
  never been written down as an explicit contract before – it came up as
  a real point of confusion when an external check of this package’s
  root output used the other convention and got, correctly, different
  numbers. Includes a worked, executable example and a one-line warning
  for future maintainers: a convention mismatch isn’t a defect.
- `roots-for-novices.Rmd` now cross-references this section rather than
  leaving `lag_root_*` unexplained.

## reach.postproc 0.9.3

### Documentation

- Added a new vignette, “Characteristic Roots for Novice Flood Forecast
  Modellers” (`roots-for-novices.Rmd`): a plain-English deep dive on
  what a characteristic root is, how modulus and the unit circle
  determine stability, what decay time and oscillation mean in practice,
  how complex conjugate pairs work, and how
  [`roots()`](https://jonpayneea.github.io/reach.postproc/reference/roots.md),
  [`root_table()`](https://jonpayneea.github.io/reach.postproc/reference/root_table.md),
  [`plot_ar()`](https://jonpayneea.github.io/reach.postproc/reference/plot_ar.md),
  [`assess()`](https://jonpayneea.github.io/reach.postproc/reference/assess.md)
  and
  [`decompose_ar()`](https://jonpayneea.github.io/reach.postproc/reference/decompose_ar.md)
  fit together. Includes the hand-checkable worked examples from recent
  root-finding troubleshooting. Added to the pkgdown “Getting started”
  article group, between “ARMA for Novice Flood Forecast Modellers” and
  “Using reach.postproc”.
- README’s vignette list was stale (said “four vignettes”, missed “Event
  Triggered and Time Jumped AR” as well as the new one); corrected to
  list all six.

## reach.postproc 0.9.2

### Bug fixes

- [`ar_parameters_from_timescales()`](https://jonpayneea.github.io/reach.postproc/reference/ar_parameters_from_timescales.md)
  could never actually produce a genuinely oscillating
  (complex-conjugate) root pair.
  [`root_from_timescale()`](https://jonpayneea.github.io/reach.postproc/reference/root_from_timescale.md)
  always rotates by `+2*pi/period`, so it only ever returns one member
  of a pair; any `oscillation_period` other than `Inf` (real) or `2`
  (real, period-2 alternation) therefore failed
  [`roots_to_parameters()`](https://jonpayneea.github.io/reach.postproc/reference/roots_to_parameters.md)’s
  “complex roots must occur as conjugate pairs” check. In practice this
  meant every parameter set built through the documented timescale API
  was entirely real, which is why
  [`plot_ar()`](https://jonpayneea.github.io/reach.postproc/reference/plot_ar.md)
  never showed a point off the real axis regardless of what was asked
  for – not a plotting bug, a construction one.
  [`ar_parameters_from_timescales()`](https://jonpayneea.github.io/reach.postproc/reference/ar_parameters_from_timescales.md)
  now adds the missing conjugate automatically whenever a genuinely
  complex root is requested. This changes its order contract: an entry
  with a non-trivial period now contributes two roots, not one, so the
  resulting AR order can exceed `length(decay_times)`. Documented on
  both functions, with a worked oscillating-pair example.

## reach.postproc 0.9.1

### Bug fixes

- Fixed Mermaid diagrams not rendering on the pkgdown home page (the
  “Syntax error in text” box on
  <https://jonpayneea.github.io/reach.postproc/>). The home page is
  built from `README.md` directly, not through knitr, so its fenced
  ```` ```mermaid ```` blocks were rendered by pkgdown as
  `<pre class="mermaid"><code>...</code></pre>`: the diagram source ends
  up nested inside a `<code>` child, which Mermaid’s client-side
  renderer cannot read. Every vignette already avoids this by writing
  diagrams through a `render_mermaid()` helper that emits a flat
  `<pre class="mermaid">TEXT</pre>` with no nesting. `README.md`’s two
  diagrams now use that same raw-HTML shape. The `_pkgdown.yml` unwrap
  script, which was targeting a DOM shape pkgdown has never actually
  produced here, now also targets the shape it does produce, as a
  defensive fallback should a fenced block be used again.
- [`lead_time_series()`](https://jonpayneea.github.io/reach.postproc/reference/lead_time_series.md),
  [`et_ar_series()`](https://jonpayneea.github.io/reach.postproc/reference/et_ar_series.md)
  and
  [`tj_ar_series()`](https://jonpayneea.github.io/reach.postproc/reference/tj_ar_series.md)
  had `@examples` blocks containing only a commented-out call. All three
  now have runnable examples.

## reach.postproc 0.9.0

### New functions

- [`response_time_steps_from_tp()`](https://jonpayneea.github.io/reach.postproc/reference/response_time_steps_from_tp.md):
  converts a catchment time-to-peak into the `response_time_steps`
  argument of
  [`event_ar_parameters()`](https://jonpayneea.github.io/reach.postproc/reference/event_ar_parameters.md).
  **Temporary**: time-to-peak and AR decay time are different physical
  quantities, and equating them is a modelling approximation, not a
  derived equivalence. This belongs in `reach.hydro` once that module
  has a proper FEH or unit-hydrograph time-to-peak calculation; it
  should move there rather than be extended in place. Treat its output
  as a starting estimate to validate with
  [`assess()`](https://jonpayneea.github.io/reach.postproc/reference/assess.md)
  and
  [`fixed_lead_ar()`](https://jonpayneea.github.io/reach.postproc/reference/fixed_lead_ar.md)
  /
  [`score_lead_times()`](https://jonpayneea.github.io/reach.postproc/reference/score_lead_times.md),
  never as a fitted parameter.

## reach.postproc 0.8.1

### Bug fixes

- [`assess_jump_size()`](https://jonpayneea.github.io/reach.postproc/reference/assess_jump_size.md):
  fixed root ranking when the principal root has infinite decay (the
  steady-state ET-AR configuration). The earlier implementation filtered
  to finite decay times before ranking, which dropped the infinite-decay
  principal root and relabelled the remaining two roots as principal and
  middle, with the fast-root figure silently duplicating the middle one.
  Ranking now follows
  [`root_table()`](https://jonpayneea.github.io/reach.postproc/reference/root_table.md)’s
  own `display_order`, so an infinite principal decay is reported as
  such.

### Changes

- Trigger constructors
  ([`logical_et_trigger()`](https://jonpayneea.github.io/reach.postproc/reference/logical_et_trigger.md),
  [`rainfall_accumulation_trigger()`](https://jonpayneea.github.io/reach.postproc/reference/rainfall_accumulation_trigger.md),
  [`updated_threshold_trigger()`](https://jonpayneea.github.io/reach.postproc/reference/updated_threshold_trigger.md),
  [`cwi_adjusted_rainfall_trigger()`](https://jonpayneea.github.io/reach.postproc/reference/cwi_adjusted_rainfall_trigger.md))
  now build their `data` field as a `data.table`, matching the rest of
  the package, rather than a base `data.frame`.
- [`forecast_et_ar()`](https://jonpayneea.github.io/reach.postproc/reference/forecast_et_ar.md)
  now accumulates its per-step series with
  [`data.table::rbindlist()`](https://rdrr.io/pkg/data.table/man/rbindlist.html)
  instead of [`data.frame()`](https://rdrr.io/r/base/data.frame.html)
  rows joined by `do.call(rbind, ...)`.
- All `R/` files now carry the mandatory governance header block.

### Documentation

- Removed `event-triggered-vignette-error.log` and the orphaned
  `event-triggered-and-time-jumped-ar.knit.md` intermediate left behind
  by a failed vignette render predating the
  [`assess_jump_size()`](https://jonpayneea.github.io/reach.postproc/reference/assess_jump_size.md)
  and TJ-AR conditioning fixes. The vignette needs re-rendering with
  `devtools::build_vignettes()` in an environment with R installed; that
  could not be done from this session (see commit message).
- `*.knit.md` and `*-error.log` are now gitignored so build
  intermediates and failure logs are not committed again.

## reach.postproc 0.8.0

- Added experimental Event Triggered AR, Time Jumped AR and combined
  ET-TJ-AR.
- Added rainfall, updated-threshold and CWI-adjusted trigger
  constructors.
- Added jump-size diagnostics, tests and a detailed advanced-methods
  vignette.

## reach.postproc 0.7.6

- Restored full vignettes and expanded all public function
  documentation.
