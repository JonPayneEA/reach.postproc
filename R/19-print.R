# ============================================================ #
# Tool:         Printed Summaries and Tables
# Description:  What each result shows when printed, and as.data.frame() for
#               the results that hold a table.
# Flode Module: reach.postproc
# Author:       Jonathan Payne
# Created:      2026-12-28
# Tier:         2
# Inputs:       Any object this package makes.
# Outputs:      Text on the console; data frames.
# Dependencies: S7, data.table, stats.
# ============================================================ #

# Handles for generics this package does not own. Methods are registered against these, never
# against print() itself: that would leave an altered copy of print() in the package.
.s7_print <- S7::new_external_generic("base", "print", "x")
.s7_plot <- S7::new_external_generic("base", "plot", "x")
.s7_autoplot <- S7::new_external_generic("ggplot2", "autoplot", "object")
.s7_as_data_frame <- S7::new_external_generic("base", "as.data.frame", "x")

.onLoad <- function(libname, pkgname) S7::methods_register()

# Text helpers -----------------------------------------------------------------

.say <- function(...) cat(sprintf(...), "\n", sep = "")

# Each number to its own significant figures, so a small one does not lengthen the rest.
.num <- function(x, digits = 4L) {
  vapply(x, function(v) format(signif(v, digits), digits = digits), "", USE.NAMES = FALSE)
}

.count <- function(n, one, many = paste0(one, "s")) {
  sprintf("%s %s", format(n, big.mark = ","), if (n == 1) one else many)
}

.values <- function(x, names) paste(names, "=", .num(x, 6L), collapse = ", ")

.model_name <- function(p, q = 0L) {
  if (q) sprintf("ARMA(%d, %d)", p, q) else sprintf("AR(%d)", p)
}

.named_set <- function(x) sprintf("%s, %s", x@label, .model_name(x@order))

.ar_values <- function(x) .values(x@coefficients, paste0("a_", seq_along(x@coefficients)))
.ma_values <- function(b) .values(b, paste0("b_", seq_along(b)))

.duration <- function(minutes) {
  if (minutes < 120) return(sprintf("%s minutes", .num(minutes)))
  sprintf("%s hours", .num(minutes / 60))
}

# The first and last values of a projected error, and its largest in size.
.say_error <- function(series) {
  e <- series$ar_error
  biggest <- which.max(abs(e))
  .say("  Projected error: %s at the first step, %s at the last", .num(e[1L]), .num(e[length(e)]))
  if (length(biggest)) {
    .say("  Largest: %s at %s", .num(e[biggest]), .duration(series$lead_time_minutes[biggest]))
  }
}

.say_fit <- function(weighting, events, rows, residual_se = NULL) {
  .say("  Fitted to %s, %s, weighting \"%s\"%s", .count(events, "event"), .count(rows, "row"),
       weighting,
       if (is.null(residual_se)) "" else paste("; residual standard error", .num(residual_se)))
}

.plain_table <- function(x) as.data.frame(data.table::copy(x))

# Parameter sets ---------------------------------------------------------------

S7::method(.s7_print, ARParameterSet) <- function(x, ...) {
  .say("AR parameter set: %s", .named_set(x))
  .say("  %s (%s signs)", .ar_values(x), x@sign_convention)
  rows <- attr(x, "fit_total_rows")
  if (!is.null(rows)) {
    # The weights are still in this residual standard error, so without them alone is it in the
    # units of the errors.
    weighting <- attr(x, "fit_weighting")
    .say_fit(weighting, attr(x, "fit_n_events"), rows,
             if (identical(weighting, "none")) attr(x, "fit_residual_se"))
  }
  invisible(x)
}

S7::method(.s7_print, ARMAParameterSet) <- function(x, ...) {
  .say("ARMA parameter set: %s, %s", x@label, .model_name(x@ar@order, length(x@ma)))
  .say("  AR: %s (%s signs)", .ar_values(x@ar), x@ar@sign_convention)
  if (length(x@ma)) .say("  MA: %s", .ma_values(x@ma))
  if (length(x@fit)) {
    .say_fit(x@fit$weighting, x@fit$n_events, x@fit$total_rows, x@fit$residual_se)
    if (!isTRUE(x@fit$converged)) .say("  The fit did not converge")
  }
  invisible(x)
}

