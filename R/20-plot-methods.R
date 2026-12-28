# ============================================================ #
# Tool:         Plot Methods
# Description:  plot() and autoplot() for the roots and the forecasts, each
#               pair drawn from one description.
# Flode Module: reach.postproc
# Author:       Jonathan Payne
# Created:      2026-12-28
# Tier:         2
# Inputs:       CharacteristicRoots, ARForecast, ARLeadTimeResult,
#               et_ar_forecast and tj_ar_forecast objects.
# Outputs:      Base R charts and ggplot objects.
# Dependencies: S7, reach.viz, graphics, ggplot2.
# ============================================================ #

#' Plot roots and forecasts
#'
#' `plot()` draws in base R, and `ggplot2::autoplot()` returns the same chart as a ggplot.
#'
#' | Made by | Shows |
#' |---|---|
#' | [roots()] | each root against the unit circle |
#' | [forecast_ar()], [forecast_tj_ar()] | the projected error against lead time |
#' | [forecast_et_ar()], [forecast_et_tj_ar()] | simulated and updated values, with the time after the switch shaded |
#' | [fixed_lead_ar()], [fixed_lead_arma()] | observed, simulated and the update at each lead |
#'
#' The first and last also take the arguments of [plot_ar()] and [plot_lead_times()]:
#' `root_definition`, `show_labels` and `maximum_plot_limit` for roots, and `thresholds` and
#' `common_period_only` for lead times.
#'
#' @param x An object made by one of the functions above.
#' @param object The same, for `autoplot()`.
#' @param ... The arguments above. Otherwise not used.
#' @returns `plot()`: `x`, invisibly. `autoplot()`: a ggplot.
#' @examples
#' plot(roots(default_ar_parameters()))
#' history <- c(0.20, 0.19, 0.23, 0.18, 0.17, 0.16, 0.15, 0.14, 0.13, 0.12, 0.11)
#' forecast <- forecast_tj_ar(default_ar_parameters(), history, jump = 5L, steps = 96L)
#' plot(forecast)
#' ggplot2::autoplot(forecast)
#' @name plot_methods
NULL

# Roots ------------------------------------------------------------------------

# What both root charts draw. reach.viz has no equal-sided axes, so the roots have two renderers
# of their own.
.roots_chart <- function(x, root_definition = c("modal", "lag"), maximum_plot_limit = NULL) {
  modal <- match.arg(root_definition) == "modal"
  d <- x@table
  points <- data.table::data.table(
    plot_real = if (modal) d$root_real else d$lag_root_real,
    plot_imaginary = if (modal) d$root_imaginary else d$lag_root_imaginary,
    stability = if (modal) d$modal_stability else d$lag_stability,
    display_order = d$display_order)
  a <- seq(0, 2 * pi, length.out = 721L)
  limit <- 1.1 * max(1, abs(points$plot_real), abs(points$plot_imaginary))
  list(
    points = points, circle = data.table::data.table(x = cos(a), y = sin(a)),
    limit = min(limit, maximum_plot_limit), title = "Characteristic roots",
    subtitle = if (modal) "EA modal roots: stable region is inside the unit circle" else {
      "Reciprocal lag roots: stable region is outside the unit circle"
    },
    xlab = "Real component", ylab = "Imaginary component")
}

