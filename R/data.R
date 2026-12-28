#' Elections to the Parliament of Andalusia
#'
#' Every election since the first one, in 1982, all of them included in the
#' package. The Parliament has always had 109 seats.
#'
#' @format A data frame with one row per election:
#' \describe{
#'   \item{year}{Year of the election, as used by [andalusia_results()].}
#'   \item{date}{Election day.}
#'   \item{stations}{Number of polling stations.}
#'   \item{corrected_stations}{How many had a source error that has been
#'     corrected.}
#'   \item{flagged_stations}{How many have inconsistent or incomplete figures;
#'     see [andalusia_turnout()].}
#'   \item{cera}{Whether the source has the votes from abroad (CERA).}
#' }
#' @source Junta de Andalucía, SIEL API
#'   (<https://resultadoseleccionesandalucia.es/>), in the edition of
#'   <https://github.com/jesusmgodoy/andalucia-siel-api>.
#' @examples
#' andalusia_elections
"andalusia_elections"

#' Parties in each election
#'
#' Every party list of every election, with the party and the lineage it belongs
#' to, its votes and its seats.
#'
#' @format A data frame with one row per election and party list, sorted by
#'   election and number of votes:
#' \describe{
#'   \item{year}{Year of the election.}
#'   \item{party}{Short name of the party or coalition, the same in every
#'     election: `"PP"` for both `PP` and `P.P.`, `"Recortes Cero"` for the
#'     lists that used a different name in each province.}
#'   \item{party_name}{Full name in that election, in Spanish, with the
#'     accents and capitals the source lacks. If it varied between provinces,
#'     the common part.}
#'   \item{lineage}{Name shared by a party and its predecessors and successors.
#'     For most parties it equals `party`.}
#'   \item{colour}{Usual colour of the party, as a hexadecimal code such as
#'     `"#EF1C27"`. `NA` for nine small parties without a known one.}
#'   \item{party_list}{Acronym and name exactly as in the source.}
#'   \item{votes}{Votes in the whole of Andalusia, votes from abroad included.}
#'   \item{seats}{Seats won.}
#' }
#'
#' @section Lineages:
#' Parties merge, form coalitions and change their name. A lineage joins the
#' candidacies that held the same place in successive elections:
#'
#' | **Lineage** | **Candidacies** |
#' |:---|:---|
#' | `PP` | AP (1982), AP-PDP-PL (1986), PP (since 1990) |
#' | `IU` | PCA-PCE (1982), IU-CA (1986-1990), IULV-CA (1994-2015), Adelante Andalucía (2018 coalition), PorA (since 2022) |
#' | `PA` | PSA-PA (1982), PA (1986-1990, 1996-2004, 2012-2015), PA-PAP (1994), CA (2008) |
#' | `AxSí` | AxSí (2018), AL (2022), Andalucistas-PA (2026) |
#' | `CDS` | CDS, Foro-CDS (1994), UC (1996), UC-CDS |
#' | `PCPA` | PCPA, PCPE |
#' | `PTE-UC` | MUC (1986), PTE-UC (1990) |
#' | `EQUO` | EQUO, EQUO-Iniciativa |
#'
#' Some of these links are a matter of judgement:
#'
#' * Adelante Andalucía stood for the first time in 2018, as a coalition of
#'   Podemos and Izquierda Unida. The coalition broke up, and the name passed to
#'   the party that stood in 2022 and 2026. To tell them apart, the coalition is
#'   called `"Adelante Andalucía (2018)"` in `party`. Its votes can only count
#'   in one lineage, and are placed in `IU`, whose parties took part in every
#'   election. The party has its own lineage, and so does Podemos, which stood
#'   alone in 2015.
#' * Por Andalucía was a coalition of several parties, among them Izquierda
#'   Unida.
#' * The Partido Andalucista was dissolved in 2015. Later parties that claim its
#'   legacy are not joined to it. The main one, Andalucía por Sí, stood within
#'   coalitions in 2022 and 2026.
#'
#' @section Colours:
#' There is no official list of party colours. These are the ones that the
#' English Wikipedia uses for each party, taken from its corporate image. They
#' help readers to recognise the parties, but some are very similar: `VOX`,
#' Adelante Andalucía and Por Andalucía are three shades of green. Name the
#' parties in the chart as well, or choose other colours if they appear
#' together.
#'
#' @section Other groupings:
#' For a different grouping, take the results with `by = "party"` or
#' `by = "party_list"` and add up the parties you need.
#'
#' @source Votes: Junta de Andalucía, SIEL API
#'   (<https://resultadoseleccionesandalucia.es/>). Seats: the same source from
#'   1982 to 2015; for 2018, 2022 and 2026, which it lacks, the official
#'   gazette (BOJA 248/2018, 132/2022 and 108/2026). Applying the D'Hondt
#'   method and the 3% threshold to the votes in this package gives the same
#'   seats in every election and province but one: Almería in 1990, where the
#'   last seat depends on the difference between the two counts described in
#'   [andalusia_results()]. `party`, `party_name` and `lineage` were written for this
#'   package. Colours: English Wikipedia, articles on each election.
#' @examples
#' # Parties that won seats in 2026
#' subset(andalusia_parties, year == 2026 & seats > 0, c(party, party_name, votes, seats))
#'
#' # Candidacies of a lineage
#' subset(andalusia_parties, lineage == "PA", c(year, party, party_name, seats))
"andalusia_parties"
