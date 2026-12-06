# ============================================================ #
# Tool:         Event-Pooled ARMA Fitting and Fixed Lead-Time Scoring
# Description:  Fit ARMA coefficients from a set of event windows by
#               weighted conditional least squares, check the MA part is
#               invertible, recover the innovations from an error series,
#               and score an ARMA set at fixed lead times.
# Flode Module: reach.hydro (candidate; not yet promoted)
# Author:       Jonathan Payne, jonathan.payne@example.org
# Created:      2026-12-06
# Tier:         2
# Inputs:       A list of event residual vectors; an error series or a
#               data.table of observed and simulated flows; AR and MA
#               coefficients.
# Outputs:      ARMAParameterSet objects, an invertibility table, an
#               innovation series and ARLeadTimeResult objects.
# Dependencies: S7, data.table, stats.
# ============================================================ #

#' An ARMA parameter set
#'
#' An AR parameter set and the moving-average coefficients that go with it,
#' as [fit_arma_from_events()] returns them and [fixed_lead_arma()] takes
#' them. The error follows
#'
#' \deqn{e_t = \sum_{i=1}^{p} a_i e_{t-i} + r_t + \sum_{j=1}^{q} b_j r_{t-j},}
#'
#' with the AR coefficients \eqn{a_i} in the Deltares convention and the MA
#' coefficients \eqn{b_j} added, as [forecast_arma()] evaluates them. The
#' \eqn{r_t} are the innovations: the part of each error the past did not
#' foresee.
#'
#' @param ar An `ARParameterSet`.
#' @param ma Numeric MA coefficients, most recent innovation first, named
#'   `b_1`, `b_2`, and so on.
#' @param label A label for the set.
#' @param fit A list of fitting details; empty when the set was not fitted.
#' @export
ARMAParameterSet <- S7::new_class(
  "ARMAParameterSet",
  properties = list(
    ar = ARParameterSet,
    ma = S7::class_numeric,
    label = S7::class_character,
    fit = S7::class_list
  )
)

#' Build an ARMA parameter set from coefficients
#'
#' @param ar_coefficients AR coefficients, in `sign_convention`.
#' @param ma_coefficients MA coefficients, most recent innovation first, in
#'   the additive form of [ARMAParameterSet]. Trailing zeros are dropped.
#' @param label A label for the set.
#' @param sign_convention The AR coefficients' sign convention, as in
#'   [ar_parameters()]. The MA coefficients are always additive.
#'
#' @returns An [ARMAParameterSet].
#' @examples
#' arma_parameters(c(0.8), c(0.3), label = "ARMA(1,1)")
#' @export
arma_parameters <- function(ar_coefficients, ma_coefficients = numeric(),
                            label = "ARMA parameter set",
                            sign_convention = c("Deltares", "Standard")) {
  sign_convention <- match.arg(sign_convention)
  ar <- ar_parameters(ar_coefficients, label = label, sign_convention = sign_convention)
  if (length(ma_coefficients)) validate_numeric(ma_coefficients, "ma_coefficients")
  q <- detect_ma_order(ma_coefficients)
  ma <- if (q) ma_coefficients[seq_len(q)] else numeric()
  names(ma) <- if (q) paste0("b_", seq_len(q)) else character()
  ARMAParameterSet(ar = ar, ma = ma, label = as.character(label)[1L], fit = list())
}

