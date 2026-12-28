# Builds data/*.rda and R/sysdata.rda from a data edition of andalucia-siel-api.
# Usage, from the package folder:
#   Rscript data-raw/tables.R <folder with the files of the edition>
#
# Two hand-made tables complete the edition:
#   parties.csv  the party, name, lineage and colour of every party list
#   seats.csv    the seats won by each list in each province. For 1982-2015 they
#                are those of the SIEL API; for 2018, 2022 and 2026, those of the
#                official gazette (BOJA 248/2018, 132/2022 and 108/2026).

folder <- commandArgs(TRUE)[1]
catalog <- jsonlite::fromJSON(file.path(folder, "catalog.json"), simplifyVector = FALSE)
catalog$elections <- catalog$elections[order(vapply(catalog$elections, function(e) e$election, 0))]

# Party names contain quotes, so the separator is "|" and quoting is off.
read_table <- function(path) {
  utils::read.table(path, header = TRUE, sep = "|", quote = "", comment.char = "",
                    colClasses = "character", na.strings = "", encoding = "UTF-8")
}
parties <- read_table("data-raw/parties.csv")
seats <- read_table("data-raw/seats.csv")
parties$lineage[is.na(parties$lineage)] <- parties$party[is.na(parties$lineage)]
stopifnot(!anyNA(parties[names(parties) != "colour"]), !anyDuplicated(parties$party_list))

figures <- c("electorate", "voters", "valid_votes", "blank_votes", "null_votes")
key <- c("record_type", "province_code", "municipality_code", "district_code", "section_code", "station")

read_csv <- function(path, columns) {
  header <- names(utils::read.csv(path, nrows = 1, check.names = FALSE, encoding = "UTF-8"))
  utils::read.csv(path, check.names = FALSE, na.strings = "", encoding = "UTF-8",
                  colClasses = ifelse(header %in% columns, "character", "NULL"))
}

# One election: `records`, a row per station or CERA record, and `votes`, an
# integer matrix with a row per record and a column per party list. A missing
# value in `votes` is a list that did not stand in the province or, if the
# province has votes for it elsewhere, an unknown figure.
read_election <- function(election) {
  tmp <- tempfile()
  on.exit(unlink(tmp, recursive = TRUE))
  files <- utils::unzip(
    file.path(folder, sprintf("andalusia-parliament-%d.zip", election)),
    sprintf("elections/5-%d/results_%s.csv.gz", election, c("wide", "long")), exdir = tmp
  )
  # The long table leaves out the records without a vote count, and the wide one
  # writes a zero for lists that did not stand: records come from the wide table
  # and votes from the long one.
  wide <- read_csv(files[grepl("wide", files)], c(
    key, "district_name", "quality_status", "quality_issues", "correction", "official_check", figures
  ))
  long <- read_csv(files[grepl("long", files)], c(key, "party_list", "votes"))

  int <- function(x) as.integer(x)
  cera <- wide$record_type == "cera"
  code <- function(format, ...) ifelse(cera, NA, sprintf(format, ...))
  p <- int(wide$province_code)
  m <- int(wide$municipality_code)
  d <- int(wide$district_code)
  note <- wide$correction
  note[is.na(note)] <- wide$official_check[is.na(note)]
  note[is.na(note)] <- wide$quality_issues[is.na(note)]
  records <- data.frame(
    province_code = sprintf("%02d", p),
    municipality_code = code("%02d%03d", p, m),
    district_code = code("%02d%03d%02d", p, m, d),
    section_code = code("%02d%03d%02d%03d", p, m, d, int(wide$section_code)),
    station = ifelse(cera, NA, wide$station),
    lapply(wide[figures], int),
    quality_status = factor(wide$quality_status),
    quality_note = note
  )

  lists <- sort(unique(long$party_list), method = "radix")
  votes <- matrix(NA_integer_, nrow(wide), length(lists), dimnames = list(NULL, lists))
  row <- match(do.call(paste, long[key]), do.call(paste, wide[key]))
  votes[cbind(row, match(long$party_list, lists))] <- int(long$votes)
  # Official zero: every list of the province has zero votes in the station.
  for (i in which(records$quality_status == "official_zero")) {
    stands <- colSums(!is.na(votes[records$province_code == records$province_code[i], ])) > 0
    votes[i, stands] <- 0L
  }

  # The source answers the CERA requests of 1982 with empty records.
  keep <- !(cera & is.na(records$voters))
  records <- records[keep, ]
  votes <- votes[keep, ]
  cera <- cera[keep]
  names <- wide$district_name[keep]
  stopifnot(!anyNA(records[figures]), !anyNA(records$quality_status))

  order <- order(records$section_code, records$station, records$province_code, method = "radix")
  names <- data.frame(election = election, code = records$municipality_code, name = names)
  list(records = `rownames<-`(records[order, ], NULL), votes = votes[order, ],
       names = unique(names[!cera, ]))
}

