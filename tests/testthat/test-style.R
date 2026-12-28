# ============================================================ #
# Tool:         Chart style tests
# Description:  The chart style: colours from reach.viz only, and charts that draw what they are given
# Flode Module: reach.postproc
# Author:       Jonathan Payne
# Created:      2026-12-28
# Tier:         2
# Inputs:       Small made-up data
# Outputs:      testthat expectations
# Dependencies: testthat, reach.viz
# ============================================================ #

test_that("no colour is written outside the style file", {
  folder <- testthat::test_path("..", "..", "R")
  skip_if_not(file.exists(file.path(folder, "00-style.R")), "the source is not here")
  files <- setdiff(list.files(folder, "[.]R$"), "00-style.R")
  code <- unlist(lapply(file.path(folder, files), readLines, encoding = "UTF-8"))
  found <- grep("#[0-9A-Fa-f]{6}\\b|[\"']gr[ea]y[0-9]*[\"']|steelblue|darkred|theme_(bw|minimal|void)",
                code, value = TRUE)
  expect_equal(found, character(0))
})

flood <- function(role) unname(reach.viz::flood_colours(role))

lead_result <- function(leads) {
  time <- as.POSIXct("2024-01-01", tz = "UTC") + 0:120 * 900
  simulation <- 0.8 + sin(0:120 / 12)
  aligned <- align_forecast_series(
    data.frame(date_time = time, value = simulation + 0.1),
    data.frame(date_time = time, value = simulation), interval_minutes = 15)
  list(aligned = aligned, leads = fixed_lead_ar(default_ar_parameters(), aligned, leads))
}

test_that("observed, simulated and the leads keep their colours, shortest lead first", {
  p <- plot_lead_times(lead_result(c(30, 120, 60))$leads, data.frame(value = 1))
  expect_equal(ggplot2::get_guide_data(p, "colour")$.label,
               c("observed", "simulated", "t-30", "t-60", "t-120"))
  drawn <- vapply(1:5, function(i) unique(ggplot2::layer_data(p, i)$colour), "")
  expect_equal(drawn[1:2], flood(c("observed", "simulated")))
  expect_equal(anyDuplicated(drawn), 0)
  expect_equal(ggplot2::layer_data(p, 6)$colour, flood("threshold"))
  expect_equal(anyDuplicated(.group_style(20)), 0)
  expect_false(flood("simulated") %in% .group_style(20)$colour)
})

test_that("the AR correction is named in the key only when it is drawn", {
  x <- single_origin_ar_update(default_ar_parameters(), lead_result(30)$aligned, origin = 60L)
  key <- function(p) suppressWarnings(ggplot2::get_guide_data(p, "colour"))$.label
  expect_equal(key(plot_single_origin_update(x)), c("observed", "simulated", "updated"))
  expect_equal(key(plot_single_origin_update(x, TRUE)),
               c("observed", "simulated", "updated", "AR correction"))
})

test_that("every verdict on a root is in the key, met or not", {
  p <- plot_ar(roots(default_ar_parameters()))
  expect_equal(ggplot2::get_guide_data(p, "colour")$.label, c("Stable", "Marginal", "Unstable"))
  expect_equal(length(unique(ggplot2::get_guide_data(p, "shape")$shape)), 3)
})
