#' Elections to the Parliament of Andalusia
#'
#' The 13 elections available, with the station counts of the data edition that
#' the package downloads.
#'
#' @format A data frame with one row per election:
#' \describe{
#'   \item{year, month}{Year and month of the election.}
#'   \item{date}{Polling day.}
#'   \item{stations}{Number of polling stations.}
#'   \item{corrected_stations}{Stations with a known source error that has been
#'     corrected and verified.}
#'   \item{flagged_stations}{Stations whose figures are inconsistent or
#'     incomplete.}
#' }
#' @source <https://github.com/jesusmgodoy/andalucia-siel-api>
"andalusia_elections"

#' Party lists in Andalusian Parliament elections
#'
#' Every party list of each election, with harmonised acronyms to compare
#' results over time.
#'
#' The source spells the acronym of a single party in several ways, sometimes
#' within one election: in 2008 the Partido Popular is "PP" in some provinces
#' and "P.P." in others. The `party` column joins those spellings. It also
#' separates different parties that share an acronym: the PSA of 1982
#' (`"PSA-PA"`) and that of 2004 (`"PSA"`), and the 2018 coalition Adelante
#' Andalucía (`"ADELANTE ANDALUCÍA (2018)"`), which included Podemos and
#' Izquierda Unida, and the party of the same name that has stood since 2022.
#'
#' Nación Andaluza is `"N.A."`, because its acronym ("NA") would be mistaken for
#' a missing value when writing and reading back a CSV file.
#'
#' `party` does not join coalitions or successor parties: AP, AP-PDP-PL and PP
#' are three different values, and so are IU-CA, IULV-CA and PorA.
#'
#' @format A data frame with one row per election and party list:
#' \describe{
#'   \item{year}{Year of the election.}
#'   \item{party}{Harmonised acronym.}
#'   \item{acronym, party_name}{Acronym and name, as given by the source.}
#'   \item{party_list}{Literal text of the source.}
#'   \item{votes}{Votes in the whole of Andalusia, including votes from abroad.}
#' }
#' @source <https://github.com/jesusmgodoy/andalucia-siel-api>
"andalusia_parties"
