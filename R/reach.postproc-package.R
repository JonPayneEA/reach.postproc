# ============================================================ #
# Tool:         Package Documentation and Namespace Setup
# Description:  Package-level roxygen2 documentation entry point and the
#               `.datatable.aware` flag for data.table compiled-code
#               compatibility.
# Flode Module: reach.hydro (pre-promotion; standalone package)
# Author:       Jonathan Payne, jonathan.payne@example.org
# Created:      2026-09-22
# Modified:     2026-10-02 - JP: added mandatory governance header block
# Tier:         2
# Inputs:       None.
# Outputs:      None (package metadata only).
# Dependencies: data.table.
# ============================================================ #

#' reach.postproc: flood forecast error post-processing
#'
#' @keywords internal
#' @import data.table
#' @importFrom ggplot2 autoplot
"_PACKAGE"
.datatable.aware <- TRUE
