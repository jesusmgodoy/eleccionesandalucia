# Reads the ZIP of an election into two tables:
#   records: one row per polling station or CERA record, with its turnout figures
#   votes:   one row per record and party list of its province
# The long table of the source leaves out records without a vote count, and the
# wide one writes a zero for lists that did not stand in the province. So the
# records come from the wide table and the votes from the long one.

source_key <- c("record_type", "province_code", "municipality_code",
                "district_code", "section_code", "station")

figures <- c("electorate", "voters", "abstentions", "valid_votes",
             "blank_votes", "null_votes", "party_list_votes")

read_zip <- function(zip) {
  folder <- tempfile()
  on.exit(unlink(folder, recursive = TRUE))
  contents <- utils::unzip(zip, list = TRUE)$Name
  tables <- vapply(c("results_wide.csv.gz", "results_long.csv.gz"), function(name) {
    utils::unzip(zip, contents[basename(contents) == name], exdir = folder)
  }, "")
  wide <- read_table(tables[[1]], c(
    source_key, "election", "province_name", "municipality_name",
    "quality_status", "quality_issues", "correction", "official_check", figures
  ))
  long <- read_table(tables[[2]], c(source_key, "party_list", "votes"))
  prepare(wide, long)
}

read_table <- function(path, columns) {
  header <- names(utils::read.csv(path, nrows = 1, check.names = FALSE, encoding = "UTF-8"))
  classes <- ifelse(header %in% columns, "character", "NULL")
  utils::read.csv(path, check.names = FALSE, colClasses = classes,
                  na.strings = "", encoding = "UTF-8")
}

prepare <- function(wide, long) {
  year <- as.integer(wide$election[1]) %/% 100L
  cera <- wide$record_type == "cera"
  note <- wide$correction
  note[is.na(note)] <- wide$official_check[is.na(note)]
  note[is.na(note)] <- wide$quality_issues[is.na(note)]

  records <- data.frame(
    year = year,
    month = as.integer(wide$election) %% 100L,
    province_code = pad(wide$province_code, 2),
    province_name = wide$province_name,
    municipality_code = pad(wide$municipality_code, 3),
    municipality_name = wide$municipality_name,
    district_code = pad(wide$district_code, 2),
    section_code = pad(wide$section_code, 3),
    station = wide$station,
    lapply(wide[figures], as.integer),
    quality_status = wide$quality_status,
    quality_note = note
  )

  # As in the files of the Ministry of the Interior, CERA is municipality 999.
  records$municipality_code[cera] <- "999"
  records$municipality_name[cera] <- "CERA"
  records$station[cera] <- NA
  unnamed <- is.na(records$municipality_name)
  records$municipality_name[unnamed] <- unnamed_municipalities$name[match(
    paste0(records$province_code, records$municipality_code)[unnamed],
    unnamed_municipalities$code
  )]

  votes <- data.frame(
    record = match(paste_columns(long[source_key]), paste_columns(wide[source_key])),
    list = match(long$party_list, party_lists(year)$party_list),
    votes = as.integer(long$votes)
  )
  stopifnot(!anyNA(votes$record), !anyNA(votes$list))

  # Official zero: every party list of the province has zero votes.
  zeros <- setdiff(which(records$quality_status == "official_zero"), votes$record)
  province <- records$province_code
  votes <- do.call(rbind, c(list(votes), lapply(zeros, function(i) {
    same_province <- province[votes$record] == province[i]
    data.frame(record = i, list = unique(votes$list[same_province]), votes = 0L)
  })))

  list(records = records, votes = votes)
}

# With the package name in front, so that it also works without library().
party_lists <- function(year) {
  all <- eleccionesandalucia::andalusia_parties
  all[all$year == year, ]
}

pad <- function(x, width) {
  ifelse(is.na(x), NA_character_, formatC(as.integer(x), width = width, flag = "0"))
}

paste_columns <- function(columns) do.call(paste, c(unname(columns), sep = "|"))
