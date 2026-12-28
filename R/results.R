#' Election results by party
#'
#' Votes, vote share and seats of every party in the elections to the
#' Parliament of Andalusia, from the whole region down to the polling station.
#' The data are part of the package: no connection is needed.
#'
#' @details
#' A party appears in the areas of the provinces where it stood, with `votes`
#' equal to zero where nobody voted for it. Provinces are the constituencies of
#' the Parliament, so a party may stand in some and not in others.
#'
#' All votes are sums of polling stations, plus the votes from abroad where they
#' apply, so every level is consistent with the others. Since 1994 they equal
#' the province totals of the source.
#'
#' @section Elections of 1982, 1986 and 1990:
#' The province totals that the source gives for these elections come from a
#' different count than its polling stations. The votes in this package, which
#' are those of the stations, differ from them by less than 0.5% in the whole
#' region, but by more in some provinces: in 1982, -13.5% in Málaga, +4.8% in
#' Sevilla and +2.3% in Cádiz, and in 1990, +1.4% in Cádiz. The seats are always
#' the official ones. These elections also have a few flagged stations, which
#' are included in the sums; [andalusia_turnout()] tells where they are.
#'
#' @section Votes from abroad:
#' Spanish citizens living abroad (CERA, *Censo Electoral de Residentes
#' Ausentes*) vote for the province of their last residence, and their votes are
#' not assigned to any municipality. They count towards the seats. As a
#' consequence, the municipalities of a province add up to its result with
#' `cera = "exclude"`. The source has no CERA votes for 1982.
#'
#' @param year Year of the election, or a vector of years. By default, every
#'   election since 1982; see [andalusia_elections]. There have never been two
#'   Andalusian elections in one year.
#' @param level Area of each row: `"region"` (the whole of Andalusia),
#'   `"province"`, `"municipality"`, `"district"`, `"section"` (census section)
#'   or `"station"` (polling station).
#' @param by What counts as a party:
#'   * `"party"`: the party or coalition that stood in the election, with its
#'     different spellings and provincial names added up.
#'   * `"lineage"`: the party together with its predecessors and successors, to
#'     compare elections. See the section on lineages in [andalusia_parties].
#'   * `"party_list"`: each list, named exactly as in the source.
#' @param cera Votes from abroad, at the levels `"region"` and `"province"`:
#'   `"include"` them, `"exclude"` them, or return `"only"` them. They do not
#'   exist at the other levels.
#'
#' @return A data frame with one row per election, area and party, sorted by
#'   election, area and number of votes:
#' \describe{
#'   \item{year}{Year of the election.}
#'   \item{province_code, province}{INE code and name of the province.}
#'   \item{municipality_code, municipality}{Five-digit INE code and name of the
#'     municipality. The name is the same in every election.}
#'   \item{district_code, section_code}{Seven-digit code of the municipal
#'     district and ten-digit code of the census section (CUDIS and CUSEC in
#'     INE files), ready to join with maps or income data. Sections are redrawn
#'     over time: use those of the year of the election.}
#'   \item{station}{Letter of the polling station within its section; `"U"` if
#'     it is the only one.}
#'   \item{party, party_name, lineage, party_list}{The party, according to `by`.
#'     See [andalusia_parties].}
#'   \item{colour}{Usual colour of the party, for charts and maps; see
#'     [andalusia_parties]. A lineage has the colour of its latest party in
#'     every election.}
#'   \item{votes}{Number of votes. `NA` means that the source does not give the
#'     figure, as in four polling stations of 1986.}
#'   \item{share}{Votes as a percentage of valid votes, blank ones included.}
#'   \item{seats}{Seats won. Only at the levels `"region"` and `"province"`,
#'     and with `cera = "include"`.}
#' }
#' Only the area columns that apply to `level` are returned.
#'
#' @seealso [andalusia_turnout()] for the electorate, turnout, blank and null
#'   votes.
#' @export
#' @examples
#' # The latest election
#' head(andalusia_results(2026))
#'
#' # Seats by province
#' provinces <- andalusia_results(2026, "province")
#' xtabs(seats ~ province + party, provinces, subset = seats > 0)
#'
#' # Results in one municipality
#' municipalities <- andalusia_results(2026, "municipality")
#' head(subset(municipalities, municipality == "Ronda"))
#'
#' # One party and its predecessors since 1982
#' subset(andalusia_results(by = "lineage"), lineage == "PP")
andalusia_results <- function(year = NULL,
                              level = c("region", "province", "municipality",
                                        "district", "section", "station"),
                              by = c("party", "lineage", "party_list"),
                              cera = c("include", "exclude", "only")) {
  level <- match.arg(level)
  by <- match.arg(by)
  cera <- match.arg(cera)
  by_election(year, level, cera, results_of, level = level, by = by, cera = cera)
}