# Roots and their assessment ---------------------------------------------------

S7::method(.s7_print, CharacteristicRoots) <- function(x, ...) {
  d <- x@table
  .say("Characteristic roots: %s, %s-minute steps", .named_set(x@parameters),
       .num(x@time_step_minutes))
  print(data.frame(
    root = d$display_order, real = .num(d$root_real),
    imaginary = .num(ifelse(d$is_oscillating & d$oscillation_period_steps > 2,
                            d$root_imaginary, 0)),
    modulus = .num(d$root_modulus), decay_h = .num(d$decay_time_hours),
    effective_h = .num(d$effective_decay_time_hours),
    period_h = .num(d$oscillation_period_hours), stability = as.character(d$modal_stability)
  ), row.names = FALSE)
  invisible(x)
}

S7::method(.s7_print, ARAssessment) <- function(x, ...) {
  .say("%s: %s", x@result, .named_set(x@parameters))
  found <- vapply(x@tests$affected_roots, function(r) {
    if (!length(r)) return("")
    sprintf(" (%s %s)", if (length(r) > 1L) "roots" else "root", paste(r, collapse = ", "))
  }, "")
  found[!x@tests$failed] <- ""
  cat(paste0("  ", ifelse(x@tests$failed, "fail  ", "pass  "), x@tests$test, found, "\n"), sep = "")
  invisible(x)
}

S7::method(.s7_as_data_frame, CharacteristicRoots) <- function(x, ...) .plain_table(x@table)

S7::method(.s7_as_data_frame, ARAssessment) <- function(x, ...) .plain_table(x@tests)

# Series -----------------------------------------------------------------------

S7::method(.s7_print, ARForecast) <- function(x, ...) {
  .say("AR forecast: %s", .named_set(x@parameters))
  .say("  %s, to %s ahead", .count(nrow(x@series), "step"), .last_lead(x@series))
  .say_error(x@series)
  invisible(x)
}

S7::method(.s7_as_data_frame, ARForecast) <- function(x, ...) .plain_table(x@series)

S7::method(.s7_print, ARMAResponse) <- function(x, ...) {
  .say("Response to one unit of error: %s, %s, %s", x@parameters@label,
       .model_name(x@parameters@order, length(x@ma_parameters)), .count(nrow(x@series), "step"))
  .say("  AR: %s", .ar_values(x@parameters))
  if (length(x@ma_parameters)) .say("  MA: %s", .ma_values(x@ma_parameters))
  invisible(x)
}

S7::method(.s7_as_data_frame, ARMAResponse) <- function(x, ...) .plain_table(x@series)

S7::method(.s7_print, AlignedForecastSeries) <- function(x, ...) {
  n <- x@diagnostics
  .say("Observed and simulated, aligned: %s", .count(n$aligned_rows, "row"))
  if (nrow(x@series)) {
    .say("  %s", paste(format(range(x@series$date_time), "%Y-%m-%d %H:%M", usetz = TRUE),
                       collapse = " to "))
  }
  .say("  From %s observed and %s simulated; %s observed and %s simulated missing",
       n$observed_rows, n$simulated_rows, n$missing_observed, n$missing_simulated)
  .say("  Time step: %s", if (is.na(n$regular_time_step)) "not checked" else {
    if (n$regular_time_step) "regular" else "NOT regular"
  })
  invisible(x)
}

S7::method(.s7_as_data_frame, AlignedForecastSeries) <- function(x, ...) .plain_table(x@series)

