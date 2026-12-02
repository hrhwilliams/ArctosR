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

#' @importFrom jsonlite fromJSON
#' @importFrom curl handle_setheaders
#' @importFrom curl curl_fetch_memory
#' @importFrom curl curl_escape
#' @importFrom utils head
#' @importFrom utils tail
#' @importFrom utils read.csv
#' @importFrom utils type.convert

ARCTOS_URL <- "https://arctos.database.museum"
ARCTOS_API_URL <- "component/api/v2"
PACKAGE_API_KEY <- NULL # default package API key has been discontinued

WARN_MISSING_API_KEY <- "Your API key for Arctos is not currently registered.\nIf you have an API key from Arctos, please set it with the `set_api_key` function."

new_arctosr_handle <- function() {
  h <- curl::new_handle() |>
    handle_setheaders("User-Agent" = paste0("ArctosR/", utils::packageVersion("ArctosR")))
}

perform_request <- function(url) {
  raw <- curl_fetch_memory(url, handle = new_arctosr_handle())
  arctos_response(
    status_code = raw$status_code,
    type = raw$type,
    date_header = get_header(rawToChar(raw$headers), "Date: "),
    body = rawToChar(raw$content)
  )
}

arctos_response <- function(status_code, type, date_header, body) {
  is_json <- !is.null(type) && grepl("application/json", type, fixed = TRUE)
  list(
    status_code = status_code,
    type = type,
    arctos_timestamp = as.POSIXct(date_header, format = "%a, %d %b %Y %H:%M:%S GMT", tz = "GMT"),
    content = if (is_json) fromJSON(body, simplifyDataFrame = TRUE) else NULL
  )
}

build_url <- function(endpoint, queries = NULL) {
  if (is.null(queries)) {
    sprintf("%s/%s/%s", ARCTOS_URL, ARCTOS_API_URL, endpoint)
  } else {
    sprintf("%s/%s/%s?%s", ARCTOS_URL, ARCTOS_API_URL, endpoint, encode_params(queries))
  }
}

get_api_key <- function(callee_name, api_key) {
  if (is.null(api_key)) {
    api_key <- Sys.getenv("ARCTOSR_API_KEY")

    if (api_key == "") {
      stop(sprintf(
        "ARCTOSR_API_KEY is not set in your .Renviron.  Either set it with `usethis::edit_r_environ()`, or pass in your API key directly via the `api_key` parameter, e.g., as `%s(..., api_key=\"8acd28be-e559-485c-870e-374fa4a6730e\")`",
        callee_name
      ))
    }
  }

  return(api_key)
}

encode_list <- function(params, collapse) {
  qq <- c()

  for (i in 1:length(params)) {
    if (!is.null(names(params)) && nchar(names(params)[i]) > 0) {
      qq[i] <- paste(c(curl_escape(names(params)[i]), curl_escape(params[[i]])), collapse = "=")
    } else {
      qq[i] <- curl_escape(params[[i]])
    }
  }

  paste(qq, collapse = collapse)
}

encode_params <- function(params) {
  encode_list(params, "&")
}

file_extension <- function(file_path) {
  split <- unlist(strsplit(file_path, "[.]"))
  if (length(split) < 2) {
    return(NULL)
  }
  return(tail(split, n = 1))
}

get_header <- function(headers, search) {
  for (header in strsplit(headers, "\r\n", fixed = TRUE)[[1]]) {
    if (tolower(substr(header, 1, nchar(search))) == tolower(search)) {
      return(substr(header, nchar(search) + 1, nchar(header)))
    }
  }

  return(NULL)
}

is_class <- function(object, class) {
  return(class(object)[1] == class)
}

write_csv <- function(...) {
  utils::write.csv(...)
}

as_table <- function(columns, n) {
  structure(columns, class = "data.frame", row.names = seq_len(n))
}

# Nested fields belonging to a JSON-valued column named `prefix`
fields_under <- function(df, prefix) {
  head <- paste0(prefix, ".")
  cols <- names(df)[startsWith(names(df), head)]
  sub <- df[cols]
  names(sub) <- substring(cols, nchar(head) + 1)
  sub
}

