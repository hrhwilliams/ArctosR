library(ArctosR)

write_csv_text <- function(lines) {
  path <- tempfile(fileext = ".csv")
  writeLines(lines, path)
  path
}

# Two records the way the portal writes them. The first has two parts, the
# first part with two attributes, and one relation; the second has nothing in
# either nested column. `partdetail` spans three lines on the first record.
PORTAL_CSV <- c(
  "guid,relations.relationship,relations.related_guid,country,partdetail.part_id,partdetail.part_name,partdetail.part_attributes.attribute_type,partdetail.part_attributes.attribute_value",
  "MSB:Mamm:1,host of,MSB:Para:9,Mongolia,11,skin,preservation,dry",
  ",,,,,,remark,torn",
  ",,,,12,skull,,",
  "MSB:Mamm:2,,,Canada,,,,"
)

test_that("import_csv gives one row per record with nested tables", {
  df <- import_csv(write_csv_text(PORTAL_CSV))

  expect_equal(df$guid, c("MSB:Mamm:1", "MSB:Mamm:2"))
  expect_equal(names(df), c("guid", "relations", "country", "partdetail"))
  expect_equal(df$country, c("Mongolia", "Canada"))

  expect_equal(df$relations[[1]],
               data.frame(relationship = "host of", related_guid = "MSB:Para:9"))
  parts <- df$partdetail[[1]]
  expect_equal(parts$part_id, c(11L, 12L))
  expect_equal(parts$part_name, c("skin", "skull"))
  expect_equal(parts$part_attributes[[1]],
               data.frame(attribute_type = c("preservation", "remark"),
                          attribute_value = c("dry", "torn")))
  expect_equal(nrow(parts$part_attributes[[2]]), 0)
})

test_that("a record with nothing in a nested column gets a table with no rows", {
  df <- import_csv(write_csv_text(PORTAL_CSV))

  expect_equal(nrow(df$relations[[2]]), 0)
  expect_equal(names(df$relations[[2]]), c("relationship", "related_guid"))
  expect_equal(nrow(df$partdetail[[2]]), 0)
})

test_that("a table inside a table is written with the same layout it is read from", {
  records <- Records$new(data.frame(
    guid = c("MSB:Mamm:1", "MSB:Mamm:2"),
    partdetail = c(
      '[{"part_name":"skin","part_attributes":[{"attribute_type":"preservation","attribute_value":"dry"},{"attribute_type":"remark","attribute_value":"torn"}]},{"part_name":"skull","part_attributes":null}]',
      ""
    )
  ), "tbl")
  path <- tempfile(fileext = ".csv")
  records$save_csv(path)

  testthat::expect_equal(readLines(path), c(
    '"guid","partdetail.part_name","partdetail.part_attributes.attribute_type","partdetail.part_attributes.attribute_value"',
    '"MSB:Mamm:1","skin","preservation","dry"',
    ',,"remark","torn"',
    ',"skull",,',
    '"MSB:Mamm:2",,,'
  ))
  df <- import_csv(path)
  testthat::expect_equal(df$partdetail[[1]]$part_attributes[[1]]$attribute_value, c("dry", "torn"))
  testthat::expect_equal(nrow(df$partdetail[[2]]), 0)
})

test_that("a portal download written back out gives the same lines", {
  file <- system.file("extdata", "portal_ticks.csv", package = "ArctosR")
  lines <- read.csv(file, colClasses = "character", na.strings = "", check.names = FALSE)
  lines[] <- lapply(lines, type.convert, as.is = TRUE)

  written <- to_csv_layout(import_csv(file))$lines

  testthat::expect_equal(written, lines, ignore_attr = TRUE)
})

test_that("the bundled portal download reads as one row per Amblyomma record", {
  df <- import_csv(system.file("extdata", "portal_ticks.csv", package = "ArctosR"))

  expect_equal(nrow(df), 220)
  expect_false(anyDuplicated(df$guid) > 0)
  expect_true(all(vapply(df$events, is.data.frame, logical(1))))
  expect_type(df$events[[1]]$dec_lat, "double")
})
