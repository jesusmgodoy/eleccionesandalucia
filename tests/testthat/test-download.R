test_that("clearing the cache leaves other files alone", {
  folder <- local_cache()
  file.create(file.path(folder, "mine.txt"))
  dir.create(file.path(folder, "data-raw"))
  andalusia_clear_cache()
  expect_setequal(list.files(folder), c("mine.txt", "data-raw"))
})

test_that("an altered file is rejected and not stored", {
  folder <- tempfile("cache")
  previous <- options(eleccionesandalucia.cache = folder)
  on.exit(options(previous))
  local_mocked_bindings(download = function(url, target, year) writeLines("x", target))
  expect_error(load_election(2022), "SHA-256")
  expect_false(dir.exists(folder))
})

test_that("the error without a connection is clear", {
  expect_error(
    suppressMessages(download("http://127.0.0.1:9/no.zip", tempfile(), 2022)),
    "internet connection"
  )
})

test_that("the real 2022 download matches the official gazette in Sevilla", {
  skip_on_cran()
  skip_if_not(identical(Sys.getenv("ELECCIONES_TEST_NETWORK"), "true"),
              "ELECCIONES_TEST_NETWORK is not true")
  folder <- tempfile("cache")
  dir.create(file.path(folder, "data-2000-01-01"), recursive = TRUE)
  previous <- options(eleccionesandalucia.cache = folder)
  on.exit({
    options(previous)
    unlink(folder, recursive = TRUE)
  })
  expect_message(p <- andalusia_provinces(2022), "Downloading")
  expect_no_message(andalusia_provinces(2022))
  expect_equal(list.files(folder), edition) # the earlier edition is deleted

  # BOJA no. 132, 12 July 2022
  sevilla <- subset(p, province_code == "41")
  expect_equal(unique(sevilla$voters), 927838L)
  votes <- sevilla$votes[match(c("PP", "PSOE-A", "VOX"), sevilla$party)]
  expect_equal(votes, c(367561L, 243885L, 104759L))
})
