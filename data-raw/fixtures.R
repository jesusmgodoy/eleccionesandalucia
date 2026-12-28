# Cuts a few municipalities out of a data edition for the tests.
# Usage: Rscript data-raw/fixtures.R <folder with the files of the edition>
folder <- normalizePath(commandArgs(TRUE)[1])
target <- normalizePath("tests/testthat/fixtures")
cuts <- list(
  # A section of Écija with more voters than electors, and CERA without data
  "198205" = c("41|39|1|4", "41||"),
  # An official zero in Granada and an incomplete station in Archidona (Málaga)
  "198606" = c("18|", "29|17|"),
  # A municipality the source leaves unnamed (Cuevas Bajas), and "P.P." (Málaga)
  # next to "PP" (Córdoba)
  "200803" = c("29|47|", "29||", "14|1|", "14||")
)
tables <- c("results_wide.csv.gz", "results_long.csv.gz")
for (k in names(cuts)) {
  tmp <- tempfile()
  dir.create(tmp)
  utils::unzip(file.path(folder, sprintf("andalusia-parliament-%s.zip", k)), exdir = tmp)
  inside <- file.path("elections", paste0("5-", k), tables)
  for (path in file.path(tmp, inside)) {
    d <- utils::read.csv(path, check.names = FALSE, colClasses = "character", encoding = "UTF-8")
    key <- paste(d$province_code, d$municipality_code, d$district_code, d$section_code, "", sep = "|")
    d <- d[Reduce(`|`, lapply(cuts[[k]], function(cut) startsWith(key, cut))), ]
    if (k == "198606") {
      # Of Granada, only the first municipality with an official zero
      if (basename(path) == tables[1]) {
        granada <- d$municipality_code[d$quality_status == "official_zero"][1]
      }
      d <- d[d$province_code == "29" | d$municipality_code == granada, ]
    }
    con <- gzfile(path, "w", encoding = "UTF-8")
    utils::write.csv(d, con, row.names = FALSE, na = "")
    close(con)
  }
  zip <- file.path(target, paste0(k, ".zip"))
  unlink(zip)
  previous <- setwd(tmp)
  utils::zip(zip, inside, flags = "-qX")
  setwd(previous)
}
