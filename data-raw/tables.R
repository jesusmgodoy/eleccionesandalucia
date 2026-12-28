# Builds data/*.rda and R/sysdata.rda from a data edition.
# Usage, from the package folder:
#   Rscript data-raw/tables.R <folder with the files of the edition>
# When a new data edition is published, run it again and bump the version.

folder <- commandArgs(TRUE)[1]
catalog <- jsonlite::fromJSON(file.path(folder, "catalog.json"), simplifyVector = FALSE)

elections <- catalog$elections[order(vapply(catalog$elections, function(e) e$election, 0))]
text <- function(name) vapply(elections, function(e) e[[name]], "")
count <- function(statuses) {
  vapply(elections, function(e) as.integer(sum(0L, unlist(e$station_quality[statuses]))), 0L)
}
election <- vapply(elections, function(e) as.integer(e$election), 0L)
year <- election %/% 100L
month <- election %% 100L
day <- as.integer(sub(" .*", "", text("label")))

andalusia_elections <- data.frame(
  year = year,
  month = month,
  date = as.Date(sprintf("%d-%02d-%02d", year, month, day)),
  stations = vapply(elections, function(e) as.integer(e$stations), 0L),
  corrected_stations = count("corrected"),
  flagged_stations = count(c("inconsistent", "incomplete"))
)
stopifnot(!anyDuplicated(year))

files <- data.frame(year = year, election = election, url = text("url"), sha256 = text("sha256"))
edition <- catalog$version

read <- function(election, columns) {
  zip <- file.path(folder, sprintf("andalusia-parliament-%d.zip", election))
  tmp <- tempfile()
  on.exit(unlink(tmp, recursive = TRUE))
  path <- utils::unzip(zip, sprintf("elections/5-%d/results_long.csv.gz", election), exdir = tmp)
  utils::read.csv(path, check.names = FALSE, na.strings = "", encoding = "UTF-8",
                  colClasses = "character")[columns]
}

# Municipalities that SIEL leaves without a name: taken from their district.
latest <- unique(read(max(election), c("record_type", "province_code", "municipality_code",
                                       "municipality_name", "district_name")))
latest <- latest[latest$record_type == "station" & is.na(latest$municipality_name), ]
unnamed_municipalities <- unique(data.frame(
  code = sprintf("%02d%03d", as.integer(latest$province_code), as.integer(latest$municipality_code)),
  name = sub(" [0-9]+$", "", latest$district_name)
))
stopifnot(!anyDuplicated(unnamed_municipalities$code))
rownames(unnamed_municipalities) <- NULL

# Party lists ----------------------------------------------------------------
lists <- do.call(rbind, lapply(election, function(k) {
  d <- read(k, c("party_list", "votes"))
  v <- tapply(as.numeric(d$votes), d$party_list, sum)
  data.frame(year = k %/% 100L, party_list = names(v), votes = as.vector(v))
}))
Encoding(lists$party_list) <- "UTF-8"

# "ACRONYM - NAME", except when the acronym itself contains a dash.
acronyms_with_dash <- c("ANDALUCISTAS - PA", "RECORTES CERO - IZQP", "RECORTES CERO - M+J - GV")
lists$acronym <- sub(" - .*", "", lists$party_list)
for (a in acronyms_with_dash) {
  lists$acronym[startsWith(lists$party_list, paste0(a, " - "))] <- a
}
lists$party_name <- substring(lists$party_list, nchar(lists$acronym) + 4L)
lists$party_name <- gsub('"', "", lists$party_name, fixed = TRUE)

# party: joins the spellings of one party and separates the acronyms shared by
# different ones. It does not join coalitions or successor parties.
# Nación Andaluza is "N.A." so that it is not read as a missing value.
spellings <- list(
  "PP" = "P.P.", "PSOE-A" = "PSOE de A", "Cs" = "C's", "UPyD" = "UPYD",
  "PCPA" = "P.C.P.A.", "PCOE" = "P.C.O.E.", "N.A." = "NA", "PSDA" = "P.S.D.A.",
  "IR" = "I.R.", "PNdeA" = "P.N.de A.", "PCE (ML)" = "PCE-(M.L.)",
  "FE de las JONS" = "FE-JONS", "EB" = c("Eb", "ESCAÑOS EN BLANCO"),
  "PUM+J" = "MUNDO+JUSTO", "IA" = "IAN", "LOS VERDES" = "VERDES",
  "LA FALANGE" = "FE", "CONECTA" = "ConecAnd",
  "ADELANTE ANDALUCÍA" = "ADELANTE ANDALUCÍA-ANDALUCISTAS",
  "RECORTES CERO" = paste("RECORTES CERO", c("ALMERÍA", "CÓRDOBA", "GRANADA", "HUELVA", "JAÉN", "MÁLAGA", "SEVILLA"))
)
stopifnot(all(unlist(spellings) %in% lists$acronym))
lists$party <- lists$acronym
for (p in names(spellings)) lists$party[lists$acronym %in% spellings[[p]]] <- p
lists$party[lists$acronym == "PSA" & lists$year == 1982] <- "PSA-PA"
lists$party[lists$acronym == "ADELANTE ANDALUCÍA" & lists$year == 2018] <- "ADELANTE ANDALUCÍA (2018)"

andalusia_parties <- lists[order(lists$year, -lists$votes),
                           c("year", "party", "acronym", "party_name", "party_list", "votes")]
rownames(andalusia_parties) <- NULL
for (v in c("party", "acronym", "party_name", "party_list")) {
  andalusia_parties[[v]] <- enc2utf8(andalusia_parties[[v]])
}

save(andalusia_elections, file = "data/andalusia_elections.rda", version = 3, compress = "xz")
save(andalusia_parties, file = "data/andalusia_parties.rda", version = 3, compress = "xz")
save(files, edition, unnamed_municipalities, file = "R/sysdata.rda", version = 3, compress = "xz")
