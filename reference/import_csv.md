# Read records from a CSV

Reads a CSV written by
[`save_response_csv`](https://hrhwilliams.github.io/ArctosR/reference/save_response_csv.md)
or downloaded from the Arctos reciprocal relationship portal
(<https://arctos-tpt-portal.netlify.app/>) into a data frame.

## Usage

``` r
import_csv(file)
```

## Arguments

- file:

  (character) File path to the CSV.

## Value

A data frame (with potentially nested data frames)