elections <- vapply(catalog$elections, function(e) as.integer(e$election), 0L)
read <- parallel::mclapply(elections, read_election, mc.cores = 4)
names(read) <- elections %/% 100L

# Municipalities --------------------------------------------------------------
# SIEL writes municipality names in capitals, often without accents. District
# names, such as "Alcalá de los Gazules 01", are well written in most elections:
# the latest one that is not in capitals is used.
names <- do.call(rbind, lapply(read, `[[`, "names"))
names$name <- sub(" *[0-9]+$", "", names$name)
names <- names[names$name != toupper(names$name), ]
names <- names[order(names$code, -names$election), ]
municipalities <- names[!duplicated(names$code), c("code", "name")]
rownames(municipalities) <- NULL
# Three names that the source spells differently from the INE.
municipalities$name[match(c("04026", "04039", "04057"), municipalities$code)] <-
  c("Benínar", "Darrical", "Laujar de Andarax")
codes <- unique(unlist(lapply(read, function(e) e$records$municipality_code)))
stopifnot(setequal(municipalities$code, codes[!is.na(codes)]))

provinces <- data.frame(
  code = c("04", "11", "14", "18", "21", "23", "29", "41"),
  name = c("Almería", "Cádiz", "Córdoba", "Granada", "Huelva", "Jaén", "Málaga", "Sevilla")
)

# Elections and party lists ---------------------------------------------------
days <- vapply(catalog$elections, function(e) as.integer(sub(" .*", "", e$label)), 0L)
status <- function(e, values) sum(e$records$quality_status %in% values & !is.na(e$records$station))
andalusia_elections <- data.frame(
  year = elections %/% 100L,
  date = as.Date(sprintf("%d-%02d-%02d", elections %/% 100L, elections %% 100L, days)),
  stations = vapply(read, function(e) sum(!is.na(e$records$station)), 0L),
  corrected_stations = vapply(read, status, 0L, "corrected"),
  flagged_stations = vapply(read, status, 0L, c("inconsistent", "incomplete")),
  cera = vapply(read, function(e) anyNA(e$records$station), NA),
  row.names = NULL
)
declared <- vapply(catalog$elections, function(e) as.integer(e$stations), 0L)
stopifnot(identical(andalusia_elections$stations, declared))

andalusia_parties <- do.call(rbind, lapply(names(read), function(y) {
  votes <- read[[y]]$votes
  won <- seats[seats$year == y, ]
  won <- tapply(as.integer(won$seats), factor(won$party_list, colnames(votes)), sum, default = 0L)
  i <- match(colnames(votes), parties$party_list)
  data.frame(year = as.integer(y), parties[i, c("party", "party_name", "lineage", "colour", "party_list")],
             votes = as.integer(colSums(votes, na.rm = TRUE)), seats = as.vector(won))
}))
andalusia_parties <- andalusia_parties[order(andalusia_parties$year, -andalusia_parties$votes), ]
rownames(andalusia_parties) <- NULL
stopifnot(
  !anyNA(andalusia_parties[names(andalusia_parties) != "colour"]),
  setequal(parties$party_list, andalusia_parties$party_list),
  all(tapply(andalusia_parties$seats, andalusia_parties$year, sum) == 109L),
  # Within an election a party has a single name, and a party a single lineage
  # and colour.
  !anyDuplicated(unique(andalusia_parties[c("year", "party", "party_name")])[c("year", "party")]),
  !anyDuplicated(unique(parties[c("party", "lineage", "colour")])$party)
)

# Seats, as a province by list matrix aligned with the columns of `votes`.
results <- lapply(names(read), function(y) {
  e <- read[[y]]
  won <- matrix(0L, nrow(provinces), ncol(e$votes), dimnames = list(provinces$code, colnames(e$votes)))
  s <- seats[seats$year == y, ]
  won[cbind(s$province_code, s$party_list)] <- as.integer(s$seats)
  list(records = e$records, votes = e$votes, seats = won)
})
names(results) <- paste0("results_", names(read))
invisible(list2env(results, environment()))

save(andalusia_elections, file = "data/andalusia_elections.rda", version = 3, compress = "xz")
save(andalusia_parties, file = "data/andalusia_parties.rda", version = 3, compress = "xz")
save(list = c("provinces", "municipalities", names(results)),
     file = "R/sysdata.rda", version = 3, compress = "xz")
writeLines(catalog$version, "data-raw/edition.txt")
