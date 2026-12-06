test_that("TJ-AR jump one equals normal AR", {
 p <- default_ar_parameters(); history <- c(.2,.15,.1,rep(0,10))
 tj <- forecast_tj_ar(p,history,jump=1L,steps=100)
 direct <- forecast_ar(p,initial_errors=history[1:3],steps=100)
 expect_equal(tj_ar_series(tj)$ar_error,forecast_series(direct)$ar_error,tolerance=1e-9)
})
test_that("TJ selected indices follow jump", {
 tj <- forecast_tj_ar(default_ar_parameters(),seq(.2,.01,length.out=20),jump=5L,steps=10)
 expect_equal(tj$selected_inputs$history_index,c(1L,6L,11L))
})
test_that("combined forecast retains TJ audit information", {
 cfg <- et_ar_configuration(default_et_ar_steady_parameters(),event_ar_parameters(48),logical_et_trigger(rep(FALSE,10)))
 ans <- forecast_et_tj_ar(cfg,seq(.2,.01,length.out=20),5L,rep(1,10))
 expect_equal(ans$tj_initialisation$jump,5L)
 expect_length(ans$tj_initialisation$reconstructed_consecutive_errors,3L)
})
test_that("assess_jump_size ranks roots correctly when the principal root has infinite decay", {
  # Filtering to finite decay values before ranking (an earlier
  # implementation) dropped an infinite principal root and relabelled the
  # remaining two as principal and middle. The fix must keep Inf as the
  # top-ranked, genuine principal root. A decay of Inf gives the root
  # exp(0) = 1 exactly; the middle root decays in 5 steps; the fast root,
  # decay 1/3 and period 2, is -exp(-3).
  unit_root <- ar_parameters_from_timescales(
    decay_times = c(Inf, 5, 1 / 3),
    oscillation_periods = c(Inf, Inf, 2)
  )
  result <- assess_jump_size(unit_root, jump = 5L)
  expect_true(is.infinite(result$principal_decay_steps))
  expect_equal(result$middle_decay_steps, 5)
  expect_equal(result$fast_decay_steps, 1 / 3)
  expect_equal(result$jump_to_middle_ratio, 5 / 5)
})

test_that("the published steady ET-AR set has a long but finite principal decay", {
  # The published coefficients are rounded: they sum to
  # 1.765 - 0.7244342 - 0.04056586 = 0.99999994, not 1. For
  # P(z) = z^3 - a_1 z^2 - a_2 z - a_3, P(1) = 6e-8 and
  # P'(1) = 3 - 2 * 1.765 + 0.7244342 = 0.1944342, so the principal root is
  # 1 - 6e-8 / 0.1944342 to first order, and its decay -1 / log(root) is
  # about 0.1944342 / 6e-8 = 3.24e6 steps.
  result <- assess_jump_size(default_et_ar_steady_parameters(), jump = 5L)
  expect_equal(result$principal_decay_steps, 0.1944342 / 6e-8, tolerance = 1e-4)
})

test_that("assess_jump_size reports NA fast decay when fewer than three roots are supplied", {
  two_root <- ar_parameters_from_timescales(
    decay_times = c(48, 5),
    oscillation_periods = c(Inf, Inf)
  )
  result <- assess_jump_size(two_root, jump = 2L)
  expect_true(is.finite(result$principal_decay_steps))
  expect_true(is.finite(result$middle_decay_steps))
  expect_true(is.na(result$fast_decay_steps))
})

test_that("jump sensitivity omits a jump the history is too short for", {
  # Jump 25 at order 3 needs 1 + 2 * 25 = 51 values; the history has 40.
  history <- seq(0.25, 0.08, length.out = 40)
  w <- NULL
  plot <- withCallingHandlers(
    plot_jump_sensitivity(
      parameters = default_ar_parameters(),
      error_history = history,
      jumps = c(1L, 5L, 25L),
      steps = 24L
    ),
    warning = function(condition) {
      w <<- conditionMessage(condition)
      invokeRestart("muffleWarning")
    }
  )
  expect_match(w, "omitted.*could not be computed: 25")
  expect_s3_class(plot, "ggplot")
  failures <- attr(plot, "failed_jumps")
  expect_identical(failures$jump, 25L)
  expect_match(failures$error, "at least 51 complete values")
})

test_that("jump sensitivity omits a jump whose modal weights cannot be scaled", {
  # The fast root of default_ar_parameters() has modulus about 0.0498.
  # Jump 150 at order 3 reaches back 1 + 2 * 150 = 301 steps, and
  # 0.0498^-301 is about 10^392, beyond double precision.
  history <- seq(0.25, 0.08, length.out = 400)
  plot <- suppressWarnings(plot_jump_sensitivity(
    default_ar_parameters(), history, jumps = c(1L, 150L), steps = 24L
  ))
  failures <- attr(plot, "failed_jumps")
  expect_identical(failures$jump, 150L)
  expect_match(failures$error, "cannot be scaled")
})