.draw_roots <- function(chart, show_labels = TRUE) {
  old <- graphics::par(c("mar", "mgp", "tcl", "las", "bty", "cex.axis", "cex.lab", "col.axis",
                         "col.lab"))
  on.exit(graphics::par(old), add = TRUE)
  reach.viz::flood_par(mar = c(3.8, 4.4, 4.8, 1))
  limit <- c(-1, 1) * chart$limit
  reach.viz::flood_plot(limit, limit, type = "n", asp = 1, grid = "xy", xlab = chart$xlab,
                        ylab = chart$ylab)
  graphics::polygon(chart$circle$x, chart$circle$y, col = .colour("inside"),
                    border = .colour("guide"))
  graphics::abline(h = 0, v = 0, col = .colour("guide"), lwd = 0.8)
  verdict <- .verdicts()
  p <- chart$points
  k <- match(p$stability, verdict$name)
  graphics::points(p$plot_real, p$plot_imaginary, col = verdict$colour[k], pch = verdict$shape[k],
                   cex = 1.4)
  if (show_labels) {
    graphics::text(p$plot_real, p$plot_imaginary + 0.08 * chart$limit, p$display_order,
                   col = .colour("ink"), cex = 0.85)
  }
  reach.viz::flood_key(verdict$name, col = verdict$colour, pch = verdict$shape,
                       main = chart$title, sub = chart$subtitle)
}

.ggplot_roots <- function(chart, show_labels = TRUE) {
  limit <- chart$limit
  p <- ggplot2::ggplot() +
    ggplot2::geom_polygon(data = chart$circle, ggplot2::aes(x, y, group = 1),
                          fill = .colour("inside"), colour = .colour("guide")) +
    ggplot2::geom_hline(yintercept = 0, colour = .colour("guide"), linewidth = 0.3) +
    ggplot2::geom_vline(xintercept = 0, colour = .colour("guide"), linewidth = 0.3) +
    ggplot2::geom_point(data = chart$points,
                        ggplot2::aes(plot_real, plot_imaginary, colour = stability,
                                     shape = stability),
                        size = 3.5, show.legend = TRUE) +
    .status_scales() +
    ggplot2::coord_fixed(xlim = c(-limit, limit), ylim = c(-limit, limit), expand = FALSE) +
    ggplot2::labs(title = chart$title, subtitle = chart$subtitle, x = chart$xlab,
                  y = chart$ylab) +
    reach.viz::theme_flood(grid = "xy")
  if (show_labels) {
    p <- p + ggplot2::geom_text(data = chart$points,
                                ggplot2::aes(plot_real, plot_imaginary, label = display_order),
                                colour = .colour("ink"), nudge_y = .06 * limit,
                                show.legend = FALSE)
  }
  attr(p, "unit_circle_data") <- chart$circle
  p
}

S7::method(.s7_plot, CharacteristicRoots) <- function(x, ..., root_definition = c("modal", "lag"),
                                                      show_labels = TRUE,
                                                      maximum_plot_limit = NULL) {
  .draw_roots(.roots_chart(x, root_definition, maximum_plot_limit), show_labels)
  invisible(x)
}

S7::method(.s7_autoplot, CharacteristicRoots) <- function(object, ...,
                                                          root_definition = c("modal", "lag"),
                                                          show_labels = TRUE,
                                                          maximum_plot_limit = NULL) {
  .ggplot_roots(.roots_chart(object, root_definition, maximum_plot_limit), show_labels)
}

# Projected error --------------------------------------------------------------

.error_spec <- function(series, title = "Projected error", subtitle = NULL) {
  hours <- series$lead_time_hours
  list(
    series = rbind(
      # Starts with a full stop, so it is drawn but not named in the key.
      .layer(range(hours), c(0, 0), ".zero", .colour("guide"), lwd = 1.25),
      .layer(hours, series$ar_error, ".error", .colour("updated"), lwd = 2)),
    zero = FALSE, title = title, subtitle = subtitle, xlab = "Lead time (hours)",
    ylab = "Projected error")
}

S7::method(.s7_plot, ARForecast) <- function(x, ...) {
  .draw_base(.error_spec(x@series))
  invisible(x)
}

S7::method(.s7_autoplot, ARForecast) <- function(object, ...) .draw_gg(.error_spec(object@series))

.jump_spec <- function(x) {
  .error_spec(x$series, subtitle = sprintf("Started from errors %s apart",
                                           .duration(x$jump * x$time_step_minutes)))
}

