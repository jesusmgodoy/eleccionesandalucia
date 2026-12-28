test_that("party names are properly written", {
  names <- unique(andalusia_parties$party_name)
  expect_true(all(validUTF8(names)))
  expect_false(any(grepl("^ | $|  |\"", names)))
  # The only names in capitals are acronyms used as a name.
  expect_setequal(names[names == toupper(names) & nchar(names) > 1], c("EQUO", "VOX"))
})