#' Electorate, turnout and types of vote
#'
#' One row per area with the number of people entitled to vote, how many did,
#' and how many votes were valid, blank and null.
#'
#' @inheritParams andalusia_results
#' @inheritSection andalusia_results Votes from abroad
#'
#' @section Data quality:
#' The source contains errors. The data edition used by this package corrects
#' those that can be verified and flags the rest; it never fills in an unknown
#' figure. The `quality_status` of a polling station is one of:
#'
#' * `"ok"`: the figures are consistent with each other.
#' * `"corrected"`: had a known source error, now corrected.
#' * `"official_confirmed"`: the figures are not consistent, but they are the
#'   ones published in the official gazette (BOJA).
#' * `"official_zero"`: no votes, and the official results hold none for the
#'   station either. Leave it out when studying turnout.
#' * `"inconsistent"`: the figures do not add up, and there is no way to tell
#'   which one is wrong.
#' * `"incomplete"`: a figure is missing or not valid.
#'
#' The last two are the flagged stations: 7 in 1982, 4 in 1986 and 183 in 1990.
#' At the other levels, `flagged_stations` counts those included in each sum.
#'
#' @return A data frame with one row per election and area. It has the area
#'   columns described in [andalusia_results()] and:
#' \describe{
#'   \item{stations}{Number of polling stations (not at the level
#'     `"station"`).}
#'   \item{electorate}{People entitled to vote.}
#'   \item{voters}{People who voted.}
#'   \item{turnout}{Voters as a percentage of the electorate.}
#'   \item{valid_votes}{Votes for a party plus blank votes.}
#'   \item{blank_votes, null_votes}{Blank and null votes.}
#'   \item{flagged_stations}{Number of polling stations flagged as inconsistent
#'     or incomplete (not at the level `"station"`).}
#'   \item{quality_status, quality_note}{Reliability of the polling station and,
#'     where there is something to explain, the reason (only at the level
#'     `"station"`).}
#' }
#' @export
#' @examples
#' # Turnout since 1982. Residents abroad vote much less, so they are left out
#' # to compare elections.
#' andalusia_turnout(cera = "exclude")[c("year", "electorate", "turnout")]
#'
#' # Municipalities with the highest turnout in 2026
#' turnout <- andalusia_turnout(2026, "municipality")
#' head(turnout[order(-turnout$turnout), c("municipality", "electorate", "turnout")])
andalusia_turnout <- function(year = NULL,
                              level = c("region", "province", "municipality",
                                        "district", "section", "station"),
                              cera = c("include", "exclude", "only")) {
  level <- match.arg(level)
  cera <- match.arg(cera)
  by_election(year, level, cera, turnout_of, level = level, cera = cera)
}

figures <- c("electorate", "voters", "valid_votes", "blank_votes", "null_votes")

area_columns <- list(region = character())
area_columns$province <- c("province_code", "province")
area_columns$municipality <- c(area_columns$province, "municipality_code", "municipality")
area_columns$district <- c(area_columns$municipality, "district_code")
area_columns$section <- c(area_columns$district, "section_code")
area_columns$station <- c(area_columns$section, "station")

results_of <- function(year, level, by, cera) {
  data <- election_data(year, level, cera)
  lists <- eleccionesandalucia::andalusia_parties
  lists <- lists[lists$year == year, ]
  lists <- lists[match(colnames(data$votes), lists$party_list), ]
  parties <- unique(lists[[by]])
  party <- match(lists[[by]], parties)

  # Rows are areas and columns are parties from here on.
  votes <- add_up(add_up(data$votes, data$area), party, columns = TRUE)
  known <- add_up(add_up(!is.na(data$votes), data$area), party, columns = TRUE) > 0
  votes[!known] <- NA
  stood <- add_up(data$stood, party, columns = TRUE) > 0
  stood <- if (level == "region") {
    matrix(colSums(stood) > 0, 1)
  } else {
    stood[match(data$areas$province_code, rownames(data$stood)), , drop = FALSE]
  }

  cell <- which(stood, arr.ind = TRUE)
  cell <- cell[order(cell[, 1], -votes[cell], parties[cell[, 2]], method = "radix"), , drop = FALSE]
  valid <- add_up(data$records$valid_votes, data$area)[cell[, 1]]
  names <- switch(by,
    party = c("party", "party_name", "lineage", "colour"),
    lineage = c("lineage", "colour"),
    party_list = c("party_list", "party", "party_name", "lineage", "colour")
  )
  if (by == "lineage") lists$colour <- lineage_colour(lists$lineage)
  table <- cbind(
    data$areas[cell[, 1], , drop = FALSE],
    lists[match(parties, lists[[by]]), names, drop = FALSE][cell[, 2], , drop = FALSE],
    votes = as.integer(votes[cell]),
    share = percentage(votes[cell], valid)
  )
  if (level %in% c("region", "province") && cera == "include") {
    seats <- add_up(data$seats, party, columns = TRUE)
    if (level == "region") seats <- matrix(colSums(seats), 1)
    table$seats <- as.integer(seats[cell])
  }
  table
}