#' @rdname plot_methods
#' @export
plot.tj_ar_forecast <- function(x, ...) {
  .draw_base(.jump_spec(x))
  invisible(x)
}

#' @rdname plot_methods
#' @exportS3Method ggplot2::autoplot
autoplot.tj_ar_forecast <- function(object, ...) .draw_gg(.jump_spec(object))

# Event-triggered forecasts ----------------------------------------------------

.event_spec <- function(x) {
  s <- x$series
  # `time` defaults to a count of steps, and then lead time says more.
  dated <- inherits(s$time, c("POSIXct", "Date"))
  at <- if (dated) s$time else s$lead_time_minutes / 60
  after <- if (!is.na(x$switch_step)) {
    data.frame(panel = 1L, xmin = at[x$switch_step], xmax = at[length(at)],
               label = "Event parameters", fill = .colour("inside"))
  }
  list(
    series = rbind(.layer(at, s$simulated, "Simulated", .colour("simulated"), lwd = 1.75),
                   .layer(at, s$updated, "Updated", .colour("updated"), lwd = 1.75)),
    bands = after, zero = FALSE, title = x$configuration$label,
    subtitle = if (is.null(after)) "Never triggered: steady parameters throughout",
    xlab = if (dated) "" else "Lead time (hours)", ylab = "Value")
}

#' @rdname plot_methods
#' @export
plot.et_ar_forecast <- function(x, ...) {
  .draw_base(.event_spec(x))
  invisible(x)
}

#' @rdname plot_methods
#' @exportS3Method ggplot2::autoplot
autoplot.et_ar_forecast <- function(object, ...) .draw_gg(.event_spec(object))

# Fixed lead times -------------------------------------------------------------

.lead_spec <- function(x, thresholds = NULL, common_period_only = TRUE) {
  d <- if (common_period_only) .common_period(x@series) else x@series
  leads <- sort(unique(d$lead_time_minutes))
  style <- .group_style(length(leads))
  first <- d[d$lead_time_minutes == leads[1L], ]
  updates <- lapply(seq_along(leads), function(i) {
    one <- d[d$lead_time_minutes == leads[i], ]
    .layer(one$date_time, one$updated, paste0("t-", leads[i]), style$colour[i], lty = style$lty[i],
           lwd = 1.75)
  })
  measured <- lapply(c("observed", "simulated"), function(k) {
    .layer(first$date_time, first[[k]], k, .colour(k), lty = "solid", lwd = 1.75)
  })
  list(
    series = do.call(rbind, c(measured, updates)),
    hlines = if (!is.null(thresholds)) {
      data.frame(panel = 1L, y = as.data.frame(thresholds)$value, label = "",
                 colour = .colour("threshold"))
    },
    zero = FALSE, xlab = "", ylab = "Value",
    # The shortest lead first in the key.
    legend = c("observed", "simulated", paste0("t-", leads)))
}

# The rows from the first to the last time that every lead has an update.
.common_period <- function(d) {
  leads <- length(unique(d$lead_time_minutes))
  updated <- table(as.numeric(d$date_time[!is.na(d$updated)]))
  covered <- as.numeric(names(updated)[updated == leads])
  if (!length(covered)) {
    warning("There is no time when every lead has an update, so the whole period is drawn.",
            call. = FALSE)
    return(d)
  }
  at <- as.numeric(d$date_time)
  d[at >= min(covered) & at <= max(covered), ]
}

S7::method(.s7_plot, ARLeadTimeResult) <- function(x, ..., thresholds = NULL,
                                                   common_period_only = TRUE) {
  .draw_base(.lead_spec(x, thresholds, common_period_only))
  invisible(x)
}

S7::method(.s7_autoplot, ARLeadTimeResult) <- function(object, ..., thresholds = NULL,
                                                       common_period_only = TRUE) {
  .draw_gg(.lead_spec(object, thresholds, common_period_only))
}
