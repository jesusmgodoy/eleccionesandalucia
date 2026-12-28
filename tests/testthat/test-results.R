test_that("a station keeps its figures, codes and quality", {
  local_cache()
  ecija <- andalusia_stations(1982)
  expect_equal(unique(ecija$municipality_name), "ECIJA")
  expect_equal(unique(ecija$section_id), "4103901004")
  a <- ecija[ecija$station == "A", ]
  expect_equal(unique(a$electorate), 238L)
  expect_equal(unique(a$voters), 476L)
  expect_equal(unique(a$quality_status), "incomplete")
  expect_equal(a$votes[a$party == "PSOE-A"], 278L)
  expect_false(is.unsorted(-a$votes))
})

test_that("CERA only appears on request, as municipality 999", {
  local_cache()
  expect_false("999" %in% andalusia_stations(2008)$municipality_code)
  stations <- andalusia_stations(2008, cera = TRUE)
  cera <- stations[stations$municipality_code == "999", ]
  expect_setequal(cera$province_code, c("14", "29"))
  expect_true(all(is.na(cera$section_id)) && all(is.na(cera$station)))

  with <- andalusia_provinces(2008)
  without <- andalusia_provinces(2008, cera = FALSE)
  expect_equal(sum(with$votes) - sum(without$votes), sum(cera$votes))
  expect_equal(with$stations[1], without$stations[1])
})

test_that("unknown CERA votes stay NA, with a warning when adding up", {
  local_cache()
  cera <- subset(andalusia_stations(1982, cera = TRUE), municipality_code == "999")
  expect_equal(nrow(cera), 1L)
  expect_true(is.na(cera$votes) && is.na(cera$party) && is.na(cera$electorate))
  expect_warning(p <- andalusia_provinces(1982), "no CERA votes for 1982")
  expect_equal(sum(p$votes), sum(andalusia_stations(1982)$votes))
})

test_that("an official zero is zero; a missing vote count is NA", {
  local_cache()
  stations <- andalusia_stations(1986)
  zero <- stations[stations$quality_status == "official_zero", ]
  expect_gt(nrow(zero), 1L)
  expect_true(all(zero$votes == 0L))
  missing <- stations[stations$quality_status == "incomplete", ]
  expect_equal(unique(missing$municipality_name), "ARCHIDONA")
  expect_true(all(is.na(missing$votes)))

  archidona <- subset(andalusia_municipalities(1986), municipality_name == "ARCHIDONA")
  expect_equal(unique(archidona$flagged_stations), 1L)
  expect_false(anyNA(archidona$votes))
})

test_that("every level adds up to the same totals", {
  local_cache()
  stations <- andalusia_stations(1986)
  area <- c("province_code", "municipality_code", "district_code", "section_code")
  votes <- sum(stations$votes, na.rm = TRUE)
  electorate <- sum(one_row_per(stations, c(area, "station"))$electorate)
  levels <- list(
    list(andalusia_sections(1986), area),
    list(andalusia_municipalities(1986, districts = TRUE), area[1:3]),
    list(andalusia_municipalities(1986), area[1:2]),
    list(andalusia_provinces(1986, cera = FALSE), area[1])
  )
  for (level in levels) {
    expect_equal(sum(level[[1]]$votes, na.rm = TRUE), votes)
    expect_equal(sum(one_row_per(level[[1]], level[[2]])$electorate), electorate)
    expect_false(anyDuplicated(level[[1]][c(level[[2]], "acronym", "party_name")]) > 0)
  }
})

test_that("party joins the spellings used within one election", {
  local_cache()
  pp <- subset(andalusia_provinces(2008), party == "PP")
  expect_setequal(pp$acronym, c("PP", "P.P."))
  expect_setequal(pp$province_code, c("14", "29"))
})

test_that("municipalities the source leaves unnamed get a name", {
  local_cache()
  expect_true("CUEVAS BAJAS" %in% andalusia_municipalities(2008)$municipality_name)
  expect_false(anyNA(andalusia_municipalities(2008)$municipality_name))
})

test_that("several elections are stacked and repeated years are not duplicated", {
  local_cache()
  two <- andalusia_municipalities(c(1986, "2008", 1986))
  expect_equal(unique(two$year), c(1986L, 2008L))
  expect_equal(two, rbind(andalusia_municipalities(1986), andalusia_municipalities(2008)))
})

test_that("invalid arguments give a clear error", {
  expect_error(andalusia_stations(2020), "2020.*1982")
  expect_error(andalusia_stations("abc"), "abc")
  expect_error(andalusia_stations(NA), "NA")
  expect_error(andalusia_stations(numeric()), "available")
  expect_error(andalusia_stations(2022, cera = NA), "cera")
  expect_error(andalusia_municipalities(2022, districts = "yes"), "districts")
})