#' Is an MA part invertible?
#'
#' An ARMA model's innovations can be recovered from its errors only when its
#' MA part is invertible: every zero of
#' \eqn{B(z) = 1 + b_1 z^{-1} + \dots + b_q z^{-q}}, the roots of
#' \eqn{z^q + b_1 z^{q-1} + \dots + b_q}, lies strictly inside the unit
#' circle. A set whose MA part is not invertible feeds back ever larger
#' innovations, so its corrections cannot be trusted.
#'
#' @param ma_parameters Numeric MA coefficients, most recent innovation
#'   first, in the additive form of [ARMAParameterSet]; or an
#'   `ARMAParameterSet`.
#' @param tolerance How far inside the unit circle a zero must lie.
#'
#' @returns A list: `invertible` (`TRUE` when every zero lies inside the
#'   unit circle, and for an empty MA part) and `zeros`, a `data.table` with
#'   one row a zero: `zero_number`, `zero_real`, `zero_imaginary` and
#'   `modulus`.
#' @examples
#' ma_invertibility(0.5)$invertible   # the zero is -0.5
#' ma_invertibility(1.5)$invertible   # the zero is -1.5
#' @export
ma_invertibility <- function(ma_parameters, tolerance = sqrt(.Machine$double.eps)) {
  if (S7::S7_inherits(ma_parameters, ARMAParameterSet)) ma_parameters <- ma_parameters@ma
  q <- detect_ma_order(ma_parameters)
  if (!q) {
    return(list(invertible = TRUE,
                zeros = data.table::data.table(zero_number = integer(), zero_real = numeric(),
                                               zero_imaginary = numeric(), modulus = numeric())))
  }
  b <- as.numeric(ma_parameters[seq_len(q)])
  # polyroot() takes ascending powers: b_q + b_{q-1} z + ... + b_1 z^{q-1} + z^q.
  z <- polyroot(c(rev(b), 1))
  zeros <- data.table::data.table(zero_number = seq_along(z), zero_real = Re(z),
                                  zero_imaginary = Im(z), modulus = Mod(z))
  list(invertible = all(zeros$modulus < 1 - tolerance), zeros = zeros)
}

# The AR and MA coefficients of a set, from an ARMAParameterSet or an
# ARParameterSet with MA coefficients given apart.
arma_parts <- function(parameters, ma_parameters = NULL) {
  if (S7::S7_inherits(parameters, ARMAParameterSet)) {
    if (!is.null(ma_parameters)) {
      stop_bad_argument("Give MA coefficients in the ARMAParameterSet or apart, not both.")
    }
    return(list(a = unname(parameters@ar@coefficients), b = unname(parameters@ma),
                ar = parameters@ar))
  }
  if (!S7::S7_inherits(parameters, ARParameterSet)) {
    stop_bad_argument("`parameters` must be an ARMAParameterSet or an ARParameterSet.")
  }
  ma <- if (is.null(ma_parameters)) numeric() else ma_parameters
  if (length(ma)) validate_numeric(ma, "ma_parameters")
  q <- detect_ma_order(ma)
  list(a = unname(parameters@coefficients), b = if (q) unname(ma[seq_len(q)]) else numeric(),
       ar = parameters)
}

# The innovations of one complete stretch of errors: r_t for t > p, from
# y_t = e_t - sum(a_i e_{t-i}) and r_t = y_t - sum(b_j r_{t-j}), with the
# innovations before the stretch taken as zero. NA for the first p steps.
stretch_innovations <- function(e, a, b) {
  p <- length(a)
  n <- length(e)
  out <- rep(NA_real_, n)
  if (n <= p) return(out)
  rows <- (p + 1L):n
  y <- e[rows]
  for (i in seq_len(p)) y <- y - a[i] * e[rows - i]
  out[rows] <- if (length(b)) as.numeric(stats::filter(y, -b, method = "recursive")) else y
  out
}

#' Recover the innovations from an error series
#'
#' Runs an ARMA set backwards over an error series to give the innovations
#' \eqn{r_t}: the part of each error the set did not foresee from the errors
#' and innovations before it. Each unbroken stretch of errors starts afresh,
#' with the innovations before it taken as zero, so the first `p` steps of a
#' stretch (`p` the AR order) have none.
#'
#' @param errors Numeric error series, observed minus simulated, oldest
#'   first; `NA` marks a gap.
#' @param parameters An [ARMAParameterSet], or an `ARParameterSet` with
#'   `ma_parameters`.
#' @param ma_parameters MA coefficients when `parameters` is an
#'   `ARParameterSet`.
#'
#' @returns A numeric vector of innovations, as long as `errors`.
#' @examples
#' set <- arma_parameters(0.5, 0.4)
#' arma_innovations(c(1, 2, 3), set)   # NA, 1.5, 1.4
#' @export
arma_innovations <- function(errors, parameters, ma_parameters = NULL) {
  if (!is.numeric(errors)) stop_bad_argument("`errors` must be numeric.")
  parts <- arma_parts(parameters, ma_parameters)
  out <- rep(NA_real_, length(errors))
  known <- is.finite(errors)
  if (!any(known)) return(out)
  runs <- rle(known)
  ends <- cumsum(runs$lengths)
  starts <- ends - runs$lengths + 1L
  for (k in which(runs$values)) {
    idx <- starts[k]:ends[k]
    out[idx] <- stretch_innovations(errors[idx], parts$a, parts$b)
  }
  out
}

