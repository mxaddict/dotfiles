# CI's lint and setup checks have gaps

2026-09-15

- **PSScriptAnalyzer enforces `ParseError` and `Error` only** (the
  `psscriptanalyzer` job). How many warnings the `.ps1` files raise has not been
  measured, so turning warnings on may need fixes or per-rule suppressions
  first.
