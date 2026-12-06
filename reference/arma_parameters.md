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
#> <reach.postproc::ARMAParameterSet>
#>  @ ar   : <reach.postproc::ARParameterSet>
#>  .. @ coefficients   : Named num 0.8
#>  .. .. - attr(*, "names")= chr "a_1"
#>  .. @ order          : int 1
#>  .. @ sign_convention: chr "Deltares"
#>  .. @ order_tolerance: num 1e-08
#>  .. @ label          : chr "ARMA(1,1)"
#>  @ ma   : Named num 0.3
#>  .. - attr(*, "names")= chr "b_1"
#>  @ label: chr "ARMA(1,1)"
#>  @ fit  : list()
```
