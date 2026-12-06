# An ARMA parameter set

An AR parameter set and the moving-average coefficients that go with it,
as
[`fit_arma_from_events()`](https://jonpayneea.github.io/reach.postproc/reference/fit_arma_from_events.md)
returns them and
[`fixed_lead_arma()`](https://jonpayneea.github.io/reach.postproc/reference/fixed_lead_arma.md)
takes them. The error follows

## Usage

``` r
ARMAParameterSet(
  ar = ARParameterSet(),
  ma = integer(0),
  label = character(0),
  fit = list()
)
```

## Arguments

- ar:

  An `ARParameterSet`.

- ma:

  Numeric MA coefficients, most recent innovation first, named `b_1`,
  `b_2`, and so on.

- label:

  A label for the set.

- fit:

  A list of fitting details; empty when the set was not fitted.

## Details

\$\$e_t = \sum\_{i=1}^{p} a_i e\_{t-i} + r_t + \sum\_{j=1}^{q} b_j
r\_{t-j},\$\$

with the AR coefficients \\a_i\\ in the Deltares convention and the MA
coefficients \\b_j\\ added, as
[`forecast_arma()`](https://jonpayneea.github.io/reach.postproc/reference/forecast_arma.md)
evaluates them. The \\r_t\\ are the innovations: the part of each error
the past did not foresee.
