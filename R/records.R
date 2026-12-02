# ArctosR
# Copyright (C) 2024-2025  Harlan Williams
#
# This program is free software: you can redistribute it and/or modify
# it under the terms of the GNU General Public License as published by
# the Free Software Foundation, either version 3 of the License, or
# (at your option) any later version.
#
# This program is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU General Public License for more details.
#
# You should have received a copy of the GNU General Public License
# along with this program.  If not, see <http://www.gnu.org/licenses/>.

#' @title Records
#' @description A (possibly nested) data frame of records returned by a static
#' set of query and result parameters
#'
#' @import R6
#' @importFrom jsonlite toJSON
#' @importFrom jsonlite fromJSON
#' @importFrom jsonlite validate
#' @export
Records <- R6::R6Class("Records",
  public = list(
    df = NULL,
    initialize = function(df, tbl) {
      private$tbl <- tbl
      private$raw <- df
      self$df <- df
    },
    append = function(other) {
      private$raw <- rbind(private$raw, other$raw_df)
      private$refresh()
    },

    #' @description Writes the records to a CSV file. Every column of JSON
    #' tables is written in the nested layout \code{\link{import_csv}} reads,
    #' unless `expand_json` is FALSE, which writes the JSON directly.
    #'
    #' @param file_path (`string`)
    #' @param expand_json (`logical`)
    save_csv = function(file_path, expand_json = TRUE) {
      file_ext <- file_extension(file_path)
      if (is.null(file_ext) || tolower(file_ext) != "csv") {
        file_path <- paste(file_path, "csv", sep = ".")
      }

      if (is.null(self$df)) {
        stop("No data to export.")
      }

      lines <- if (expand_json) to_csv_layout(parse_json_tables(private$raw))$lines else private$raw
      write_csv(lines, file_path, row.names = FALSE, na = "")
    },

    #' @description Expand a column of nested JSON tables in the response to a
    #' list of dataframes.
    #'
    #' @param col (`string`)
    expand_col = function(column) {
      if (is.null(private$raw)) {
        stop("No data to expand")
      }

      if (is.null(private$raw[[column]])) {
        stop("No such column")
      }

      private$expanded <- union(private$expanded, column)
      private$refresh()
    }
  ),
  active = list(
    records = function() {
      return(nrow(self$df))
    },
    column_names = function() {
      return(colnames(self$df))
    },
    table_id = function() {
      return(private$tbl)
    },
    raw_df = function() {
      return(private$raw)
    }
  ),
  private = list(
    raw = NULL,
    expanded = character(0),
    tbl = NULL,
    refresh = function() {
      df <- private$raw
      for (column in private$expanded) {
        df[[column]] <- lapply(df[[column]], function(j) {
          if (!validate(j)) {
            return(NULL)
          } else {
            fromJSON(j, simplifyDataFrame = TRUE)
          }
        })
      }
      self$df <- df
    }
  )
)
