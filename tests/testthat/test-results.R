area <- list(
  region = "year",
  province = "province_code",
  municipality = "municipality_code",
  district = "district_code",
  section = "section_code",
  station = c("section_code", "station")
)
total <- function(x, by) c(tapply(x, by, sum, na.rm = TRUE))

test_that("the results are those of the official gazette", {
  # BOJA 108/2026, 132/2022 and 248/2018.
  r <- andalusia_results(2026)
  expect_equal(r$party[1:5], c("PP", "PSOE-A", "VOX", "Adelante Andalucía", "PorA"))
  expect_equal(r$votes[1:5], c(1744728, 955584, 580293, 403560, 266213))
  expect_equal(r$seats[1:5], c(53, 28, 15, 8, 5))

  t <- andalusia_turnout(2026, cera = "exclude")
  expect_equal(t$electorate, 6510871)
  expect_equal(andalusia_turnout(2026)$voters, 4244414)

  seats <- function(year) with(subset(andalusia_results(year), seats > 0), setNames(seats, party))
  expect_equal(seats(2022), c(PP = 58, "PSOE-A" = 30, VOX = 14, PorA = 5, "Adelante Andalucía" = 2))
  expect_equal(seats(2018), c("PSOE-A" = 33, PP = 26, Cs = 21, "Adelante Andalucía (2018)" = 17, VOX = 12))
})

test_that("the seats follow from the votes", {
  # D'Hondt method, with a threshold of 3% of the valid votes of the province.
  dhondt <- function(votes, valid, seats) {
    votes[votes < 0.03 * valid] <- 0
    quotients <- outer(votes, seq_len(seats), "/")
    rowSums(quotients >= sort(quotients, decreasing = TRUE)[seats])
  }
  r <- andalusia_results(level = "province", by = "party_list")
  t <- andalusia_turnout(level = "province")
  r$valid <- t$valid_votes[match(paste(r$year, r$province_code), paste(t$year, t$province_code))]
  provinces <- split(r, paste(r$year, r$province_code))
  expect_length(provinces, 13 * 8)
  differ <- Filter(function(p) {
    any(dhondt(p$votes, p$valid[1], sum(p$seats)) != p$seats)
  }, provinces)
  # In Almería in 1990 the official count gave the last seat to the PSOE-A; in
  # the sum of the polling stations, the PP is two votes ahead for it.
  expect_named(differ, "1990 04")
  expect_true(all(total(r$seats, r$year) == 109))
})

test_that("every level adds up to the same totals", {
  whole <- andalusia_results(cera = "exclude")
  whole <- total(whole$votes, whole$year)
  for (level in names(area)) {
    r <- andalusia_results(c(1982, 1986, 2026), level, cera = "exclude")
    t <- andalusia_turnout(c(1982, 1986, 2026), level, cera = "exclude")
    expect_equal(total(r$votes, r$year), whole[c("1982", "1986", "2026")], info = level)
    expect_equal(total(t$voters, t$year), c("1982" = 2853298, "1986" = 3407928, "2026" = 4222831),
                 info = level)
    # One row per area, or per area and party.
    expect_false(anyDuplicated(t[c("year", area[[level]])]) > 0, info = level)
    expect_false(anyDuplicated(r[c("year", area[[level]], "party")]) > 0, info = level)
    # Both functions return the same areas in the same order.
    expect_equal(unique(do.call(paste, r[c("year", area[[level]])])),
                 do.call(paste, t[c("year", area[[level]])]), info = level)
  }
})

test_that("the ways of grouping parties add up to the same votes and seats", {
  list <- andalusia_results(by = "party_list")
  party <- andalusia_results()
  lineage <- andalusia_results(by = "lineage")
  for (column in c("votes", "seats")) {
    expect_equal(total(party[[column]], party$year), total(list[[column]], list$year))
    expect_equal(total(lineage[[column]], lineage$year), total(list[[column]], list$year))
  }
  expect_equal(party$lineage[party$party == "PorA"], c("IU", "IU"))
  expect_equal(sum(lineage$lineage == "PP"), 13)
  expect_equal(sum(lineage$lineage == "IU"), 13)
  # The two spellings of 2008 are one party.
  expect_equal(sum(list$party == "PP" & list$year == 2008), 2)
  expect_equal(sum(party$party == "PP" & party$year == 2008), 1)
})

test_that("votes from abroad are the difference between including them or not", {
  for (level in c("region", "province")) {
    with <- andalusia_turnout(2022, level)
    without <- andalusia_turnout(2022, level, cera = "exclude")
    only <- andalusia_turnout(2022, level, cera = "only")
    expect_equal(with$voters, without$voters + only$voters)
    expect_equal(with$electorate, without$electorate + only$electorate)
    expect_equal(only$stations, rep(0L, nrow(only)))
  }
  expect_named(andalusia_results(2022), c("year", "party", "party_name", "lineage", "colour",
                                          "votes", "share", "seats"))
  expect_named(andalusia_results(2022, cera = "exclude"),
               c("year", "party", "party_name", "lineage", "colour", "votes", "share"))
  expect_equal(andalusia_turnout(1982), andalusia_turnout(1982, cera = "exclude"))
  expect_equal(andalusia_turnout(cera = "only")$year, setdiff(andalusia_elections$year, 1982))
  expect_error(andalusia_results(1982, cera = "only"), "1982")
  expect_error(andalusia_results(2022, "section", cera = "only"), "only known by province")
})

