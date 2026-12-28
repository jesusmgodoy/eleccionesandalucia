# Download and cache. Each election is downloaded once, checked against its
# SHA-256 and stored already parsed (under half a MB), in one folder per edition.

cache_folder <- function() {
  getOption(
    "eleccionesandalucia.cache",
    tools::R_user_dir("eleccionesandalucia", "cache")
  )
}

#' Delete the downloaded data
#'
#' The package keeps every election it downloads, so that it is not downloaded
#' again. This function deletes those files. Files of earlier data editions are
#' deleted automatically when a new version of the package downloads an
#' election.
#'
#' @return The path of the folder, invisibly.
#' @export
#' @examplesIf interactive()
#' andalusia_clear_cache()
andalusia_clear_cache <- function() {
  folder <- cache_folder()
  unlink(cached_editions(folder), recursive = TRUE)
  invisible(folder)
}

# Only the folders that the package creates: the option may point to a folder
# that also holds the user's own files.
cached_editions <- function(folder) {
  list.files(folder, pattern = "^data-[0-9]{4}-[0-9]{2}-[0-9]{2}$", full.names = TRUE)
}

load_election <- function(year) {
  file <- files[files$year == year, ]
  folder <- file.path(cache_folder(), edition)
  rds <- file.path(folder, paste0(file$election, ".rds"))
  if (file.exists(rds)) {
    results <- tryCatch(readRDS(rds), error = function(e) NULL)
    if (!is.null(results)) return(results)
  }

  zip <- tempfile(fileext = ".zip")
  on.exit(unlink(zip))
  download(file$url, zip, year)
  if (!identical(digest::digest(file = zip, algo = "sha256"), file$sha256)) {
    stop("The file downloaded for ", year, " does not match its SHA-256. ",
         "Please try again.", call. = FALSE)
  }
  results <- read_zip(zip)

  dir.create(folder, recursive = TRUE, showWarnings = FALSE)
  editions <- cached_editions(cache_folder())
  unlink(editions[basename(editions) != edition], recursive = TRUE)
  # Written aside and then renamed, so an interruption never leaves half a file.
  partial <- tempfile(tmpdir = folder)
  saveRDS(results, partial)
  file.rename(partial, rds)
  results
}

download <- function(url, target, year) {
  message("Downloading the ", year, " election...")
  previous <- options(timeout = max(600, getOption("timeout")))
  on.exit(options(previous))
  fail <- function(e) {
    stop("Could not download the data for ", year,
         ". Check your internet connection.\n", conditionMessage(e), call. = FALSE)
  }
  tryCatch(
    utils::download.file(url, target, mode = "wb", quiet = TRUE),
    error = fail, warning = fail
  )
}
