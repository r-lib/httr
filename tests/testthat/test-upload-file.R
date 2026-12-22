test_that("can upload with redirect", {
  skip_on_cran()

  str <- paste(letters, collapse = '')
  tmp <- tempfile()
  writeBin(str, tmp)

  resp <- PUT(
    "https://hb.cran.dev/redirect-to?url=/put&status_code=307",
    body = upload_file(tmp)
  )

  expect_equal(resp$status_code, 200)
  expect_equal(resp$url, "https://hb.cran.dev/put")
  json <- content(resp)
  expect_equal(json$data, str)
})

test_that("upload_file() opens connection lazily and closes on EOF or error", {
  tmp <- tempfile()
  on.exit(unlink(tmp), add = TRUE)
  payload <- charToRaw("hello world")
  writeBin(payload, tmp)

  before <- rownames(showConnections())
  cfg <- body_config(upload_file(tmp))
  expect_equal(setdiff(rownames(showConnections()), before), character())

  # Exact-size read closes connection at EOF
  rf <- cfg$options$readfunction
  expect_equal(rf(length(payload)), payload)
  expect_equal(setdiff(rownames(showConnections()), before), character())
  expect_equal(rf(length(payload)), raw())

  # Seek reopens and subsequent exact-size read closes again
  cfg$options$seekfunction(0)
  expect_equal(rf(length(payload)), payload)
  expect_equal(setdiff(rownames(showConnections()), before), character())

  # Error during request_perform() closes an open connection
  cfg$options$seekfunction(0)
  expect_equal(rf(1), payload[1])
  expect_length(setdiff(rownames(showConnections()), before), 1L)
  req <- request_build("POST", "http://127.0.0.1:1/post", cfg)
  expect_error(request_perform(req, curl::new_handle()))
  expect_equal(setdiff(rownames(showConnections()), before), character())
})

test_that("VERB() closes connection when uploading a file", {
  skip_on_cran()

  tmp <- tempfile()
  on.exit(unlink(tmp), add = TRUE)
  str <- paste(letters, collapse = "")
  writeBin(charToRaw(str), tmp)

  before <- rownames(showConnections())
  resp <- VERB("POST", "https://hb.cran.dev/post", body = upload_file(tmp))

  expect_equal(resp$status_code, 200)
  expect_equal(content(resp)$data, str)
  expect_equal(setdiff(rownames(showConnections()), before), character())
})
