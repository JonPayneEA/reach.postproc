# Score an ARMA set at fixed lead times

The ARMA counterpart of
[`fixed_lead_ar()`](https://jonpayneea.github.io/reach.postproc/reference/fixed_lead_ar.md):
at each row, the correction a forecast made `lead` steps earlier would
have applied, from the errors and the innovations known at that origin
and no innovation after it. With no MA part it gives the same
corrections as
[`fixed_lead_ar()`](https://jonpayneea.github.io/reach.postproc/reference/fixed_lead_ar.md).

## Usage

``` r
fixed_lead_arma(
  parameters,
  data,
  lead_times_minutes = c(30, 60, 90),
  time_step_minutes = 15,
  ma_parameters = NULL,
  lower_limit = NULL,
  metadata = list()
)
```

## Arguments

- parameters:

  An
  [ARMAParameterSet](https://jonpayneea.github.io/reach.postproc/reference/ARMAParameterSet.md),
  or an `ARParameterSet` with `ma_parameters`.

- data:

  An aligned-series result from
  [`align_forecast_series()`](https://jonpayneea.github.io/reach.postproc/reference/align_forecast_series.md)
  or a table with `date_time`, `observed` and `simulated` columns.

- lead_times_minutes:

  Positive numeric lead times. Every value must be an exact multiple of
  `time_step_minutes`.

- time_step_minutes:

  Minutes represented by one model timestep. The data must step by it;
  steps they lack count as missing, so a lead time stays that long
  across a gap.

- ma_parameters:

  MA coefficients when `parameters` is an `ARParameterSet`.

- lower_limit:

  Optional lower bound applied to the displayed update.

- metadata:

  Named list of site, model and event identifiers attached to the
  result.

## Value

An `ARLeadTimeResult`, as
[`fixed_lead_ar()`](https://jonpayneea.github.io/reach.postproc/reference/fixed_lead_ar.md)
gives, whose `parameters` is the AR part; the MA coefficients are in its
`metadata` as `ma_parameters`. Score it with
[`score_lead_times()`](https://jonpayneea.github.io/reach.postproc/reference/score_lead_times.md).

## Details

The correction is linear in the errors and innovations it starts from,
so it is worked out for the whole series at once from the weights a
forecast puts on each of them, rather than by forecasting from each
origin in turn. A row has no correction when any error or innovation it
needs is missing: the innovations restart after each gap (see
[`arma_innovations()`](https://jonpayneea.github.io/reach.postproc/reference/arma_innovations.md)).

## Examples

``` r
data <- data.frame(
  date_time = seq(as.POSIXct("2024-01-01", tz = "UTC"), by = 900, length.out = 6),
  observed = c(1, 2, 3, 4, 5, 6),
  simulated = 0
)
x <- fixed_lead_arma(arma_parameters(0.5, 0.4), data, lead_times_minutes = 15)
score_lead_times(x)
#>    lead_time_minutes     n mae_simulated mae_updated rmse_simulated
#>                <num> <int>         <num>       <num>          <num>
#> 1:                15     4           4.5      2.0436       4.636809
#>    rmse_updated bias_simulated bias_updated improvement_mae improvement_rmse
#>           <num>          <num>        <num>           <num>            <num>
#> 1:     2.090692           -4.5      -2.0436          2.4564         2.546118
```
