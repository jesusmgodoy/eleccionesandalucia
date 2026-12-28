#' Results by polling station
#'
#' Downloads the results of one or more elections to the Parliament of
#' Andalusia, with one row per polling station and party list. The first time an
#' election is requested, 7 to 12 MB are downloaded; after that it is read from
#' the local copy (see [andalusia_clear_cache()]).
#'
#' The figures of the station (`electorate`, `voters`...) are repeated in each
#' of its party lists: keep one row per station before adding them up.
#'
#' @param year Year of the election, or a vector of years. See
#'   [andalusia_elections] for those available. The month is not needed: there
#'   have never been two Andalusian elections in one year.
#' @param cera If `TRUE`, includes the votes of Spanish citizens living abroad
#'   (CERA), which are only known by province. In `andalusia_stations()` they
#'   are rows with `municipality_code` `"999"`; in [andalusia_provinces()] they
#'   are added to the rest. The source has no CERA data for 1982.
#'
#' @return A data frame sorted by area and number of votes, with these columns:
#' \describe{
#'   \item{year, month}{Year and month of the election.}
#'   \item{province_code, province_name, municipality_code,
#'     municipality_name}{INE codes, with leading zeros, and names as given by
#'     the source.}
#'   \item{district_code, section_code, station}{Census district and section,
#'     and letter of the polling station (`"U"` if it is the only one).}
#'   \item{section_id}{Ten-digit code of the census section (the CUSEC of the
#'     INE), to join with maps or income data. Sections change over time: use
#'     those of the year of the election.}
#'   \item{electorate, voters, abstentions}{Turnout.}
#'   \item{valid_votes, blank_votes, null_votes, party_list_votes}{Votes by
#'     type. Valid votes are blank votes plus votes for party lists.}
#'   \item{quality_status, quality_note}{Reliability of the record and its
#'     explanation; see [eleccionesandalucia-package].}
#'   \item{party}{Harmonised acronym; see [andalusia_parties].}
#'   \item{acronym, party_name}{Acronym and name of the party list, as given by
#'     the source.}
#'   \item{votes}{Votes for the party list. `NA` means unknown, not zero.}
#' }
#' @seealso [andalusia_sections()], [andalusia_municipalities()],
#'   [andalusia_provinces()]
#' @export
#' @examplesIf interactive()
#' stations <- andalusia_stations(2026)
#'
#' # Only stations without known problems
#' subset(stations, quality_status %in% c("ok", "corrected", "official_confirmed"))
andalusia_stations <- function(year, cera = FALSE) {
  check_flag(cera, "cera")
  by_election(year, function(results) {
    records <- results$records
    records$section_id <- section_id(records)
    area <- c(area_columns$section, "station", "section_id")
    records <- records[c("year", "month", area, figures, "quality_status", "quality_note")]
    keep <- cera | records$municipality_code != "999"
    join_votes(records, results$votes, which(keep))
  })
}

#' Results by census section, municipality or province
#'
#' These functions add up the polling stations of each area and return one row
#' per area and party list. They accept several elections at once.
#'
#' The sums start from the polling stations, not from the totals published by
#' the source, which in 1982 and 1990 come partly from a different count. They
#' include flagged stations, with whatever is known about them;
#' `flagged_stations` tells how many there are. They only appear in 1982, 1986
#' and 1990.
#'
#' Votes from abroad (CERA) are only known by province, so sections and
#' municipalities never include them.
#'
#' @inheritParams andalusia_stations
#' @param districts If `TRUE`, `andalusia_municipalities()` returns the results
#'   by municipal district instead of by municipality.
#'
#' @return A data frame like that of [andalusia_stations()], with the area
#'   columns that apply and, instead of `quality_status` and `quality_note`:
#' \describe{
#'   \item{stations}{Number of polling stations added up.}
#'   \item{flagged_stations}{How many of them are inconsistent or incomplete.}
#' }
#' @name area_results
#' @examplesIf interactive()
#' # Votes by province over time
#' andalusia_provinces(c(2018, 2022, 2026))
#'
#' # Share of valid votes by municipality
#' municipalities <- andalusia_municipalities(2026)
#' municipalities$share <- 100 * municipalities$votes / municipalities$valid_votes
#'
#' # The whole series
#' andalusia_provinces(andalusia_elections$year)
NULL

