# Fills a temporary cache with three trimmed elections (data-raw/fixtures.R), so
# that the public functions work without a network.
local_cache <- function(env = parent.frame()) {
  folder <- tempfile("cache")
  dir.create(file.path(folder, edition), recursive = TRUE)
  for (k in c("198205", "198606", "200803")) {
    saveRDS(read_zip(test_path("fixtures", paste0(k, ".zip"))),
            file.path(folder, edition, paste0(k, ".rds")))
  }
  previous <- options(eleccionesandalucia.cache = folder)
  do.call(on.exit, list(bquote({
    options(.(previous))
    unlink(.(folder), recursive = TRUE)
  }), add = TRUE), envir = env)
  folder
}

one_row_per <- function(table, columns) table[!duplicated(table[columns]), ]