# Fields that are not from JSON-valued columns
top_names <- function(names) {
  unique(sub("\\..*$", "", names))
}

# Builds a nested dataframe (dataframe containing dataframe-valued columns) from
# a CSV containing nested tables (by skipping rows for inner tables like so)
#
# guid        partdetail.part_name  partdetail.part_attributes.attribute_type
# MSB:Mamm:1  skin                  preservation
#                                   remark
#             skull
# MSB:Mamm:2
#
# Prefixed columns (e.g., partdetail.part_name) are combined into the nested dataframes
from_csv_layout <- function(d, group, n) {
  dotted <- grepl(".", names(d), fixed = TRUE)
  inner <- top_names(names(d)[dotted])
  own <- names(d)[!dotted]

  start <- rowSums(!is.na(d[own])) > 0
  rows <- d[start, own, drop = FALSE]
  rownames(rows) <- NULL

  if (length(inner) > 0) {
    row <- cumsum(start)
    belongs <- row > 0
    for (column in inner) {
      sub <- fields_under(d, column)[belongs, , drop = FALSE]
      rows[[column]] <- from_csv_layout(sub, row[belongs], nrow(rows))
    }
    rows <- rows[top_names(names(d))]
  }

  pieces <- split(rows, factor(group[start], levels = seq_len(n)))
  names(pieces) <- NULL
  lapply(pieces, function(p) {
    rownames(p) <- NULL
    p
  })
}

# Re-expands a data frame into the CSV format described in `from_csv_layout`
to_csv_layout <- function(d) {
  framed <- names(d)[vapply(d, is.data.frame, logical(1))]
  if (length(framed) > 0) {
    stop("Column `", framed[1], "` holds a JSON object rather than a list of ",
         "them, which cannot be written to CSV. Save with `expand_json = FALSE`.")
  }
  n <- nrow(d)
  nested <- names(d)[vapply(d, is.list, logical(1))]

  blocks <- list()
  span <- rep(1L, n)
  for (column in nested) {
    tables <- d[[column]]
    sizes <- vapply(tables, function(t) if (is.data.frame(t)) nrow(t) else 0L, integer(1))
    inner <- to_csv_layout(do.call(rbind, Filter(is.data.frame, tables)))
    # Each line of the inner table belongs to the row of `d` that owns it.
    line_owner <- rep(rep(seq_len(n), sizes), inner$span)
    counts <- tabulate(line_owner, n)
    span <- pmax(span, counts)
    blocks[[column]] <- list(lines = inner$lines, owner = line_owner, counts = counts)
  }

  total <- sum(span)
  first <- cumsum(span) - span + 1L
  at <- rep(NA_integer_, total)
  at[first] <- seq_len(n)

  out <- list()
  for (column in names(d)) {
    if (!column %in% nested) {
      out[[column]] <- d[[column]][at]
      next
    }
    block <- blocks[[column]]
    if (ncol(block$lines) == 0) {
      # No record has a row here, so there are no fields to name.
      out[[column]] <- rep(NA, total)
      next
    }
    line_at <- rep(NA_integer_, total)
    line_at[first[block$owner] + sequence(block$counts) - 1L] <- seq_len(nrow(block$lines))
    for (field in names(block$lines)) {
      out[[paste0(column, ".", field)]] <- block$lines[[field]][line_at]
    }
  }
  list(lines = as_table(out, total), span = span)
}

# Return a dataframe with every JSON-valued column parsed into a dataframe
parse_json_tables <- function(df) {
  for (column in names(df)) {
    values <- df[[column]]
    if (!is.character(values)) {
      next
    }
    present <- !is.na(values) & nzchar(trimws(values))
    if (!any(present) || !all(startsWith(trimws(values[present]), "["))) {
      next
    }
    if (!all(vapply(values[present], validate, logical(1)))) {
      next
    }
    tables <- lapply(values, function(v) {
      if (is.na(v) || !nzchar(trimws(v))) {
        return(data.frame())
      }
      parsed <- fromJSON(v, simplifyDataFrame = TRUE)
      if (length(parsed) == 0) data.frame() else parsed
    })
    if (all(vapply(tables, is.data.frame, logical(1)))) {
      df[[column]] <- tables
    }
  }
  df
}
