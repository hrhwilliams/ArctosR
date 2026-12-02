# Records

A (possibly nested) data frame of records returned by a static set of
query and result parameters

## Methods

### Public methods

- [`Records$new()`](#method-Records-new)

- [`Records$append()`](#method-Records-append)

- [`Records$save_csv()`](#method-Records-save_csv)

- [`Records$expand_col()`](#method-Records-expand_col)

- [`Records$clone()`](#method-Records-clone)

------------------------------------------------------------------------

### Method `new()`

#### Usage

    Records$new(df, tbl)

------------------------------------------------------------------------

### Method [`append()`](https://rdrr.io/r/base/append.html)

#### Usage

    Records$append(other)

------------------------------------------------------------------------

### Method `save_csv()`

Writes the records to a CSV file. Every column of JSON tables is written
in the nested layout
[`import_csv`](https://hrhwilliams.github.io/ArctosR/reference/import_csv.md)
reads, unless `expand_json` is FALSE, which writes the JSON directly.

#### Usage

    Records$save_csv(file_path, expand_json = TRUE)

#### Arguments

- `file_path`:

  (`string`)

- `expand_json`:

  (`logical`)

------------------------------------------------------------------------

### Method `expand_col()`

Expand a column of nested JSON tables in the response to a list of
dataframes.

#### Usage

    Records$expand_col(column)

#### Arguments

- `col`:

  (`string`)

------------------------------------------------------------------------

### Method `clone()`

The objects of this class are cloneable with this method.

#### Usage

    Records$clone(deep = FALSE)

#### Arguments

- `deep`:

  Whether to make a deep clone.
