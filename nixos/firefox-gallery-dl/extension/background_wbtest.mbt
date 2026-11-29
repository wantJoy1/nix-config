///|
test "pick_url routes each context to its URL field" {
  assert_eq(
    pick_url("gallery-dl-page", page_url="https://e/p"),
    Some("https://e/p"),
  )
  assert_eq(
    pick_url("gallery-dl-link", link_url="https://e/l"),
    Some("https://e/l"),
  )
}

///|
test "pick_url trims selection text" {
  assert_eq(
    pick_url("gallery-dl-selection", selection_text="  https://x  "),
    Some("https://x"),
  )
}

///|
test "pick_url returns None for blank selection" {
  assert_eq(pick_url("gallery-dl-selection", selection_text="   "), None)
}

///|
test "pick_url returns None for unknown menu id" {
  assert_eq(pick_url("other", page_url="https://e"), None)
}

///|
test "parse_host_message decodes known statuses and ignores unknown" {
  assert_true(parse_host_message("started", false, 0, "") is Some(Started))
  assert_true(parse_host_message("done", false, 0, "") is Some(Done))
  assert_true(
    parse_host_message("failed", true, 1, "boom")
    is Some(Failed(code=Some(1), error=Some("boom"))),
  )
  assert_true(
    parse_host_message("failed", false, 0, "")
    is Some(Failed(code=None, error=None)),
  )
  assert_true(parse_host_message("unknown", false, 0, "") is None)
}

///|
test "format_notification maps started/done to their titles" {
  assert_eq(format_notification("u", Started).title, "gallery-dl 開始")
  assert_eq(format_notification("u", Done).title, "gallery-dl 完了")
}

///|
test "format_notification failed renders code/error and falls back when absent" {
  assert_eq(
    format_notification("u", Failed(code=Some(1), error=Some("boom"))).message,
    "u\n(exit 1: boom)",
  )
  assert_eq(
    format_notification("u", Failed(code=None, error=None)).message,
    "u\n(exit ?)",
  )
  assert_eq(
    format_notification("u", Failed(code=Some(2), error=Some(""))).message,
    "u\n(exit 2)",
  )
}