# The weights a lead-L forecast puts on the last p errors and the last q
# innovations, newest first: the forecast from each unit state in turn, with
# no innovation after the origin.
arma_lead_weights <- function(a, b, lead) {
  p <- length(a)
  q <- length(b)
  forecast <- function(e, r) {
    value <- 0
    for (step in seq_len(lead)) {
      value <- sum(a * e) + if (q) sum(b * r) else 0
      e <- c(value, e[-p])[seq_len(p)]
      if (q) r <- c(0, r[-q])[seq_len(q)]
    }
    value
  }
  list(
    errors = vapply(seq_len(p), function(k) forecast(replace(numeric(p), k, 1), numeric(q)),
                    numeric(1)),
    innovations = vapply(seq_len(q), function(j) forecast(numeric(p), replace(numeric(q), j, 1)),
                         numeric(1))
  )
}

# x shifted down by k rows, NA filling the top.
shift_down <- function(x, k) {
  n <- length(x)
  if (k >= n) return(rep(NA_real_, n))
  c(rep(NA_real_, k), x[seq_len(n - k)])
}

#' Score an ARMA set at fixed lead times
#'
#' The ARMA counterpart of [fixed_lead_ar()]: at each row, the correction a
#' forecast made `lead` steps earlier would have applied, from the errors and
#' the innovations known at that origin and no innovation after it. With no
#' MA part it gives the same corrections as [fixed_lead_ar()].
#'
#' The correction is linear in the errors and innovations it starts from, so
#' it is worked out for the whole series at once from the weights a forecast
#' puts on each of them, rather than by forecasting from each origin in turn.
#' A row has no correction when any error or innovation it needs is missing:
#' the innovations restart after each gap (see [arma_innovations()]).
#'
#' @inheritParams fixed_lead_ar
#' @param parameters An [ARMAParameterSet], or an `ARParameterSet` with
#'   `ma_parameters`.
#' @param ma_parameters MA coefficients when `parameters` is an
#'   `ARParameterSet`.
#'
#' @returns An `ARLeadTimeResult`, as [fixed_lead_ar()] gives, whose
#'   `parameters` is the AR part; the MA coefficients are in its `metadata`
#'   as `ma_parameters`. Score it with [score_lead_times()].
#' @examples
#' data <- data.frame(
#'   date_time = seq(as.POSIXct("2024-01-01", tz = "UTC"), by = 900, length.out = 6),
#'   observed = c(1, 2, 3, 4, 5, 6),
#'   simulated = 0
#' )
#' x <- fixed_lead_arma(arma_parameters(0.5, 0.4), data, lead_times_minutes = 15)
#' score_lead_times(x)
#' @export
fixed_lead_arma <- function(parameters, data, lead_times_minutes = c(30, 60, 90),
                            time_step_minutes = 15, ma_parameters = NULL, lower_limit = NULL,
                            metadata = list()) {
  parts <- arma_parts(parameters, ma_parameters)
  d <- if (S7::S7_inherits(data, AlignedForecastSeries)) data.table::copy(data@series) else {
    as_dt_copy(data)
  }
  if (!all(c("date_time", "observed", "simulated") %in% names(d))) {
    stop_bad_argument("`data` must contain date_time, observed and simulated columns.")
  }
  if (!length(lead_times_minutes) || any(lead_times_minutes <= 0) ||
      any(lead_times_minutes %% time_step_minutes != 0)) {
    stop_bad_argument("Lead times must be positive timestep multiples.")
  }
  errors <- d$observed - d$simulated
  innovations <- if (length(parts$b)) arma_innovations(errors, parts$ar, parts$b) else NULL
  result <- data.table::rbindlist(lapply(lead_times_minutes, function(minutes) {
    lead <- as.integer(round(minutes / time_step_minutes))
    w <- arma_lead_weights(parts$a, parts$b, lead)
    correction <- numeric(nrow(d))
    for (k in seq_along(w$errors)) {
      correction <- correction + w$errors[k] * shift_down(errors, lead + k - 1L)
    }
    for (j in seq_along(w$innovations)) {
      correction <- correction + w$innovations[j] * shift_down(innovations, lead + j - 1L)
    }
    u <- d$simulated + correction
    v <- if (is.null(lower_limit)) u else pmax(u, lower_limit)
    data.table::data.table(date_time = d$date_time, lead_time_minutes = minutes,
                           observed = d$observed, simulated = d$simulated,
                           ar_error = correction, updated_unconstrained = u, updated = v,
                           calculation_method = "arma_weights")
  }))
  ARLeadTimeResult(parameters = parts$ar, series = result,
                   lead_times_minutes = as.numeric(lead_times_minutes),
                   time_step_minutes = as.numeric(time_step_minutes),
                   metadata = c(metadata, list(ma_parameters = parts$b)))
}

