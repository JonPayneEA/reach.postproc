# ============================================================ #
# Tool:         style
# Description:  What each colour means in this package's charts, on top of the Flode chart style
# Flode Module: reach.postproc
# Author:       Jonathan Payne
# Created:      2026-12-28
# Tier:         2
# Inputs:       Names of roles
# Outputs:      Colours, line types and scales
# Dependencies: reach.viz, ggplot2
# ============================================================ #

# The colours come from reach.viz, and no other file here holds one: a test checks that. These
# are functions, not constants, so a change there needs no rebuild here.

.colours <- function() {
  flood <- reach.viz::flood_colours()
  c(observed = flood[["observed"]], simulated = flood[["simulated"]],
    updated = flood[["alternative"]], threshold = flood[["threshold"]],
    # Zero lines, the forecast origin, the unit circle and what lies inside it.
    guide = flood[["reference"]], inside = flood[["rule"]],
    ink = flood[["ink"]], soft = flood[["soft"]])
}

.colour <- function(which) unname(.colours()[which])

# The verdict on a root: the usual green, amber and red, as in reach.rate. Each also has a shape
# of its own, so it does not rest on colour.
.verdicts <- function() {
  data.frame(name = c("Stable", "Marginal", "Unstable"),
             colour = c("#2E7D32", "#B26A00", "#B3261E"), shape = c(16, 17, 15))
}

.status_scales <- function() {
  v <- .verdicts()
  list(ggplot2::scale_colour_manual(values = stats::setNames(v$colour, v$name), limits = v$name),
       ggplot2::scale_shape_manual(values = stats::setNames(v$shape, v$name), limits = v$name))
}

# Lead times or jumps, in order. They leave out the blue of the simulated flow, which is drawn
# beside them. Past five the colours start again with the next line type.
.group_style <- function(n) {
  colours <- unname(reach.viz::flood_palette()[c("vermillion", "green", "orange", "sky", "purple")])
  place <- seq_len(n) - 1L
  data.frame(colour = colours[place %% 5L + 1L],
             lty = c("solid", "dashed", "dotdash", "dotted")[(place %/% 5L) %% 4L + 1L])
}

.series_scales <- function(values, colour, lty) {
  list(ggplot2::scale_colour_manual(values = stats::setNames(colour, values), breaks = values),
       ggplot2::scale_linetype_manual(values = stats::setNames(lty, values), breaks = values))
}

# One series of a chart, and the two ways to draw a chart's description.
.layer <- function(...) reach.viz::flood_layer(...)

.draw_base <- function(spec) reach.viz::flood_draw(spec)

.draw_gg <- function(spec) reach.viz::flood_ggplot(spec)
