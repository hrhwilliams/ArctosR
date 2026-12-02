library(ArctosR)

new_temp_dir <- function() {
  dir <- tempfile()
  dir.create(dir)
  dir
}

test_that("save_response_csv writes the records and metadata without the API key", {
  local_mocked_bindings(perform_request = function(...) fixture_response("test_request_no_cols"))
  old_wd <- setwd(new_temp_dir())
  on.exit(setwd(old_wd), add = TRUE)

  query <- get_records(guid_prefix = "MSB:Mamm", api_key = "SECRET-KEY-123", limit = 50)
  save_response_csv(query, "canis")

  testthat::expect_equal(nrow(read.csv("canis.csv")), 50)
  metadata <- paste(readLines("canis.json"), collapse = "\n")
  testthat::expect_match(metadata, "guid_prefix", fixed = TRUE)
  testthat::expect_no_match(metadata, "SECRET-KEY-123", fixed = TRUE)
})

test_that("save_response_csv can skip the metadata file", {
  local_mocked_bindings(perform_request = function(...) fixture_response("test_request_no_cols"))
  old_wd <- setwd(new_temp_dir())
  on.exit(setwd(old_wd), add = TRUE)

  query <- get_records(guid_prefix = "MSB:Mamm", api_key = "KEY")
  save_response_csv(query, "canis.csv", with_metadata = FALSE)

  testthat::expect_true(file.exists("canis.csv"))
  testthat::expect_false(file.exists("canis.json"))
})

test_that("save_response_csv writes tables nested and reads back the same", {
  local_mocked_bindings(perform_request = function(...) fixture_response("test_request_with_cols"))
  path <- file.path(new_temp_dir(), "wolves.csv")

  query <- get_records(guid_prefix = "MSB:Mamm", api_key = "KEY",
                       columns = list("guid", "parts", "partdetail"))
  save_response_csv(query, path, with_metadata = FALSE)

  header <- names(read.csv(path, check.names = FALSE))
  testthat::expect_true(all(c("partdetail.part_name", "partdetail.condition") %in% header))
  testthat::expect_false("partdetail" %in% header)

  expand_column(query, "partdetail")
  expected <- response_data(query)
  df <- import_csv(path)
  testthat::expect_equal(df$guid, expected$guid)
  for (i in seq_len(nrow(df))) {
    testthat::expect_equal(df$partdetail[[i]]$part_name, expected$partdetail[[i]]$part_name)
  }
})

test_that("save_response_csv can write tables as the JSON Arctos sent", {
  local_mocked_bindings(perform_request = function(...) fixture_response("test_request_with_cols"))
  path <- file.path(new_temp_dir(), "wolves.csv")

  query <- get_records(guid_prefix = "MSB:Mamm", api_key = "KEY",
                       columns = list("guid", "parts", "partdetail"))
  save_response_csv(query, path, expand_json = FALSE, with_metadata = FALSE)

  testthat::expect_true(all(startsWith(read.csv(path)$partdetail, "[")))
})

test_that("saving or expanding empty records errors", {
  records <- Records$new(NULL, "tbl")

  testthat::expect_error(records$save_csv(tempfile()), "No data to export")
  testthat::expect_error(records$expand_col("parts"), "No data to expand")
})

test_that("a saved query reads back with the same records", {
  local_mocked_bindings(perform_request = function(...) fixture_response("test_request_no_cols"))

  query <- get_records(guid_prefix = "MSB:Mamm", api_key = "KEY", limit = 50)
  path <- tempfile(fileext = ".rds")
  save_response_rds(query, path)

  testthat::expect_equal(response_data(read_response_rds(path)), response_data(query))
})
