# ============================================================ #
# Tool:         Print, plot and table method tests
# Description:  Every result prints a summary, plots two ways and gives its table
# Flode Module: reach.postproc
# Author:       Jonathan Payne
# Created:      2026-12-28
# Tier:         2
# Inputs:       Small made-up data
# Outputs:      testthat expectations
# Dependencies: testthat, ggplot2
# ============================================================ #

time <- as.POSIXct("2024-01-01", tz = "UTC") + 0:9 * 900

# Simulated is always 1 and observed 1.5, so every error is 0.5. With a_1 = 0.5 the update at one
# step is 1.25, an error of 0.25, and at two steps 1.125, an error of 0.375.
half <- function() ar_parameters(0.5, label = "Half")
steady_error <- function() {
  align_forecast_series(data.frame(date_time = time, value = 1.5),
                        data.frame(date_time = time, value = 1), interval_minutes = 15)
}

switching <- function(triggered) {
  et_ar_configuration(half(), ar_parameters(0.25), logical_et_trigger(triggered), label = "Test")
}

shown <- function(x) capture.output(returned <- print(x))

test_that("parameter sets print their coefficients and fit", {
  expect_equal(shown(default_ar_parameters()), c(
    "AR parameter set: 2024 EA default, AR(3)",
    "  a_1 = 1.765, a_2 = -0.72625, a_3 = -0.040656 (Deltares signs)"))
  arma <- arma_parameters(c(1.2, -0.3), 0.4, label = "Example")
  expect_equal(shown(arma), c("ARMA parameter set: Example, ARMA(2, 1)",
                              "  AR: a_1 = 1.2, a_2 = -0.3 (Deltares signs)", "  MA: b_1 = 0.4"))
  set.seed(1)
  events <- lapply(1:3, function(i) as.numeric(stats::arima.sim(list(ar = 0.7), 100)))
  # 100 values give 99 rows for each event at order 1.
  fitted <- function(w) shown(fit_ar_from_events(events, order = 1L, weighting = w))[3]
  # The series are made with innovations of standard deviation 1.
  expect_match(fitted("variance"), paste0("  Fitted to 3 events, 297 rows, weighting \"variance\"; ",
                                          "residual standard error (0\\.9|1\\.[01])"))
  expect_match(shown(fit_arma_from_events(events, 1L, 0L))[3], "3 events, 297 rows")
})

test_that("roots and assessments print a row for each root and test", {
  # Roots at 0.5 and at modulus sqrt(0.5) with an angle of 45 degrees, a period of 8 steps: 2 hours.
  set <- roots_to_parameters(c(0.5, 0.5 + 0.5i, 0.5 - 0.5i))
  out <- shown(roots(set))
  expect_length(out, 5L)
  expect_match(out[1], "AR(3), 15-minute steps", fixed = TRUE)
  expect_match(out[3], "0.7071 .* 2 +Stable$")
  expect_match(out[5], "0.5 +0 +0.5 .* Inf +Stable$")
  growing <- shown(assess(ar_parameters(1.1, label = "Grows")))
  expect_equal(growing, c("Fail: Grows, AR(1)", "  fail  Permitted AR order",
                          "  fail  Exponential growth (root 1)", "  pass  Excessive decay time",
                          "  pass  All roots decay too quickly", "  pass  Unacceptable oscillation"))
})

test_that("forecasts print their length, first, last and largest error", {
  # 0.5, 0.25, 0.125 and 0.0625 at a quarter, a half, three quarters and one hour.
  expect_equal(shown(forecast_ar(half(), initial_errors = 1, steps = 4L)), c(
    "AR forecast: Half, AR(1)", "  4 steps, to 60 minutes ahead",
    "  Projected error: 0.5 at the first step, 0.0625 at the last",
    "  Largest: 0.5 at 15 minutes"))
  expect_equal(shown(response(half(), ma_parameters = 0.4, steps = 8L)), c(
    "Response to one unit of error: Half, ARMA(1, 1), 8 steps", "  AR: a_1 = 0.5",
    "  MA: b_1 = 0.4"))
  jumped <- shown(forecast_tj_ar(half(), c(1, 9), jump = 1L, steps = 4L))
  expect_equal(jumped[1:3], c("TJ-AR forecast: Half, AR(1), jump of 1 step",
                              "  4 steps, to 60 minutes ahead", "  Errors used, newest first: 1"))
})

test_that("aligned series and lead times print their period and scores", {
  expect_equal(shown(steady_error()), c(
    "Observed and simulated, aligned: 10 rows", "  2024-01-01 00:00 UTC to 2024-01-01 02:15 UTC",
    "  From 10 observed and 10 simulated; 0 observed and 0 simulated missing",
    "  Time step: regular"))
  out <- shown(fixed_lead_ar(half(), steady_error(), c(15, 30)))
  expect_equal(out[1], "Updated at fixed lead times: Half, AR(1)")
  # Ten rows, less one and two before the first origin.
  expect_match(out[5], "15 +9 +0.5 +0.25$")
  expect_match(out[6], "30 +8 +0.5 +0.375$")
  none <- shown(fixed_lead_ar(half(), steady_error(), 300))
  expect_equal(none[3], "  No row has observed, simulated and updated values together")
})

