# Recover the innovations from an error series

Runs an ARMA set backwards over an error series to give the innovations
\\r_t\\: the part of each error the set did not foresee from the errors
and innovations before it. Each unbroken stretch of errors starts
afresh, with the innovations before it taken as zero, so the first `p`
steps of a stretch (`p` the AR order) have none.

## Usage

``` r
arma_innovations(errors, parameters, ma_parameters = NULL)
```

## Arguments

- errors:

  Numeric error series, observed minus simulated, oldest first; `NA`
  marks a gap.

- parameters:

  An
  [ARMAParameterSet](https://jonpayneea.github.io/reach.postproc/reference/ARMAParameterSet.md),
  or an `ARParameterSet` with `ma_parameters`.

- ma_parameters:

  MA coefficients when `parameters` is an `ARParameterSet`.

## Value

A numeric vector of innovations, as long as `errors`.

## Examples

``` r
set <- arma_parameters(0.5, 0.4)
arma_innovations(c(1, 2, 3), set)   # NA, 1.5, 1.4
#> [1]  NA 1.5 1.4
```
