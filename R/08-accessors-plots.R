# ============================================================ #
# Tool:         Result Accessors and Diagnostic Plots
# Description:  Extract tabular data from package result objects without
#               exposing their S7 property layout, and produce the root,
#               forecast and lead-time ggplot2 diagnostic plots.
# Flode Module: reach.hydro (pre-promotion; standalone package)
# Author:       Jonathan Payne, jonathan.payne@example.org
# Created:      2026-09-24
# Modified:     2026-10-02 - JP: added mandatory governance header block;
#               gave lead_time_series() a runnable example.
#               2026-12-28 - JP: drew the charts in the reach.viz style.
# Tier:         2
# Inputs:       Package result objects (CharacteristicRoots, ARForecast,
#               ARLeadTimeResult, etc.).
# Outputs:      Copied data.table extracts and ggplot objects.
# Dependencies: data.table, ggplot2, reach.viz.
# ============================================================ #

#' Root table
#'
#' Extract the tabular data from a structured package result without exposing
#' callers to its internal S7 property layout.
#'
#' @param x a characteristic-root result from `roots()` or an assessment result from `assess()`.
#'
#' @returns a copied `data.table` containing modal roots, reciprocal roots, decay times, periods and stability classifications. The returned table is a copy and may be modified safely.
#'
#' @examples
#' root_table(roots(default_ar_parameters()))
#' @export
root_table<-function(x){if(S7::S7_inherits(x,ARAssessment))x<-x@roots;data.table::copy(x@table)}
#' Assessment table
#'
#' Extract the tabular data from a structured package result without exposing
#' callers to its internal S7 property layout.
#'
#' @param x an assessment result returned by `assess()`.
#'
#' @returns a copied `data.table` containing each criterion, pass or fail status and affected roots. The returned table is a copy and may be modified safely.
#'
#' @examples
#' assessment_table(assess(default_ar_parameters()))
#' @export
assessment_table<-function(x)data.table::copy(x@tests)
#' Forecast series
#'
#' Extract the tabular data from a structured package result without exposing
#' callers to its internal S7 property layout.
#'
#' @param x an AR forecast result returned by `forecast_ar()`.
#'
#' @returns a copied `data.table` containing forecast step, lead time and projected error. The returned table is a copy and may be modified safely.
#'
#' @examples
#' forecast_series(forecast_ar(default_ar_parameters(), initial_errors = c(0.15, 0.12, 0.10), steps = 4L))
#' @export
forecast_series<-function(x)data.table::copy(x@series)
#' Aligned series
#'
#' Extract the tabular data from a structured package result without exposing
#' callers to its internal S7 property layout.
#'
#' @param x an aligned-series result returned by `align_forecast_series()`.
#'
#' @returns a copied `data.table` containing timestamps, observations, simulations and errors. The returned table is a copy and may be modified safely.
#'
#' @examples
#' aligned_series(align_forecast_series(data.frame(date_time = as.POSIXct('2024-01-01', tz='UTC'), value = 1), data.frame(date_time = as.POSIXct('2024-01-01', tz='UTC'), value = 0.9)))
#' @export
aligned_series<-function(x)data.table::copy(x@series)
#' Alignment diagnostics
#'
#' Extract the tabular data from a structured package result without exposing
#' callers to its internal S7 property layout.
#'
#' @param x an aligned-series result returned by `align_forecast_series()`.
#'
#' @returns a copied one-row diagnostic table reporting matched rows, missing values, duplicates and timestep checks. The returned table is a copy and may be modified safely.
#'
#' @examples
#' alignment_diagnostics(align_forecast_series(data.frame(date_time = as.POSIXct('2024-01-01', tz='UTC'), value = 1), data.frame(date_time = as.POSIXct('2024-01-01', tz='UTC'), value = 0.9)))
#' @export
alignment_diagnostics<-function(x)data.table::copy(x@diagnostics)
#' Lead time series
#'
#' Extract the tabular data from a structured package result without exposing
#' callers to its internal S7 property layout.
#'
#' @param x a fixed lead-time result returned by `fixed_lead_ar()`.
#'
#' @returns a copied long `data.table` containing observations, simulations, projected errors and updates by lead. The returned table is a copy and may be modified safely.
#'
#' @examples
#' time <- as.POSIXct("2024-01-01", tz = "UTC") + 0:80 * 900
#' simulation <- 0.8 + sin(0:80 / 12)
#' observation <- simulation + 0.1
#' aligned <- align_forecast_series(
#'   data.frame(date_time = time, value = observation),
#'   data.frame(date_time = time, value = simulation),
#'   interval_minutes = 15
#' )
#' result <- fixed_lead_ar(
#'   default_ar_parameters(), aligned,
#'   lead_times_minutes = c(30, 60), time_step_minutes = 15
#' )
#' head(lead_time_series(result))
#' @export
lead_time_series<-function(x)data.table::copy(x@series)
S7::method(plot_ar, CharacteristicRoots) <- function(x, ..., root_definition = c("modal", "lag"),
                                                     show_labels = TRUE,
                                                     maximum_plot_limit = NULL) {
  .ggplot_roots(.roots_chart(x, root_definition, maximum_plot_limit), show_labels)
}
S7::method(plot_ar, ARForecast) <- function(x, ...) .draw_gg(.error_spec(x@series))
#' Plot fixed lead-time observations, simulations and updates
#'
#' Create a `ggplot2` time-series comparison for all evaluated lead times.
#'
#' @param x A fixed lead-time result from [fixed_lead_ar()].
#' @param thresholds Optional data frame or `data.table` containing threshold
#'   values and, where supported, display names. Values must use the same units
#'   as the forecast series.
#' @param common_period_only Logical. When `TRUE`, trim the display to the period
#'   where every requested lead has a calculated update. This supports fair
#'   visual comparison across leads. If there is no such period, everything is
#'   drawn, with a warning.
#'
#' @returns A `ggplot` object that can be printed, modified or saved with
#'   `ggplot2::ggsave()`.
#'
#' @examples
#' time <- as.POSIXct("2024-01-01", tz = "UTC") + 0:80 * 900
#' simulation <- 0.8 + sin(0:80 / 12)
#' observation <- simulation + 0.1
#' aligned <- align_forecast_series(
#'   data.frame(date_time = time, value = observation),
#'   data.frame(date_time = time, value = simulation),
#'   interval_minutes = 15
#' )
#' result <- fixed_lead_ar(
#'   default_ar_parameters(), aligned, c(30, 60)
#' )
#' plot_lead_times(result)
#' @export
plot_lead_times <- function(x, thresholds = NULL, common_period_only = TRUE) {
  .draw_gg(.lead_spec(x, thresholds, common_period_only))
}