test_that("a zero, an unknown figure and a party that did not stand are different", {
  # Jaén Merece Más only stood in Jaén.
  r <- andalusia_results(2026, "province")
  expect_equal(r$province[r$party == "JM+"], "Jaén")

  r <- andalusia_results(1986, "station")
  unknown <- r[is.na(r$votes), ]
  expect_equal(nrow(unique(unknown[c("section_code", "station")])), 4)
  expect_true(all(is.na(unknown$share)))
  expect_true(any(r$votes == 0, na.rm = TRUE))

  # Stations without any vote: zeros, and no percentage.
  t <- andalusia_turnout(2022, "station")
  zero <- t[t$quality_status == "official_zero", ]
  expect_equal(nrow(zero), 4)
  r <- andalusia_results(2022, "station")
  r <- r[paste(r$section_code, r$station) %in% paste(zero$section_code, zero$station), ]
  expect_true(all(r$votes == 0) && all(is.na(r$share)))
})

test_that("percentages are right", {
  t <- andalusia_turnout(2026, "municipality")
  expect_equal(t$turnout, 100 * t$voters / t$electorate)
  r <- andalusia_results(2026, "municipality")
  valid <- t$valid_votes[match(r$municipality_code, t$municipality_code)]
  expect_equal(r$share, 100 * r$votes / valid)
  blank <- 100 * t$blank_votes / t$valid_votes
  expect_equal(unname(total(r$share, r$municipality_code)), 100 - blank)
})

test_that("codes and names are complete and consistent", {
  t <- andalusia_turnout(level = "station")
  expect_equal(nrow(t), sum(andalusia_elections$stations))
  expect_match(t$municipality_code, "^(04|11|14|18|21|23|29|41)[0-9]{3}$")
  expect_match(t$section_code, "^[0-9]{10}$")
  expect_true(all(startsWith(t$municipality_code, t$province_code)))
  expect_true(all(startsWith(t$district_code, t$municipality_code)))
  expect_true(all(startsWith(t$section_code, t$district_code)))
  expect_false(anyNA(t[setdiff(names(t), c("turnout", "quality_note"))]))
  names <- unique(t[c("municipality_code", "municipality")])
  expect_false(anyDuplicated(names$municipality_code) > 0)
  expect_equal(names$municipality[names$municipality_code == "04902"], "El Ejido")
})

test_that("quality matches the summary of each election", {
  t <- andalusia_turnout(level = "station")
  flagged <- t$quality_status %in% c("inconsistent", "incomplete")
  expect_equal(unname(total(flagged, t$year)), andalusia_elections$flagged_stations)
  expect_equal(unname(total(t$quality_status == "corrected", t$year)),
               andalusia_elections$corrected_stations)
  expect_equal(andalusia_turnout()$flagged_stations, andalusia_elections$flagged_stations)
  expect_false(anyNA(t$quality_note[t$quality_status != "ok"]))
})

test_that("arguments are checked", {
  expect_error(andalusia_results(2024), "Years available: 1982")
  expect_error(andalusia_results(numeric()), "empty")
  expect_error(andalusia_results("last"), "last")
  expect_error(andalusia_results(2026, "city"), "station")
  expect_equal(andalusia_turnout("2026"), andalusia_turnout(2026))
  expect_equal(andalusia_turnout(c(2026, 1982, 2026))$year, c(1982, 2026))
})

test_that("the tables of elections and parties are consistent", {
  p <- andalusia_parties
  expect_false(anyNA(p[names(p) != "colour"]))
  expect_length(unique(p$party[is.na(p$colour)]), 9)
  expect_false(anyNA(p$colour[p$seats > 0]))
  expect_match(p$colour[!is.na(p$colour)], "^#[0-9A-F]{6}$")
  expect_equal(nrow(unique(p[c("party", "colour")])), length(unique(p$party)))
  l <- andalusia_results(by = "lineage")
  expect_equal(nrow(unique(l[c("lineage", "colour")])), length(unique(l$lineage)))
  expect_equal(unique(l$colour[l$lineage == "IU"]), p$colour[p$party == "PorA"][1])
  expect_false(anyDuplicated(p[c("year", "party_list")]) > 0)
  expect_equal(nrow(unique(p[c("party", "lineage")])), length(unique(p$party)))
  r <- andalusia_results(by = "party_list")
  key <- function(x) paste(x$year, x$party_list)
  expect_equal(p$votes[match(key(r), key(p))], r$votes)
  expect_equal(p$seats[match(key(r), key(p))], r$seats)
  expect_equal(format(andalusia_elections$date, "%Y"), as.character(andalusia_elections$year))
})
