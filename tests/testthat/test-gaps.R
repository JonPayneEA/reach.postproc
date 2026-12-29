# The error grows by 0.1 a step from zero, so the error at step k is (k - 1) / 10.
time <- as.POSIXct("2024-01-01", tz = "UTC") + 900 * 0:59
observed <- data.frame(date_time = time, value = 10 + 0:59 / 10)
simulated <- data.frame(date_time = time, value = 10)
persist <- ar_parameters(1, label = "Persistence")
gap <- function() align_forecast_series(observed[-(21:40), ], simulated)

corrections <- function(x) stats::setNames(x@series$ar_error, format(x@series$date_time, "%H:%M"))

# Guard: lags counted in rows, which gave 1.6 at step 41, an error from step 17, six hours before
test_that("a lead time is as long across a gap as anywhere else", {
  whole <- corrections(fixed_lead_ar(persist, align_forecast_series(observed, simulated), 60))
  # With an AR(1) of 1, the update at step k is the error at step k - 4.
  expect_equal(unname(whole), c(rep(NA, 4), 0:55 / 10))
  for (x in list(fixed_lead_ar(persist, gap(), 60),
                 fixed_lead_arma(arma_parameters(1), gap(), 60))) {
    held <- corrections(x)
    # Steps 41 to 44 need the errors of steps 37 to 40, which are missing.
    expect_equal(unname(held[21:24]), rep(NA_real_, 4))
    expect_equal(held[-(21:24)], whole[-(21:44)])
  }
})

test_that("rows out of order keep their own corrections", {
  d <- aligned_series(align_forecast_series(observed, simulated))
  x <- fixed_lead_ar(persist, d[60:1, ], 60)@series
  expect_equal(x$ar_error, c(55:0 / 10, rep(NA, 4)))
})

test_that("a single forecast is not seeded across a gap, and runs on over one", {
  expect_error(single_origin_ar_update(persist, gap(), time[41]), "a gap")
  # From step 19 with a_1 = 0.5 and the error 1.7 at step 18: step 41 is 23 steps on.
  out <- single_origin_ar_update(ar_parameters(0.5), gap(), time[19])
  expect_equal(nrow(out), 40)
  expect_equal(out$ar_error[19:21], 1.7 * 0.5^c(1, 2, 23))
})

test_that("data that do not step by the timestep are refused", {
  hourly <- align_forecast_series(observed[seq(1, 60, 4), ], simulated)
  expect_error(fixed_lead_ar(persist, hourly, 60), "closest rows are 60 minutes")
  expect_equal(fixed_lead_ar(persist, hourly, 60, time_step_minutes = 60)@series$ar_error[2], 0)
  late <- observed
  late$date_time[30] <- late$date_time[30] + 300
  expect_error(fixed_lead_arma(arma_parameters(1), align_forecast_series(late, late), 60),
               "does not step by 15")
})

test_that("the roots give the recurrence's projection by another route", {
  set.seed(2)
  d <- data.frame(date_time = time, observed = cumsum(stats::rnorm(60)), simulated = 0)
  a <- fixed_lead_ar(default_ar_parameters(), d, c(30, 90))@series
  b <- fixed_lead_ar(default_ar_parameters(), d, c(30, 90), method = "roots")@series
  expect_equal(a$ar_error, b$ar_error)
  expect_false(identical(a$ar_error, b$ar_error))
})

test_that("score_lead_times() returns the metrics asked for", {
  # Errors before 1, -2 and 3; after 0.5, -2 and 1.
  x <- data.frame(lead_time_minutes = 30, observed = 0, simulated = c(1, -2, 3),
                  updated = c(0.5, -2, 1))
  out <- score_lead_times(x, c("maximum_absolute_error", "outperformance_rate"))
  expect_equal(as.data.frame(out),
               data.frame(lead_time_minutes = 30, n = 3L, maximum_absolute_error_simulated = 3,
                          maximum_absolute_error_updated = 2, outperformance_rate = 2 / 3))
  expect_named(score_lead_times(x, "mae"), c("lead_time_minutes", "n", "mae_simulated",
                                             "mae_updated", "improvement_mae"))
  expect_error(score_lead_times(x, "nse"), "must be among")
})

test_that("duplicates that are all missing average to NA", {
  twice <- data.frame(date_time = time[c(1, 1, 2)], value = c(NA, NA, 1))
  out <- aligned_series(align_forecast_series(twice, simulated, duplicate_action = "mean"))
  expect_identical(is.nan(out$observed), c(FALSE, FALSE))
  expect_identical(is.na(out$observed), c(TRUE, FALSE))
})
