# ============================================================ #
# Tool:         Internal Validation and Utility Helpers
# Description:  Shared argument validation, polynomial multiplication and
#               data.table coercion helpers used throughout the package.
# Flode Module: reach.hydro (pre-promotion; standalone package)
# Author:       Jonathan Payne, jonathan.payne@example.org
# Created:      2026-09-22
# Modified:     2026-10-02 - JP: added mandatory governance header block
# Tier:         2
# Inputs:       Varies by helper; see function documentation.
# Outputs:      Validated values, converted data.table objects, or stopped
#               execution on invalid input.
# Dependencies: data.table.
# ============================================================ #

stop_bad_argument <- function(message) stop(message, call. = FALSE)
validate_numeric <- function(x, name, n=1L, finite=TRUE) {
 if(!is.numeric(x)||length(x)<n||anyNA(x)||(finite&&any(!is.finite(x)))) stop_bad_argument(sprintf("`%s` must be a valid numeric vector.",name)); invisible(x)
}
validate_whole <- function(x,name,minimum=0L){if(length(x)!=1L||!is.numeric(x)||is.na(x)||!is.finite(x)||x<minimum||x!=as.integer(x))stop_bad_argument(sprintf("`%s` must be a whole number not below %d.",name,minimum));as.integer(x)}
as_dt_copy <- function(x)data.table::copy(data.table::as.data.table(x))
format_hours <- function(steps,minutes)steps*minutes/60
multiply_polynomials_ascending <- function(first,second){result<-complex(length.out=length(first)+length(second)-1L);for(i in seq_along(first))for(j in seq_along(second))result[[i+j-1L]]<-result[[i+j-1L]]+first[[i]]*second[[j]];result}

# The series on every model step from its first to its last, so that a lag of k rows is k steps
# whatever is missing. `rows` gives the place of each row of `d`; the steps `d` lacks are NA.
on_model_steps <- function(d, time_step_minutes) {
  if (!all(c("date_time", "observed", "simulated") %in% names(d))) {
    stop_bad_argument("`data` must contain date_time, observed and simulated columns.")
  }
  if (!nrow(d)) return(list(series = d, rows = integer()))
  if (!inherits(d$date_time, "POSIXct") || anyNA(d$date_time)) {
    stop_bad_argument("`date_time` must be POSIXct, with none missing.")
  }
  seconds <- as.numeric(d$date_time)
  if (anyDuplicated(seconds)) stop_bad_argument("`data` has duplicate timestamps.")
  step <- time_step_minutes * 60
  rows <- (seconds - min(seconds)) / step
  closest <- if (nrow(d) > 1L) min(diff(sort(rows))) else 1
  if (any(abs(rows - round(rows)) * step > 1) || round(closest) != 1) {
    stop_bad_argument(sprintf(
      "`data` does not step by %g minutes: its closest rows are %g minutes apart. Set `time_step_minutes`.",
      time_step_minutes, closest * time_step_minutes
    ))
  }
  rows <- as.integer(round(rows)) + 1L
  full <- d[rep(NA_integer_, max(rows)), ]
  full[rows, names(d) := d]
  list(series = full, rows = rows)
}