#' Fit an ARMA set from event windows
#'
#' The ARMA counterpart of [fit_ar_from_events()]: AR and MA coefficients
#' fitted together from the residuals of a set of events, each event its own
#' series so no step is ever related to one in another event.
#'
#' @section Method:
#' Weighted conditional least squares. For given coefficients, each event's
#' innovations are recovered as in [arma_innovations()], starting afresh with
#' the innovations before the event taken as zero, and the fit minimises the
#' weighted sum of their squares over all events. The weights are those of
#' [fit_ar_from_events()]. The search starts from the Hannan-Rissanen
#' estimate: a long AR model fitted to the events gives first innovations,
#' and a regression on the lagged errors and those innovations gives the
#' first coefficients. With `ma_order = 0` the fit is the least-squares fit
#' of [fit_ar_from_events()].
#'
#' The fit is not constrained. Check the result: [assess()] on its AR part
#' and [ma_invertibility()] on its MA part. The fit warns when its MA part is
#' not invertible.
#'
#' @inheritParams fit_ar_from_events
#' @param ar_order AR order, 1 or more.
#' @param ma_order MA order, 0 or more.
#'
#' @returns An [ARMAParameterSet]. Its `fit` holds `weighting`, `total_rows`,
#'   `n_events`, `residual_se`, `converged`, `start` (the Hannan-Rissanen
#'   coefficients) and `per_event`.
#' @examples
#' set.seed(1)
#' events <- replicate(10, {
#'   r <- rnorm(80)
#'   as.numeric(stats::filter(r + 0.4 * c(0, r[-80]), 0.8, method = "recursive"))
#' }, simplify = FALSE)
#' fit <- fit_arma_from_events(events, ar_order = 1, ma_order = 1)
#' fit@ar@coefficients
#' fit@ma
#' @export
fit_arma_from_events <- function(events, ar_order = 3L, ma_order = 1L,
                                 weighting = c("variance", "equal_event", "none"),
                                 label = "Event-pooled ARMA fit",
                                 minimum_rows_per_parameter = 10) {
  weighting <- match.arg(weighting)
  if (!is.list(events) || !length(events)) {
    stop_bad_argument(
      "`events` must be a non-empty list of numeric residual vectors, one per event.")
  }
  p <- validate_whole(ar_order, "ar_order", 1L)
  q <- validate_whole(ma_order, "ma_order", 0L)
  labels <- names(events)
  if (is.null(labels)) labels <- rep("", length(events))
  labels[labels == ""] <- paste0("event_", which(labels == ""))
  bad <- vapply(events, function(e) !is.numeric(e) || anyNA(e) || length(e) <= p, logical(1))
  if (any(bad)) {
    stop_bad_argument(paste0(
      "Every event must be a complete numeric vector longer than `ar_order`. ",
      "Too short or invalid: ", paste(labels[bad], collapse = ", "), "."))
  }
  n_rows <- vapply(events, function(e) length(e) - p, numeric(1))
  if (sum(n_rows) < (p + q) * minimum_rows_per_parameter) {
    stop_bad_argument(sprintf(paste0(
      "Only %d rows are available across all events, against a minimum of ",
      "(ar_order + ma_order) * minimum_rows_per_parameter = %d."),
      as.integer(sum(n_rows)), as.integer((p + q) * minimum_rows_per_parameter)))
  }
  variance <- vapply(events, stats::var, numeric(1))
  if (weighting == "variance" && any(variance <= 0)) {
    stop_bad_argument(paste0(
      "`weighting = \"variance\"` divides by each event's own variance; an event ",
      "with zero variance cannot be weighted this way. Use weighting = ",
      "\"equal_event\" or \"none\", or leave that event out."))
  }
  weight <- switch(weighting,
                   variance = 1 / (n_rows * variance),
                   equal_event = 1 / n_rows,
                   none = rep(1, length(events)))

  objective <- function(theta) {
    a <- theta[seq_len(p)]
    b <- theta[p + seq_len(q)]
    total <- 0
    for (i in seq_along(events)) {
      r <- stretch_innovations(events[[i]], a, b)
      total <- total + weight[i] * sum(r^2, na.rm = TRUE)
    }
    if (!is.finite(total)) 1e300 else total
  }

  start <- hannan_rissanen_start(events, p, q, weight)
  if (q) {
    search <- stats::optim(start, objective, method = "BFGS",
                           control = list(maxit = 500, reltol = 1e-12))
    theta <- search$par
    converged <- search$convergence == 0
  } else {
    theta <- start
    converged <- TRUE
  }
  a <- theta[seq_len(p)]
  b <- theta[p + seq_len(q)]
  set <- arma_parameters(a, b, label = label)
  residuals <- lapply(events, stretch_innovations, a = a, b = b)
  ss <- sum(vapply(seq_along(events), function(i) weight[i] * sum(residuals[[i]]^2,
                                                                  na.rm = TRUE), numeric(1)))
  total_weight <- n_rows * weight
  set@fit <- list(
    weighting = weighting,
    total_rows = as.integer(sum(n_rows)),
    n_events = length(events),
    residual_se = sqrt(ss / sum(total_weight) * sum(n_rows) / (sum(n_rows) - p - q)),
    converged = converged,
    start = start,
    per_event = data.table::data.table(event = labels,
                                       n_timesteps = vapply(events, length, integer(1)),
                                       n_rows = as.integer(n_rows), variance = variance,
                                       weight_share = total_weight / sum(total_weight)))
  if (q && !ma_invertibility(b)$invertible) {
    warning("The fitted MA part is not invertible: check it with ma_invertibility().",
            call. = FALSE)
  }
  set
}

