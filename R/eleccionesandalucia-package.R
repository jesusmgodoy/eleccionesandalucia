#' eleccionesandalucia: Andalusian Parliament election results
#'
#' Four functions return the results of one or more elections at different
#' levels: [andalusia_stations()], [andalusia_sections()],
#' [andalusia_municipalities()] and [andalusia_provinces()]. The elections
#' available are listed in [andalusia_elections] and the party lists in
#' [andalusia_parties].
#'
#' @section Data quality:
#' The source API contains errors. The data edition used by this package
#' corrects those that can be verified and flags the rest; it never fills in an
#' unknown figure. In [andalusia_stations()], `quality_status` is one of:
#'
#' * `"ok"`: the figures are consistent with each other.
#' * `"corrected"`: had a known source error, now corrected.
#' * `"official_confirmed"`: the figures are not consistent, but they match the
#'   official results published in the official gazette (BOJA).
#' * `"official_zero"`: no votes, and the official results hold none for it
#'   either. Leave it out when studying turnout.
#' * `"inconsistent"`: the figures do not add up, and there is no way to tell
#'   which one is right.
#' * `"incomplete"`: a figure is missing or not valid.
#'
#' At the other levels, `flagged_stations` counts the inconsistent or incomplete
#' stations included in each sum.
#'
#' @section Terms of use:
#' If you share the data, state the source with the wording its legal notice
#' requires: "Información obtenida del Portal de la Junta de Andalucía"
#' (Information obtained from the Portal of the Junta de Andalucía). This
#' package is an independent project, not affiliated with the Junta de
#' Andalucía.
#'
#' @section Options:
#' `eleccionesandalucia.cache`: folder where downloaded data are kept. Defaults
#' to the one given by [tools::R_user_dir()].
#'
#' @keywords internal
"_PACKAGE"
