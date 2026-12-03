fixture_gt <- function(version) {
  readRDS(test_path("fixtures", sprintf("mtcars_gt_%s.RDS", version)))
}

fixture_versions <- c("1.0.0", "1.3.0", "1.4.0")

test_that("repair_gt() brings old gt objects to the installed gt's structure", {
  skip_if_not_installed("gt")

  for (v in fixture_versions) {
    old <- fixture_gt(v)
    template <- gt::gt(old[["_data"]][0, , drop = FALSE])
    fixed <- repair_gt(old)
    expect_s3_class(fixed, "gt_tbl")
    expect_identical(names(fixed), names(template))
    expect_true(all(template[["_options"]]$parameter %in% fixed[["_options"]]$parameter))
  }
})

test_that("repair_gt() makes old objects renderable", {
  skip_if_not_installed("gt")

  for (v in fixture_versions) {
    expect_no_error(gt::as_raw_html(repair_gt(fixture_gt(v))))
  }
})

test_that("repair_gt() renders the same as a table rebuilt from the data", {
  skip_if_not_installed("gt")
  strip_ids <- function(x) {
    gsub('id="[a-z]+"|#[a-z]{10}', "", as.character(gt::as_raw_html(x)))
  }

  for (v in fixture_versions) {
    old <- fixture_gt(v)
    expect_identical(
      strip_ids(repair_gt(old)),
      strip_ids(repair_gt(fixture_gt("1.4.0")))
    )
  }
})

test_that("repair_gt() is idempotent and preserves existing values", {
  skip_if_not_installed("gt")

  for (v in fixture_versions) {
    old <- fixture_gt(v)
    once <- repair_gt(old)

    expect_identical(repair_gt(once), once)
    expect_identical(once[["_data"]], old[["_data"]])
    expect_identical(once[["_boxhead"]], old[["_boxhead"]])

    kept <- old[["_options"]]
    expect_identical(
      once[["_options"]]$value[match(kept$parameter, once[["_options"]]$parameter)],
      kept$value
    )
  }
})

# Complex tables ----------------------------------------------------------
#
# Fixtures built with cols_merge(), summary_rows(), grand_summary_rows() and
# row groups -- the kind of structure {tfrmt} produces. gt creates some
# components lazily, so a freshly built skeleton is not a superset of an
# arbitrary table's structure.

complex_gt <- function(version) {
  readRDS(test_path("fixtures", sprintf("complex_gt_%s.RDS", version)))
}

complex_versions <- c("1.0.0", "1.1.0", "1.2.0", "1.3.0", "1.4.0")

test_that("repair_gt() keeps components absent from a fresh skeleton", {
  skip_if_not_installed("gt")

  for (v in complex_versions) {
    old <- complex_gt(v)
    fixed <- repair_gt(old)

    expect_true("_col_merge" %in% names(fixed))
    expect_identical(fixed[["_col_merge"]], old[["_col_merge"]])
    expect_true(all(names(old) %in% names(fixed)))
  }
})

test_that("repair_gt() renders complex tables identically to current gt", {
  skip_if_not_installed("gt")
  strip_ids <- function(x) {
    gsub('id="[a-z]+"|#[a-z]{10}', "", as.character(gt::as_raw_html(x)))
  }

  current <- strip_ids(complex_gt("1.4.0"))
  for (v in complex_versions) {
    expect_identical(strip_ids(repair_gt(complex_gt(v))), current)
  }
})

test_that("repair_gt() preserves merged columns in rendered output", {
  skip_if_not_installed("gt")

  for (v in complex_versions) {
    html <- as.character(gt::as_raw_html(repair_gt(complex_gt(v))))
    expect_true(grepl(" / ", html, fixed = TRUE))
  }
})

test_that("repair_gt() leaves a current-version table unchanged", {
  skip_if_not_installed("gt")

  current <- complex_gt("1.4.0")
  fixed <- repair_gt(current)

  for (nm in names(current)) {
    expect_identical(fixed[[nm]], current[[nm]])
  }
})

test_that("repair_gt() makes complex old tables renderable as Word", {
  skip_if_not_installed("gt")

  for (v in complex_versions) {
    expect_no_error(gt::as_word(repair_gt(complex_gt(v))))
  }
})