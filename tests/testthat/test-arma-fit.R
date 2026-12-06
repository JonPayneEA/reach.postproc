# ============================================================ #
# Tool:         test-arma-fit
# Description:  ARMA sets: building one, the MA invertibility check, the
#               innovations, the fixed lead-time corrections and the
#               event-pooled fit. Expected values come from hand
#               calculations stated in each test, or from the true
#               coefficients of a simulated process.
# Flode Module: reach.hydro (candidate; not yet promoted)
# Author:       Jonathan Payne, jonathan.payne@example.org
# Created:      2026-12-06
# Tier:         2
# Inputs:       None
# Outputs:      None
# Dependencies: testthat
# ============================================================ #

# An ARMA(1,1) process, e_t = a e_{t-1} + r_t + b r_{t-1}, after a burn-in.
simulate_arma_event <- function(n, a, b, sd = 1, burn_in = 50) {
  r <- stats::rnorm(n + burn_in, sd = sd)
  e <- numeric(n + burn_in)
  for (t in 2:length(e)) e[t] <- a * e[t - 1] + r[t] + b * r[t - 1]
  e[-seq_len(burn_in)]
}

flows <- function(observed, simulated = 0) {
  data.frame(date_time = seq(as.POSIXct("2024-01-01", tz = "UTC"), by = 900,
                             length.out = length(observed)),
             observed = observed, simulated = simulated)
}

test_that("arma_parameters() names the MA coefficients and drops trailing zeros", {
  set <- arma_parameters(c(0.8, -0.1), c(0.3, 0.1, 0))
  expect_true(S7::S7_inherits(set, ARMAParameterSet))
  expect_identical(set@ma, c(b_1 = 0.3, b_2 = 0.1))
  expect_identical(unname(set@ar@coefficients), c(0.8, -0.1))
  expect_identical(arma_parameters(0.5)@ma, stats::setNames(numeric(), character()))
})

test_that("ma_invertibility() finds the MA zeros", {
  # MA(1), b = 0.5: z + 0.5 = 0, so the zero is -0.5, inside the unit circle.
  x <- ma_invertibility(0.5)
  expect_true(x$invertible)
  expect_equal(x$zeros$zero_real, -0.5)
  # b = 1.5: the zero is -1.5, outside.
  expect_false(ma_invertibility(1.5)$invertible)
  # MA(2), b = (-1, 0.21): z^2 - z + 0.21 = (z - 0.3)(z - 0.7).
  x <- ma_invertibility(c(-1, 0.21))
  expect_equal(sort(x$zeros$zero_real), c(0.3, 0.7))
  expect_equal(x$zeros$zero_imaginary, c(0, 0), tolerance = 1e-12)
  expect_true(x$invertible)
  # On the unit circle is not inside it: b = 1 has its zero at -1.
  expect_false(ma_invertibility(1)$invertible)
  # No MA part: nothing to invert.
  expect_true(ma_invertibility(numeric())$invertible)
  expect_identical(nrow(ma_invertibility(numeric())$zeros), 0L)
  # An ARMAParameterSet's own MA part.
  expect_false(ma_invertibility(arma_parameters(0.5, 2))$invertible)
})

test_that("arma_innovations() recovers the innovations, restarting after a gap", {
  set <- arma_parameters(0.5, 0.4)
  # r_1 has no e_0, so none. r_2 = 2 - 0.5 * 1 - 0.4 * 0 = 1.5;
  # r_3 = 3 - 0.5 * 2 - 0.4 * 1.5 = 1.4.
  expect_equal(arma_innovations(c(1, 2, 3), set), c(NA, 1.5, 1.4))
  # After a gap the next stretch starts afresh: 5, 6 gives none, then
  # 6 - 0.5 * 5 - 0 = 3.5.
  expect_equal(arma_innovations(c(1, 2, NA, 5, 6), set), c(NA, 1.5, NA, NA, 3.5))
  # The MA coefficients may come apart from an AR set.
  expect_equal(arma_innovations(c(1, 2, 3), ar_parameters(0.5), ma_parameters = 0.4),
               c(NA, 1.5, 1.4))
  expect_error(arma_innovations(c(1, 2, 3), set, ma_parameters = 0.4), "not both")
})

