# reveal.R - run it when your own hunt is done. It shows the errors that were
# planted in the AI's draft, and makes RATING.txt, where you rate who caught each one.
# Started from the menu (double-click the start file), by the AI, or in RStudio with the Source button.
# Best after your own review in MY-REVIEW.txt; --now shows the list without one. The first reveal time is recorded.
if (!file.exists("tools/home.R")) { .f <- tryCatch(sys.frame(1)$ofile, error = function(e) NULL); if (is.null(.f)) { .a <- grep("^--file=", commandArgs(FALSE), value = TRUE); if (length(.a)) .f <- sub("^--file=", "", .a[1]) }; if (!is.null(.f) && file.exists(file.path(dirname(.f), "tools", "home.R"))) setwd(dirname(normalizePath(.f))) }
source("tools/home.R")

own_lines <- function() {
  t <- read_text("MY-REVIEW.txt"); if (is.null(t)) return(character(0))
  ln <- strsplit(t, "\n")[[1]]
  start <- grep("Write below this line", ln)
  if (length(start)) ln <- ln[-seq_len(start[1])]
  ln <- trimws(ln); ln[nzchar(ln) & !startsWith(ln, "#")]
}

reveal_main <- function() {
  cd <- read_card()
  mine <- own_lines()
  if (!length(mine) && !"--now" %in% KIT_ARGS) {
    say("MY-REVIEW.txt is still empty. If you see the list first, you cannot find out what you would have caught yourself.")
    say("Write one problem below the line in MY-REVIEW.txt, or choose step 2.4 in the menu, which can show the list anyway.")
    return(FALSE)
  }
  key <- tryCatch(read_planted(), error = function(e) NULL)
  if (is.null(key) || !nrow(key)) { say("FAIL: .planted-key.sealed is missing or damaged: unzip the kit again (keep your files)."); return(FALSE) }
  rv <- if (file.exists(".reveal.json")) tryCatch(json_parse(read_text(".reveal.json")), error = function(e) NULL) else NULL
  if (is.null(rv)) {
    t_ai <- suppressWarnings(min(file.mtime(c("REVIEW-A.txt", "REVIEW-B.txt")), na.rm = TRUE))
    rv <- list(revealed_at = utc_now(), code_word = cd$code_word, planted_total = nrow(key),
               my_review_lines = length(mine), my_review_sha256 = sha256_file("MY-REVIEW.txt"),
               review_after_ai = is.finite(t_ai) && file.mtime("MY-REVIEW.txt") > t_ai + 60)
    write_text(json_write(rv), ".reveal.json")
    log_run("revealed")
  }
  rule_line()
  say("The planted errors (", nrow(key), ": ", sum(key$severity == "SERIOUS"), " serious, ", sum(key$severity == "SILLY"), " small)")
  say("First revealed: ", rv$revealed_at, " (UTC)")
  rule_line()
  for (i in seq_len(nrow(key))) {
    say(key$id[i], "  ", sub("SILLY", "SMALL", key$severity[i]), "  -  where: ", key$where[i])
    say("    wrong: ", key$wrong[i])
    say("    fix:   ", key$fix[i])
    say("")
  }
  good <- read_correct()
  say("Right, although it may look wrong (", length(good), "). Did you or the AI flag one of these? Then that was a false alarm:")
  for (g in good) say("  ", g[2], ": ", g[3])
  say("")
  if (!file.exists("RATING.txt")) {
    rows <- paste0(key$id, " | me: ? | A: ? | B: ?   (", sub("SILLY", "SMALL", key$severity), ", ", key$where, ")")
    write_text(paste(c(
      "# Who caught each planted error? (made by reveal.R; fill it in, then save)",
      "",
      "Replace every ? with yes, partly or no (or none, when you had no such reviewer):",
      "  me    = in MY-REVIEW.txt, your own hunt before the AI reviews",
      "  A, B  = in REVIEW-A.txt / REVIEW-B.txt, the AI reviewers",
      "  partly = saw that something was odd there, but not what (only yes counts as caught)",
      "",
      rows,
      "",
      "## False alarms: lines in MY-REVIEW.txt about something that was right",
      "- ",
      "",
      "## Other problems I found in what the AI did (not on the list above)",
      "- ",
      "",
      "## AI reviewer flags that were wrong (it called something an error that was not)",
      "- ",
      ""), collapse = "\n"), "RATING.txt")
    say("RATING.txt is ready: open it, rate each error (yes / partly / no), and list other problems you found.")
  } else say("RATING.txt already exists (kept as you left it).")
  say("Next: make the plan yours. Fix these errors in PREREG.Rmd and put in your own choices.")
  TRUE
}
kit_finish(reveal_main())
