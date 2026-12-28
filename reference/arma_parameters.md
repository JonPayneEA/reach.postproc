# Build an ARMA parameter set from coefficients

Build an ARMA parameter set from coefficients

## Usage

``` r
arma_parameters(
  ar_coefficients,
  ma_coefficients = numeric(),
  label = "ARMA parameter set",
  sign_convention = c("Deltares", "Standard")
)
```

## Arguments

- ar_coefficients:

  AR coefficients, in `sign_convention`.

- ma_coefficients:

  MA coefficients, most recent innovation first, in the additive form of
  [ARMAParameterSet](https://jonpayneea.github.io/reach.postproc/reference/ARMAParameterSet.md).
  Trailing zeros are dropped.

- label:

  A label for the set.

- sign_convention:

  The AR coefficients' sign convention, as in
  [`ar_parameters()`](https://jonpayneea.github.io/reach.postproc/reference/ar_parameters.md).
  The MA coefficients are always additive.

## Value

An
[ARMAParameterSet](https://jonpayneea.github.io/reach.postproc/reference/ARMAParameterSet.md).

## Examples

``` r
arma_parameters(c(0.8), c(0.3), label = "ARMA(1,1)")
#> ARMA parameter set: ARMA(1,1), ARMA(1, 1)
#>   AR: a_1 = 0.8 (Deltares signs)
#>   MA: b_1 = 0.3
```