#' @rdname area_results
#' @export
andalusia_sections <- function(year) {
  by_election(year, function(results) {
    table <- add_up(results, "section", cera = FALSE)
    table$section_id <- section_id(table)
    first <- c("year", "month", area_columns$section, "section_id")
    table[c(first, setdiff(names(table), first))]
  })
}

#' @rdname area_results
#' @export
andalusia_municipalities <- function(year, districts = FALSE) {
  check_flag(districts, "districts")
  level <- if (districts) "district" else "municipality"
  by_election(year, add_up, level = level, cera = FALSE)
}

#' @rdname area_results
#' @export
andalusia_provinces <- function(year, cera = TRUE) {
  check_flag(cera, "cera")
  if (cera && 1982 %in% year) {
    warning("The source has no CERA votes for 1982: its totals do not include them.",
            call. = FALSE)
  }
  by_election(year, add_up, level = "province", cera = cera)
}

area_columns <- list(province = c("province_code", "province_name"))
area_columns$municipality <- c(area_columns$province, "municipality_code", "municipality_name")
area_columns$district <- c(area_columns$municipality, "district_code")
area_columns$section <- c(area_columns$district, "section_code")

add_up <- function(results, level, cera) {
  records <- results$records
  is_cera <- records$municipality_code == "999"
  keep <- which(cera | !is_cera)
  records <- records[keep, ]
  is_cera <- is_cera[keep]

  key <- paste_columns(records[area_columns[[level]]])
  first <- !duplicated(key)
  group <- match(key, key[first])
  total <- function(x) as.integer(rowsum(as.numeric(x), group, na.rm = TRUE)[, 1])

  table <- records[first, c("year", "month", area_columns[[level]])]
  table$stations <- total(!is_cera)
  flagged <- records$quality_status %in% c("inconsistent", "incomplete")
  table$flagged_stations <- total(!is_cera & flagged)
  table[figures] <- lapply(records[figures], total)

  votes <- results$votes
  votes$record <- group[match(votes$record, keep)]
  votes <- votes[!is.na(votes$record), ]
  cell <- (votes$record - 1) * max(votes$list) + votes$list
  sums <- rowsum(votes$votes, cell, reorder = FALSE)[, 1]
  votes <- votes[!duplicated(cell), ]
  votes$votes <- as.integer(sums)
  join_votes(table, votes, seq_len(nrow(table)))
}

# Joins to each record the party lists of its province. A record with no known
# vote count keeps one row, with party and votes NA.
join_votes <- function(records, votes, keep) {
  votes <- votes[votes$record %in% keep, ]
  without_votes <- setdiff(keep, votes$record)
  if (length(without_votes)) {
    votes <- rbind(votes, data.frame(record = without_votes, list = NA, votes = NA))
  }
  parties <- party_lists(records$year[1])
  table <- cbind(
    records[votes$record, ],
    parties[votes$list, c("party", "acronym", "party_name")],
    votes = votes$votes
  )
  area <- intersect(c("province_code", "municipality_code", "district_code",
                      "section_code", "station"), names(table))
  sorted <- do.call(order, c(unname(table[area]), list(-table$votes, votes$list),
                             method = "radix"))
  table[sorted, ]
}

section_id <- function(x) {
  id <- paste0(x$province_code, x$municipality_code, x$district_code, x$section_code)
  id[x$municipality_code == "999"] <- NA
  id
}

by_election <- function(year, fun, ...) {
  year <- check_year(year)
  table <- do.call(rbind, lapply(year, function(y) fun(load_election(y), ...)))
  rownames(table) <- NULL
  table
}

check_year <- function(year) {
  available <- eleccionesandalucia::andalusia_elections$year
  number <- suppressWarnings(as.numeric(as.character(year)))
  unknown <- !number %in% available
  if (!length(number) || any(unknown)) {
    stop("No elections to the Parliament of Andalusia in: ",
         if (length(number)) paste(year[unknown], collapse = ", ") else "(empty)",
         ".\nYears available: ", paste(available, collapse = ", "), ".", call. = FALSE)
  }
  unique(as.integer(number))
}

check_flag <- function(x, name) {
  if (!isTRUE(x) && !isFALSE(x)) {
    stop("`", name, "` must be TRUE or FALSE.", call. = FALSE)
  }
}