# The Hannan-Rissanen start: a long AR model fitted to the events gives first
# innovations; a weighted regression on the lagged errors and those
# innovations gives first AR and MA coefficients. With q = 0, the weighted
# least-squares AR fit itself.
hannan_rissanen_start <- function(events, p, q, weight) {
  regress <- function(rows) {
    x <- do.call(rbind, lapply(rows, `[[`, "x"))
    y <- unlist(lapply(rows, `[[`, "y"))
    w <- unlist(lapply(seq_along(rows), function(i) rep(weight[i], length(rows[[i]]$y))))
    stats::lm.wfit(x = x, y = y, w = w)$coefficients
  }
  design <- function(e, from, ks) {
    n <- length(e)
    if (n < from) return(list(x = matrix(numeric(), 0, sum(lengths(ks))), y = numeric()))
    t <- from:n
    x <- do.call(cbind, lapply(ks, function(s) {
      do.call(cbind, lapply(seq_len(s$k), function(j) s$series[t - j]))
    }))
    list(x = matrix(x, nrow = length(t)), y = e[t])
  }
  if (!q) {
    rows <- lapply(events, function(e) design(e, p + 1L, list(list(series = e, k = p))))
    return(unname(regress(rows)))
  }
  shortest <- min(lengths(events))
  m <- max(p + q, min(10L, floor(shortest / 3)))
  long <- lapply(events, function(e) design(e, m + 1L, list(list(series = e, k = m))))
  phi <- unname(regress(long))
  phi[!is.finite(phi)] <- 0
  first <- lapply(events, function(e) {
    r <- rep(NA_real_, length(e))
    if (length(e) > m) {
      t <- (m + 1L):length(e)
      fit <- vapply(t, function(i) sum(phi * e[i - seq_len(m)]), numeric(1))
      r[t] <- e[t] - fit
    }
    r
  })
  from <- m + q + 1L
  rows <- lapply(seq_along(events), function(i) {
    design(events[[i]], from, list(list(series = events[[i]], k = p),
                                   list(series = first[[i]], k = q)))
  })
  if (sum(vapply(rows, function(r) length(r$y), numeric(1))) <= p + q) {
    return(c(hannan_rissanen_start(events, p, 0L, weight), numeric(q)))
  }
  start <- unname(regress(rows))
  start[!is.finite(start)] <- 0
  start
}