turnout_of <- function(year, level, cera) {
  data <- election_data(year, level, cera)
  sums <- add_up(as.matrix(data$records[figures]), data$area)
  storage.mode(sums) <- "integer"
  sums <- as.data.frame(sums)
  table <- data$areas
  if (level != "station") {
    table$stations <- as.integer(add_up(!is.na(data$records$station), data$area))
  }
  table <- cbind(
    table, sums[c("electorate", "voters")],
    turnout = percentage(sums$voters, sums$electorate),
    sums[c("valid_votes", "blank_votes", "null_votes")]
  )
  if (level == "station") {
    table$quality_status <- as.character(data$records$quality_status)
    table$quality_note <- data$records$quality_note
  } else {
    flagged <- data$records$quality_status %in% c("inconsistent", "incomplete")
    table$flagged_stations <- as.integer(add_up(flagged, data$area))
  }
  table
}

# The records of an election that belong to a level, `area` with the area of
# each one, and `areas` with a row for each area.
election_data <- function(year, level, cera) {
  data <- get(paste0("results_", year), envir = topenv())
  # Lists that stood in each province, before leaving out any record.
  data$stood <- add_up(!is.na(data$votes), data$records$province_code) > 0

  abroad <- is.na(data$records$station)
  if (!level %in% c("region", "province")) cera <- "exclude"
  keep <- switch(cera, include = rep(TRUE, length(abroad)), exclude = !abroad, only = abroad)
  records <- data$records[keep, ]
  data$votes <- data$votes[keep, , drop = FALSE]

  records$province <- provinces$name[match(records$province_code, provinces$code)]
  records$municipality <- municipalities$name[match(records$municipality_code, municipalities$code)]
  key <- switch(level,
    region = rep("", nrow(records)),
    station = paste(records$section_code, records$station),
    records[[paste0(level, "_code")]]
  )
  data$area <- factor(key, unique(key))
  first <- !duplicated(key)
  data$areas <- cbind(year = rep(year, sum(first)), records[first, area_columns[[level]], drop = FALSE])
  order <- do.call(order, c(unname(as.list(data$areas)), method = "radix"))
  data$areas <- data$areas[order, , drop = FALSE]
  data$area <- match(key, key[first][order])
  data$records <- records
  data
}

# Sums the rows (or columns) of `x` that share a group. Missing values add
# nothing.
add_up <- function(x, group, columns = FALSE) {
  if (columns) return(t(add_up(t(x), group)))
  storage.mode(x) <- "double"
  rowsum(x, group, na.rm = TRUE)
}

# The colour of the latest party of each lineage.
lineage_colour <- function(lineage) {
  parties <- eleccionesandalucia::andalusia_parties
  parties <- parties[order(-parties$year), ]
  parties$colour[match(lineage, parties$lineage)]
}

percentage <- function(part, whole) {
  ifelse(whole > 0, 100 * part / whole, NA)
}

by_election <- function(year, area, abroad, fun, ...) {
  year <- check_year(year)
  if (abroad == "only") {
    if (!area %in% c("region", "province")) {
      stop("Votes from abroad are only known by province: `cera = \"only\"` needs ",
           "`level` to be \"region\" or \"province\".", call. = FALSE)
    }
    elections <- eleccionesandalucia::andalusia_elections
    year <- intersect(year, elections$year[elections$cera])
    if (!length(year)) {
      stop("The source has no votes from abroad for 1982.", call. = FALSE)
    }
  }
  table <- do.call(rbind, lapply(year, fun, ...))
  rownames(table) <- NULL
  table
}

check_year <- function(year) {
  available <- eleccionesandalucia::andalusia_elections$year
  if (is.null(year)) return(available)
  number <- suppressWarnings(as.numeric(as.character(year)))
  unknown <- !number %in% available
  if (!length(number) || any(unknown)) {
    stop("No elections to the Parliament of Andalusia in: ",
         if (length(number)) paste(year[unknown], collapse = ", ") else "(empty)",
         ".\nYears available: ", paste(available, collapse = ", "), ".", call. = FALSE)
  }
  sort(unique(as.integer(number)))
}
