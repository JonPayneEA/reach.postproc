# Fit an ARMA set from event windows

The ARMA counterpart of
[`fit_ar_from_events()`](https://jonpayneea.github.io/reach.postproc/reference/fit_ar_from_events.md):
AR and MA coefficients fitted together from the residuals of a set of
events, each event its own series so no step is ever related to one in
another event.

## Usage

``` r
fit_arma_from_events(
  events,
  ar_order = 3L,
  ma_order = 1L,
  weighting = c("variance", "equal_event", "none"),
  label = "Event-pooled ARMA fit",
  minimum_rows_per_parameter = 10
)
```

## Arguments

- events:

  A named or unnamed list of numeric vectors, one per event. Each vector
  is that event's residual (observed-minus-simulated) series in
  chronological order, oldest first – the opposite of `initial_errors`
  elsewhere in this package, which is always supplied newest first for
  seeding a live recurrence. This function is fitting from history, not
  projecting from a forecast origin, so it reads history the way it
  naturally occurs. Each event must be complete (no `NA`) and longer
  than `order`.

- ar_order:

  AR order, 1 or more.

- ma_order:

  MA order, 0 or more.

- weighting:

  One of `"variance"` (default), `"equal_event"` or `"none"`. See the
  Details above.

- label:

  Description attached to the returned parameter set.

- minimum_rows_per_parameter:

  Always enforced (not gated by `strict`). The pooled fit is rejected if
  the total number of regression rows across all events is fewer than
  `order * minimum_rows_per_parameter`. Default `10`, the common rule of
  thumb for a minimally trustworthy least-squares fit. Set lower only
  with a specific reason to trust a thinner fit.

## Value

An
[ARMAParameterSet](https://jonpayneea.github.io/reach.postproc/reference/ARMAParameterSet.md).
Its `fit` holds `weighting`, `total_rows`, `n_events`, `residual_se`,
`converged`, `start` (the Hannan-Rissanen coefficients) and `per_event`.

## Method

Weighted conditional least squares. For given coefficients, each event's
innovations are recovered as in
[`arma_innovations()`](https://jonpayneea.github.io/reach.postproc/reference/arma_innovations.md),
starting afresh with the innovations before the event taken as zero, and
the fit minimises the weighted sum of their squares over all events. The
weights are those of
[`fit_ar_from_events()`](https://jonpayneea.github.io/reach.postproc/reference/fit_ar_from_events.md).
The search starts from the Hannan-Rissanen estimate: a long AR model
fitted to the events gives first innovations, and a regression on the
lagged errors and those innovations gives the first coefficients. With
`ma_order = 0` the fit is the least-squares fit of
[`fit_ar_from_events()`](https://jonpayneea.github.io/reach.postproc/reference/fit_ar_from_events.md).

The fit is not constrained. Check the result:
[`assess()`](https://jonpayneea.github.io/reach.postproc/reference/assess.md)
on its AR part and
[`ma_invertibility()`](https://jonpayneea.github.io/reach.postproc/reference/ma_invertibility.md)
on its MA part. The fit warns when its MA part is not invertible.

## Examples

``` r
set.seed(1)
events <- replicate(10, {
  r <- rnorm(80)
  as.numeric(stats::filter(r + 0.4 * c(0, r[-80]), 0.8, method = "recursive"))
}, simplify = FALSE)
fit <- fit_arma_from_events(events, ar_order = 1, ma_order = 1)
fit@ar@coefficients
#>      a_1 
#> 0.731171 
fit@ma
#>       b_1 
#> 0.3986549 
```