test_that("event-triggered objects say when they switch", {
  late <- switching(c(FALSE, TRUE, TRUE))
  expect_equal(shown(late), c("ET-AR configuration: Test", "  Steady: a_1 = 0.5",
                              "  Event:  a_1 = 0.25",
                              "  Trigger: logical series, \"Supplied trigger\""))
  expect_equal(shown(late$trigger)[2], "  3 steps; first triggered at step 2")
  expect_equal(shown(forecast_et_ar(late, 1, rep(1, 3)))[4],
               "  Switched to the event parameters at step 2, 30 minutes ahead")
  expect_equal(shown(forecast_et_ar(switching(rep(FALSE, 3)), 1, rep(1, 3)))[4],
               "  Never triggered: steady parameters throughout")
  both <- shown(forecast_et_tj_ar(late, c(1, 1), jump = 2L, simulated = rep(1, 3)))
  expect_equal(both[c(1, 5)], c("ET-AR and TJ-AR forecast: Test",
                                "  Started from errors 2 steps apart"))
  rain <- rainfall_accumulation_trigger(c(0, 1, 2, 3, 0), 3L, 5)
  expect_equal(shown(rain), c("ET-AR trigger: rain over 3 steps at or above 5",
                              "  5 steps; first triggered at step 4"))
  expect_match(shown(cwi_adjusted_rainfall_trigger(c(0, 1), 145, 8, 3L))[1], "above 8 when dry")
  expect_equal(shown(updated_threshold_trigger(1.2, "below", quantity = "level")), c(
    "ET-AR trigger: updated level at or below 1.2", "  Judged step by step in the forecast"))
})

results <- function() {
  list(roots = roots(default_ar_parameters()),
       forecast = forecast_ar(half(), initial_errors = 1, steps = 4L),
       leads = fixed_lead_ar(half(), steady_error(), c(15, 30)),
       jumped = forecast_tj_ar(half(), 1, steps = 4L),
       switched = forecast_et_ar(switching(c(FALSE, TRUE, TRUE)), 1, rep(1, 3)),
       dated = forecast_et_ar(switching(rep(FALSE, 3)), 1, rep(1, 3), time = time[1:3]))
}

test_that("roots and forecasts draw both ways and leave the device as it was", {
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off())
  before <- graphics::par(c("mar", "mfrow", "omi", "las"))
  for (x in results()) {
    expect_identical(plot(x), x)
    expect_equal(graphics::par(c("mar", "mfrow", "omi", "las")), before)
    expect_s3_class(ggplot2::autoplot(x), "ggplot")
    expect_no_error(ggplot2::ggplot_build(ggplot2::autoplot(x)))
  }
  r <- results()
  expect_no_error(plot(r$roots, root_definition = "lag", show_labels = FALSE))
  expect_no_error(plot(r$leads, thresholds = data.frame(value = 1.2)))
})

test_that("the time after the switch is shaded, from the step it happens", {
  p <- ggplot2::autoplot(results()$switched)
  band <- ggplot2::layer_data(p, 1)
  # Step 2 of 3 at 15 minutes: from half an hour to three quarters.
  expect_equal(c(band$xmin, band$xmax), c(0.5, 0.75))
  expect_equal(ggplot2::autoplot(results()$dated)$labels$subtitle,
               "Never triggered: steady parameters throughout")
})

test_that("a result that holds a table gives a copy of it", {
  r <- results()
  for (x in c(r, list(steady_error(), assess(half()), response(half(), steps = 4L),
                      switching(TRUE)$trigger))) {
    d <- as.data.frame(x)
    expect_identical(class(d), "data.frame")
    expect_gt(nrow(d), 0)
  }
  expect_equal(as.data.frame(r$forecast)$ar_error, c(0.5, 0.25, 0.125, 0.0625))
  d <- as.data.frame(r$switched)
  data.table::set(d, j = "updated", value = 0)
  # 1 plus errors of 0.5, 0.125 and 0.03125.
  expect_equal(r$switched$series$updated, c(1.5, 1.125, 1.03125))
})

test_that("lead times are drawn over the period every lead covers, unless told otherwise", {
  # An AR(1) needs one earlier error, so the updates start one and two steps in: at rows 2 and 3.
  leads <- results()$leads
  start <- function(...) as.numeric(min(ggplot2::layer_data(plot_lead_times(leads, ...), 1)$x))
  expect_equal(start(), as.numeric(time[3]))
  expect_equal(start(common_period_only = FALSE), as.numeric(time[1]))
  one <- ggplot2::autoplot(leads, common_period_only = FALSE)
  expect_equal(as.numeric(min(ggplot2::layer_data(one, 1)$x)), as.numeric(time[1]))
  # Twenty steps ahead has no update in ten rows.
  none <- fixed_lead_ar(half(), steady_error(), c(15, 300))
  expect_warning(plot_lead_times(none), "no time when every lead has an update")
})

test_that("autoplot is imported, which S7 before 1.0 needs to install the package", {
  # S7 0.2 looks the generic up from inside this package; without the import, installing stops.
  expect_true(exists("autoplot", envir = parent.env(asNamespace("reach.postproc")), inherits = FALSE))
})
