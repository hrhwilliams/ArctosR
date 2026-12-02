# Changelog

## ArctosR 0.1.0

CRAN release: 2025-07-11

- Initial CRAN submission.

## ArctosR 0.1.1

CRAN release: 2025-07-15

- Fix failing test on macOS
- Introduce functions to assist with troubleshooting failed requests

## ArctosR 0.1.2

CRAN release: 2025-09-15

- Package no longer has a package-level API key. Users will need to
  request their own API key from ‘Arctos’
- Improve error reporting on functions
- Add get_relationships function

## ArctosR 0.1.3

CRAN release: 2025-09-23

- Fix get_records subsequent requests not using user’s API key
- Add get_request_url to get the first URL used by a query
- Update vignette to demonstrate spatial data plotting

## ArctosR 0.1.4

CRAN release: 2026-11-21

- Add support for setting API key via .Renviron file
- Add vignette demonstrating using ArctosR for downloading data to show
  the effects of Bergmann’s rule
- Add vignette demonstrating downloading Arctos data for use in
  ecological niche modeling
- Fix saving to CSV failing after expanding a column and then requesting
  more records

## ArctosR 0.2.0

- Add `import_csv` for importing data from the Arctos reciprocal
  relationship portal
- CSVs now save in the same format as the portal. The new parameter
  `expand_json` to `save_response_csv`, which is true by default, allows
  users to toggle whether JSON-valued columns are saved as text or
  expanded into nested tables
