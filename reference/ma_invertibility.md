# Is an MA part invertible?

An ARMA model's innovations can be recovered from its errors only when
its MA part is invertible: every zero of \\B(z) = 1 + b_1 z^{-1} +
\dots + b_q z^{-q}\\, the roots of \\z^q + b_1 z^{q-1} + \dots + b_q\\,
lies strictly inside the unit circle. A set whose MA part is not
invertible feeds back ever larger innovations, so its corrections cannot
be trusted.

## Usage

``` r
ma_invertibility(ma_parameters, tolerance = sqrt(.Machine$double.eps))
```

## Arguments

- ma_parameters:

  Numeric MA coefficients, most recent innovation first, in the additive
  form of
  [ARMAParameterSet](https://jonpayneea.github.io/reach.postproc/reference/ARMAParameterSet.md);
  or an `ARMAParameterSet`.

- tolerance:

  How far inside the unit circle a zero must lie.

## Value

A list: `invertible` (`TRUE` when every zero lies inside the unit
circle, and for an empty MA part) and `zeros`, a `data.table` with one
row a zero: `zero_number`, `zero_real`, `zero_imaginary` and `modulus`.

## Examples

``` r
ma_invertibility(0.5)$invertible   # the zero is -0.5
#> [1] TRUE
ma_invertibility(1.5)$invertible   # the zero is -1.5
#> [1] FALSE
```