S7::method(.s7_print, ARLeadTimeResult) <- function(x, ...) {
  b <- x@metadata$ma_parameters
  .say("Updated at fixed lead times: %s, %s", x@parameters@label,
       .model_name(x@parameters@order, length(b)))
  if (nrow(x@series)) {
    .say("  %s", paste(format(range(x@series$date_time), "%Y-%m-%d %H:%M", usetz = TRUE),
                       collapse = " to "))
  }
  score <- as.data.frame(score_lead_times(x))
  if (nrow(score)) {
    cat("  Root mean square error:\n")
    print(data.frame(lead_minutes = .num(score$lead_time_minutes), rows = score$n,
                     simulated = .num(score$rmse_simulated), updated = .num(score$rmse_updated)),
          row.names = FALSE)
  } else {
    cat("  No row has observed, simulated and updated values together\n")
  }
  invisible(x)
}

S7::method(.s7_as_data_frame, ARLeadTimeResult) <- function(x, ...) .plain_table(x@series)

.last_lead <- function(series) .duration(series$lead_time_minutes[nrow(series)])

# Event-triggered and time-jumped forecasts ------------------------------------

.trigger_text <- function(x) {
  s <- x$settings
  switch(x$type,
    logical = sprintf("logical series, \"%s\"", s$label),
    rainfall_accumulation = sprintf("rain over %s %s %s", .count(s$window_steps, "step"),
                                    if (s$inclusive) "at or above" else "above",
                                    .num(x$data$threshold[1L])),
    cwi_adjusted_rainfall = sprintf(
      "rain over %s at or above %s when dry, less as the catchment wets",
      .count(s$window_steps, "step"), .num(s$dry_threshold)),
    updated_threshold = sprintf("updated %s at or %s %s", s$quantity, s$direction,
                                .num(s$threshold)),
    x$type
  )
}

#' @export
print.et_ar_trigger <- function(x, ...) {
  .say("ET-AR trigger: %s", .trigger_text(x))
  if (nrow(x$data)) {
    first <- which(x$data$triggered)[1L]
    .say("  %s; %s", .count(nrow(x$data), "step"),
         if (is.na(first)) "never triggered" else sprintf("first triggered at step %d", first))
  } else {
    cat("  Judged step by step in the forecast\n")
  }
  invisible(x)
}

#' @export
as.data.frame.et_ar_trigger <- function(x, ...) .plain_table(x$data)

#' @export
print.et_ar_configuration <- function(x, ...) {
  .say("ET-AR configuration: %s", x$label)
  .say("  Steady: %s", .ar_values(x$steady_parameters))
  .say("  Event:  %s", .ar_values(x$event_parameters))
  .say("  Trigger: %s", .trigger_text(x$trigger))
  invisible(x)
}

#' @export
print.et_ar_forecast <- function(x, ...) {
  jump <- x$tj_initialisation$jump
  .say("%s forecast: %s", if (is.null(jump)) "ET-AR" else "ET-AR and TJ-AR", x$configuration$label)
  .say("  %s, to %s ahead", .count(nrow(x$series), "step"), .last_lead(x$series))
  .say("  Trigger: %s", .trigger_text(x$configuration$trigger))
  if (is.na(x$switch_step)) {
    cat("  Never triggered: steady parameters throughout\n")
  } else {
    .say("  Switched to the event parameters at step %d, %s ahead", x$switch_step,
         .duration(x$series$lead_time_minutes[x$switch_step]))
  }
  if (!is.null(jump)) .say("  Started from errors %s apart", .count(jump, "step"))
  .say_error(x$series)
  invisible(x)
}

#' @export
as.data.frame.et_ar_forecast <- function(x, ...) .plain_table(x$series)

#' @export
print.tj_ar_forecast <- function(x, ...) {
  .say("TJ-AR forecast: %s, jump of %s", .named_set(x$parameters), .count(x$jump, "step"))
  .say("  %s, to %s ahead", .count(nrow(x$series), "step"), .last_lead(x$series))
  .say("  Errors used, newest first: %s", paste(.num(x$selected_inputs$error), collapse = ", "))
  .say_error(x$series)
  invisible(x)
}

#' @export
as.data.frame.tj_ar_forecast <- function(x, ...) .plain_table(x$series)