test_that("fixed_lead_arma() corrects from the errors and innovations at the origin", {
  set <- arma_parameters(0.5, 0.4)
  x <- fixed_lead_arma(set, flows(c(1, 2, 3, 4)), lead_times_minutes = c(15, 30))
  s <- x@series
  # One step ahead: 0.5 e_{t-1} + 0.4 r_{t-1}. Row 3: 0.5 * 2 + 0.4 * 1.5 = 1.6;
  # row 4: 0.5 * 3 + 0.4 * 1.4 = 2.06. Rows 1 and 2 lack an innovation.
  expect_equal(s$ar_error[s$lead_time_minutes == 15], c(NA, NA, 1.6, 2.06))
  # Two steps ahead the next innovation is zero, so 0.5 * (0.5 e + 0.4 r) =
  # 0.25 e + 0.2 r. Row 4, from row 2: 0.25 * 2 + 0.2 * 1.5 = 0.8.
  expect_equal(s$ar_error[s$lead_time_minutes == 30], c(NA, NA, NA, 0.8))
  expect_identical(x@metadata$ma_parameters, 0.4)
  # The lower limit holds the updated flow up.
  y <- fixed_lead_arma(arma_parameters(0.5, 0.4), flows(c(1, 2, 3, 4), simulated = 10),
                       lead_times_minutes = 15, lower_limit = 10)@series
  expect_true(all(y$updated[3:4] == 10))
})

test_that("with no MA part, fixed_lead_arma() gives fixed_lead_ar()'s corrections", {
  set.seed(4)
  d <- flows(cumsum(stats::rnorm(40)), stats::rnorm(40, sd = 0.1))
  d$observed[17] <- NA
  ar <- default_ar_parameters()
  theirs <- fixed_lead_ar(ar, d, lead_times_minutes = c(15, 60, 120))@series
  ours <- fixed_lead_arma(ar, d, lead_times_minutes = c(15, 60, 120))@series
  expect_equal(ours$ar_error, theirs$ar_error)
  expect_equal(ours$updated, theirs$updated)
})

test_that("fixed_lead_arma() checks its lead times and data", {
  set <- arma_parameters(0.5, 0.4)
  expect_error(fixed_lead_arma(set, flows(1:4), lead_times_minutes = 20), "timestep multiples")
  expect_error(fixed_lead_arma(set, data.frame(x = 1)), "date_time, observed and simulated")
  expect_error(fixed_lead_arma(1, flows(1:4)), "ARMAParameterSet or an ARParameterSet")
})

test_that("with no MA part, the fit is fit_ar_from_events()'s least squares", {
  set.seed(5)
  events <- replicate(8, simulate_arma_event(60, 0.7, 0), simplify = FALSE)
  for (w in c("variance", "equal_event", "none")) {
    arma <- fit_arma_from_events(events, ar_order = 2, ma_order = 0, weighting = w)
    ar <- fit_ar_from_events(events, order = 2, weighting = w)
    expect_equal(unname(arma@ar@coefficients), unname(ar@coefficients), info = w)
    expect_length(arma@ma, 0)
  }
})

test_that("fit_arma_from_events() recovers an ARMA(1,1) process", {
  set.seed(1)
  # The true process: a = 0.8, b = 0.4. Thirty events of 200 steps.
  events <- replicate(30, simulate_arma_event(200, 0.8, 0.4), simplify = FALSE)
  fit <- fit_arma_from_events(events, ar_order = 1, ma_order = 1)
  expect_equal(unname(fit@ar@coefficients), 0.8, tolerance = 0.05)
  expect_equal(unname(fit@ma), 0.4, tolerance = 0.1)
  expect_true(fit@fit$converged)
  expect_identical(fit@fit$n_events, 30L)
  expect_identical(fit@fit$total_rows, 30L * 199L)
  expect_equal(sum(fit@fit$per_event$weight_share), 1)
  expect_true(ma_invertibility(fit)$invertible)
  # The fitted set's innovations are smaller than the AR(1) part's alone.
  e <- events[[1]]
  arma_ss <- sum(arma_innovations(e, fit)^2, na.rm = TRUE)
  ar_ss <- sum(arma_innovations(e, fit@ar)^2, na.rm = TRUE)
  expect_lt(arma_ss, ar_ss)
})

test_that("fit_arma_from_events() checks its events and orders", {
  events <- list(a = stats::rnorm(40), b = stats::rnorm(40))
  expect_error(fit_arma_from_events(1:10), "non-empty list")
  expect_error(fit_arma_from_events(events, ar_order = 0), "ar_order")
  expect_error(fit_arma_from_events(events, ma_order = -1), "ma_order")
  expect_error(fit_arma_from_events(list(a = stats::rnorm(40), short = 1:2), ar_order = 3),
               "Too short or invalid: short")
  # 2 events of 40 steps give 2 * 37 = 74 rows at ar_order 3; ARMA(3,6) needs 90.
  expect_error(fit_arma_from_events(events, ar_order = 3, ma_order = 6), "Only 74 rows")
  expect_error(fit_arma_from_events(list(a = stats::rnorm(40), flat = rep(1, 40)),
                                    ar_order = 1, ma_order = 1), "zero variance")
})
