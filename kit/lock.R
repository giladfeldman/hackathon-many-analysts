# lock.R - fixes your plan BEFORE you see the real data.
# Started from the menu (double-click the start file), by the AI, or in RStudio with the Source button.
# Checks PREREG.Rmd: it still loads the simulated data, it knits, it carries your signature line
# ("Approved by <code word>, <date>"). It names planted errors that seem to be left. Then it stores a fingerprint (SHA-256) of
# PREREG.Rmd and the time in .lock.json. From then on load_salaries("real") works, and check.R refuses a
# PREREG.Rmd that differs from the locked one in anything except the data line ("simulated" -> "real").
if (!file.exists("tools/home.R")) { .f <- tryCatch(sys.frame(1)$ofile, error = function(e) NULL); if (is.null(.f)) { .a <- grep("^--file=", commandArgs(FALSE), value = TRUE); if (length(.a)) .f <- sub("^--file=", "", .a[1]) }; if (!is.null(.f) && file.exists(file.path(dirname(.f), "tools", "home.R"))) setwd(dirname(normalizePath(.f))) }
source("tools/home.R")

lock_main <- function() {
  cd <- read_card()
  if (!file.exists(RMD)) { say("FAIL: PREREG.Rmd is missing."); return(FALSE) }
  txt <- read_text(RMD)
  leftover <- function() {
    for (x in c(plan_flags(txt), plan_notes(txt))) say("NOTE: ", x, ".")
    m <- plan_model(txt)
    if (!is.null(m) && (m$fun != "lm" || !m$plain)) say("NOTE: ", MODEL_HELP)
  }
  if ("--status" %in% KIT_ARGS) { st <- lock_status(); if (!isTRUE(st$ok)) say(st$why); return(isTRUE(st$ok)) }
  if ("--look" %in% KIT_ARGS) { m <- plan_model(txt); if (!is.null(m)) say("The analysis: ", m$text); leftover(); return(TRUE) }   # only says what is left; locks nothing
  runs <- read_runs()
  ran <- runs[startsWith(runs$what, "ran"), , drop = FALSE]
  late <- nrow(ran) > 0 || file.exists("result.json") || isTRUE(read_lock()$after_data)
  src <- rmd_data_source()
  if (!identical(src, "simulated")) {
    say("FAIL: PREREG.Rmd must load the simulated data when you lock it: one line  dat <- load_salaries(\"simulated\")  (found: ", src, ").")
    return(FALSE)
  }
  if (!signed_by(txt, cd$code_word)) {
    say("FAIL: PREREG.Rmd is not signed. Replace the placeholder at the end with this line, save, knit again, then run lock.R again:")
    say("  Approved by ", cd$code_word, ", ", format(Sys.Date()))
    return(FALSE)
  }
  doc <- "PREREG-SIMULATED.docx"
  if (!file.exists(doc) || file.mtime(doc) < file.mtime(RMD)) {
    say("FAIL: knit PREREG.Rmd once more first (knit.R), so the Word file shows exactly what you lock.")
    return(FALSE)
  }
  old <- read_lock()
  sha <- rmd_sha()
  if (!is.null(old) && identical(old$sha256, sha)) {
    say("PREREG.Rmd is already locked with this exact content (", old$locked_at, ").")
    return(TRUE)
  }
  leftover()
  if (late) say("NOTE: the real data were opened before this lock. The plan is kept, marked as made after seeing the data.")
  lk <- list(sha256 = sha, locked_at = utc_now(), after_data = late, code_word = cd$code_word, bytes = file.size(RMD),
             relocks = if (is.null(old)) 0L else as.integer(old$relocks) + 1L,
             previous = if (is.null(old)) list() else c(old$previous, list(list(sha256 = old$sha256, locked_at = old$locked_at))))
  write_text(json_write(lk), LOCK_FILE)
  file.copy(RMD, ".PREREG-locked.Rmd", overwrite = TRUE)
  log_run("locked")
  unlink(c("result.json", "submission.txt"))   # they belong to the plan before this one
  say("LOCKED. PREREG.Rmd fingerprint ", substr(sha, 1, 16), "..., at ", lk$locked_at, " (UTC).")
  if (lk$relocks > 0) say(if (late) "(Locked again after the real data were opened: that is allowed too, and it stays marked. The earlier lock is kept in .lock.json.)"
                          else "(Locked again before the real data: allowed. The earlier lock is kept in .lock.json.)")
  say("")
  say("Now the real data: step 3.3 of the menu. Or by hand: in PREREG.Rmd change ONLY this line:")
  say("    dat <- load_salaries(\"simulated\")    ->    dat <- load_salaries(\"real\")")
  say("save, and knit again: PREREG-REAL.docx appears next to PREREG-SIMULATED.docx. Then run check.R.")
  TRUE
}
kit_finish(lock_main())
