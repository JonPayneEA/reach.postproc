# Plot roots and forecasts

[`plot()`](https://rdrr.io/r/graphics/plot.default.html) draws in base
R, and
[`ggplot2::autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
returns the same chart as a ggplot.

## Usage

``` r
# S3 method for class 'tj_ar_forecast'
plot(x, ...)

# S3 method for class 'tj_ar_forecast'
autoplot(object, ...)

# S3 method for class 'et_ar_forecast'
plot(x, ...)

# S3 method for class 'et_ar_forecast'
autoplot(object, ...)
```

## Arguments

- x:

  An object made by one of the functions above.

- ...:

  The arguments above. Otherwise not used.

- object:

  The same, for `autoplot()`.

## Value

[`plot()`](https://rdrr.io/r/graphics/plot.default.html): `x`,
invisibly. `autoplot()`: a ggplot.

## Details

|  |  |
|----|----|
| Made by | Shows |
| [`roots()`](https://jonpayneea.github.io/reach.postproc/reference/roots.md) | each root against the unit circle |
| [`forecast_ar()`](https://jonpayneea.github.io/reach.postproc/reference/forecast_ar.md), [`forecast_tj_ar()`](https://jonpayneea.github.io/reach.postproc/reference/forecast_tj_ar.md) | the projected error against lead time |
| [`forecast_et_ar()`](https://jonpayneea.github.io/reach.postproc/reference/forecast_et_ar.md), [`forecast_et_tj_ar()`](https://jonpayneea.github.io/reach.postproc/reference/forecast_et_tj_ar.md) | simulated and updated values, with the time after the switch shaded |
| [`fixed_lead_ar()`](https://jonpayneea.github.io/reach.postproc/reference/fixed_lead_ar.md), [`fixed_lead_arma()`](https://jonpayneea.github.io/reach.postproc/reference/fixed_lead_arma.md) | observed, simulated and the update at each lead |

The first and last also take the arguments of
[`plot_ar()`](https://jonpayneea.github.io/reach.postproc/reference/plot_ar.md)
and
[`plot_lead_times()`](https://jonpayneea.github.io/reach.postproc/reference/plot_lead_times.md):
`root_definition`, `show_labels` and `maximum_plot_limit` for roots, and
`thresholds` and `common_period_only` for lead times.

## Examples

``` r
plot(roots(default_ar_parameters()))

history <- c(0.20, 0.19, 0.23, 0.18, 0.17, 0.16, 0.15, 0.14, 0.13, 0.12, 0.11)
forecast <- forecast_tj_ar(default_ar_parameters(), history, jump = 5L, steps = 96L)
plot(forecast)

ggplot2::autoplot(forecast)
```
