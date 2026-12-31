# check.R - checks your real-data manuscript, re-computes your number, and prints one line with your result.
# Started from the menu (double-click the start file), by the AI, or in RStudio with the Source button.
# It knits PREREG.Rmd (with load_salaries("real")) twice in fresh R processes and checks the result.
# Rules:
#   1. result.json has every required field          4. PREREG.Rmd gives a byte-identical result.json twice,
#   2. ci_low < gap_pct < ci_high, n from 300 to 397     each time in a fresh R process
#   3. the sign (and the number) match a re-fit       5. PREREG.Rmd is signed and locked, and only its data line
#      of your model formula                             changed since
#                                                    6. flag: |gap| > 30%, any deviation, data seen first,
#                                                       text and analysis that do not say the same
if (!file.exists("tools/home.R")) { .f <- tryCatch(sys.frame(1)$ofile, error = function(e) NULL); if (is.null(.f)) { .a <- grep("^--file=", commandArgs(FALSE), value = TRUE); if (length(.a)) .f <- sub("^--file=", "", .a[1]) }; if (!is.null(.f) && file.exists(file.path(dirname(.f), "tools", "home.R"))) setwd(dirname(normalizePath(.f))) }
source("tools/home.R")
source("report_gap.R")

REQUIRED <- c("gap_pct", "ci_low", "ci_high", "p_value", "n", "model", "covariates", "exclusions",
              "deviations_from_prereg", "ai_models_used")
DATA_COLS <- c("rank", "discipline", "yrs.since.phd", "yrs.service", "sex", "salary", "female", "male", "log_salary")
FORMULA_FUNS <- c("~", "+", "-", "*", ":", "^", "(", "/", "I", "log", "exp", "sqrt", "poly", "factor", "relevel",
                  "as.numeric", "as.factor", "as.integer", "ifelse", "==", "!=", "<", ">", "<=", ">=", "&", "|", "!",
                  "%in%", "c", "scale", "pmin", "pmax", "abs")
SUBSET_FUNS <- c("==", "!=", "<", ">", "<=", ">=", "&", "|", "!", "(", "%in%", "c", "&&", "||", "-", "+", "log", "abs")
# The re-fit runs the same deterministic code on the same rows, so only JSON rounding (10 significant digits)
# separates it from result.json: anything beyond the 2-decimal display is a real difference.
TOL_PCT <- 0.005
TOL_P <- 0.0005
BOOT_MIN <- 1000L
BOOT_MAX <- 10000L
n_ran <- function() { r <- read_runs(); sum(startsWith(r$what, "ran")) }

`%||%` <- function(a, b) if (is.null(a)) b else a
is_num1 <- function(x) is.numeric(x) && length(x) == 1 && is.finite(x)
as_chr <- function(x) if (is.null(x)) character(0) else as.character(unlist(x))
clean <- function(x) gsub("[;,\r\n\t]+", " ", trimws(x))

safe_expr <- function(txt, funs, what) {
  e <- tryCatch(parse(text = txt, keep.source = FALSE), error = function(err) NULL)
  if (is.null(e) || length(e) != 1) return(list(ok = FALSE, why = paste0(what, " is not valid R: ", txt)))
  nm <- all.names(e[[1]])
  bad <- setdiff(nm, c(funs, DATA_COLS))
  if (length(bad)) return(list(ok = FALSE, why = paste0(what, " uses names the kit does not know: ", paste(unique(bad), collapse = ", "),
                                                       ". Use only the columns of salaries_data() and write transformations inside the formula, e.g. I(yrs.since.phd^2).")))
  list(ok = TRUE, expr = e[[1]])
}

run_analysis <- function() {
  rs <- file.path(R.home("bin"), if (.Platform$OS.type == "windows") "Rscript.exe" else "Rscript")
  unlink("result.json")
  # Never shQuote() the command: system2() quotes it itself on every platform (double quotes break it on macOS).
  out <- suppressWarnings(system2(rs, c("--vanilla", "knit.R", RMD), stdout = TRUE, stderr = TRUE, timeout = 300))
  st <- attr(out, "status") %||% 0L
  list(status = st, out = out, bytes = if (file.exists("result.json")) readBin("result.json", "raw", file.size("result.json")) else NULL)
}

check_main <- function() {
  cd <- read_card()
  unlink("submission.txt")   # never leave an old line behind if this check stops half-way
  fails <- character(0); flags <- character(0); notes <- character(0)
  pass <- function(rule, msg) say(sprintf("PASS  rule %s  %s", rule, msg))
  fail <- function(rule, msg) { say(sprintf("FAIL  rule %s  %s", rule, msg)); fails <<- c(fails, rule) }
  rule_line(); say("check.R - Many Analysts (kit ", KIT_VERSION, ")   code word ", cd$code_word); rule_line()

  # ---- rule 5 first: without a valid lock the analysis cannot run
  lock_ok <- function() {
    st <- lock_status()
    if (!isTRUE(st$ok)) return(st$why)
    txt <- read_text(RMD)
    if (!signed_by(txt, cd$code_word)) return(paste0("PREREG.Rmd has no line 'Approved by ", cd$code_word, ", <date>'."))
    lt <- parse_utc(st$lock$locked_at)
    runs <- read_runs()
    ran <- runs[startsWith(runs$what, "ran"), , drop = FALSE]
    early <- ran[!is.na(parse_utc(ran$time)) & parse_utc(ran$time) < lt, , drop = FALSE]
    if (nrow(early) && !isTRUE(st$lock$after_data)) return(paste0("the real data were loaded (", early$time[1], ") before PREREG.Rmd was locked (", st$lock$locked_at, ")."))
    NULL
  }
  why <- lock_ok()
  if (length(why) == 0 && !identical(rmd_data_source(), "real"))
    why <- c(why, "PREREG.Rmd still loads the simulated data: change  load_salaries(\"simulated\")  to  load_salaries(\"real\"), save, run check.R again.")
  if (length(why)) { fail(5, paste(why, collapse = " ")); return(finish(cd, fails, flags, notes, NULL)) }
  pass(5, if (isTRUE(lock_status()$lock$after_data)) "PREREG.Rmd is signed and locked, and only its data line changed since. The kit's records show the real results before the lock: see rule 6."
          else "PREREG.Rmd is signed and locked, and only its data line changed since. (The kit's own records show no earlier look at the real data. That is a record, not a proof: the data are in the folder.)")

  # ---- rule 4: two fresh runs, byte-identical result.json
  say("      knitting PREREG.Rmd twice in fresh R processes (up to a minute)...")
  ran0 <- n_ran()
  r1 <- run_analysis()
  if (r1$status == 0 && !is.null(r1$bytes) && n_ran() <= ran0) {
    fail(5, "PREREG.Rmd wrote result.json without loading the real data through load_salaries(\"real\") (not carData, salaries.csv or typed-in numbers).")
    return(finish(cd, fails, flags, notes, NULL))
  }
  if (r1$status != 0 || is.null(r1$bytes)) {
    tail_out <- paste(utils::tail(r1$out, 8), collapse = "\n      ")
    fail(4, paste0(if (r1$status == 124) "knitting took longer than 5 minutes. " else if (r1$status != 0) "knitting PREREG.Rmd stopped with an error. " else "PREREG.Rmd did not write result.json (keep the write_result(...) chunk). ",
                   "Last lines:\n      ", tail_out))
    return(finish(cd, fails, flags, notes, NULL))
  }
  why <- lock_ok()
  if (length(why)) { fail(5, paste("after knitting:", why)); return(finish(cd, fails, flags, notes, NULL)) }
  ran1 <- n_ran()
  r2 <- run_analysis()
  if (r2$status == 0 && !is.null(r2$bytes) && n_ran() <= ran1) {
    fail(5, "the second knit did not load the real data through load_salaries(\"real\").")
    return(finish(cd, fails, flags, notes, NULL))
  }
  if (r2$status != 0 || is.null(r2$bytes) || !identical(r1$bytes, r2$bytes)) {
    fail(4, "the two runs gave different result.json files: something random is not seeded (set.seed at the top, seed = in report_gap).")
    return(finish(cd, fails, flags, notes, NULL))
  }
  pass(4, "two fresh runs gave byte-identical result.json.")
  why <- lock_ok()
  if (length(why)) { fail(5, paste("after knitting:", why)); return(finish(cd, fails, flags, notes, NULL)) }

  # ---- rule 1: fields
  res <- tryCatch(json_parse(rawToChar(r2$bytes)), error = function(e) e)
  if (inherits(res, "error") || !is.list(res) || is.null(names(res))) {
    fail(1, paste("result.json is not a JSON object:", if (inherits(res, "error")) conditionMessage(res) else ""))
    return(finish(cd, fails, flags, notes, NULL))
  }
  miss <- setdiff(REQUIRED, names(res))
  probs <- character(0)
  if (length(miss)) probs <- c(probs, paste("missing:", paste(miss, collapse = ", ")))
  for (k in intersect(c("gap_pct", "ci_low", "ci_high", "n"), names(res))) if (!is_num1(res[[k]])) probs <- c(probs, paste(k, "is not a number"))
  if ("p_value" %in% names(res) && !is.null(res$p_value) && !(is_num1(res$p_value) && res$p_value >= 0 && res$p_value <= 1))
    probs <- c(probs, "p_value must be a number from 0 to 1 (or null for a bootstrap CI)")
  if ("model" %in% names(res) && !(is.character(res$model) && length(res$model) == 1 && nzchar(res$model))) probs <- c(probs, "model must be the formula as text")
  if ("exclusions" %in% names(res) && !(is.character(res$exclusions) && length(res$exclusions) == 1)) probs <- c(probs, "exclusions must be text")
  for (k in intersect(c("covariates", "deviations_from_prereg", "ai_models_used"), names(res)))
    if (!all(vapply(as.list(res[[k]]), function(z) is.character(z) && length(z) == 1, TRUE))) probs <- c(probs, paste(k, "must be a list of texts"))
  models <- as_chr(res$ai_models_used)
  if ("ai_models_used" %in% names(res) && (!length(models) || any(!nzchar(trimws(models))))) probs <- c(probs, "ai_models_used must name the models (or \"none\")")
  n <- if (is_num1(res$n)) as.integer(res$n) else NA
  subset_r <- as_chr(res$subset_r)
  subset_r <- if (length(subset_r)) trimws(subset_r[1]) else ""
  if (!is.na(n) && n < SALARIES_N && !nzchar(subset_r))
    probs <- c(probs, "n is below 397, so subset_r must give the R condition that keeps the analysed rows (e.g. yrs.since.phd <= 40)")
  if (length(probs)) { fail(1, paste(probs, collapse = "; ")); return(finish(cd, fails, flags, notes, res)) }
  pass(1, "result.json has every required field.")

  # ---- rule 2: CI order and n
  if (!(res$ci_low < res$gap_pct && res$gap_pct < res$ci_high)) fail(2, sprintf("need ci_low < gap_pct < ci_high; got %.2f, %.2f, %.2f.", res$ci_low, res$gap_pct, res$ci_high))
  else if (is.na(n) || n < 300 || n > SALARIES_N || n != res$n) fail(2, sprintf("n must be a whole number from 300 to 397; got %s.", format(res$n)))
  else pass(2, sprintf("CI in order (%.1f < %.1f < %.1f), n = %d.", res$ci_low, res$gap_pct, res$ci_high, n))

  # ---- rule 3: re-fit the formula, compare sign and number
  method <- as_chr(res$method %||% "lm")[1]
  se_type <- as_chr(res$se_type %||% "classical")[1]
  bm <- regmatches(se_type, regexec("^bootstrap percentile, (\\d+) draws, seed (-?\\d+)$", se_type))[[1]]
  fx <- safe_expr(res$model, FORMULA_FUNS, "model")
  # Only what check.R can re-compute counts as the estimate: lm(), with a classical CI or a re-run bootstrap CI.
  if (fx$ok && method != "lm") fx <- list(ok = FALSE, why = paste0("method is \"", method, "\"; the estimate must come from lm() via report_gap() and write_result() (method \"lm\"). Other models go in robustness = list(...)."))
  else if (fx$ok && se_type != "classical" && length(bm) != 3) fx <- list(ok = FALSE, why = paste0("se_type is \"", se_type, "\"; check.R can re-check a classical CI or a report_gap() bootstrap CI only. Report the classical CI as the estimate and put robust standard errors in robustness = list(...)."))
  else if (fx$ok && length(bm) == 3 && (as.integer(bm[2]) < BOOT_MIN || as.integer(bm[2]) > BOOT_MAX)) fx <- list(ok = FALSE, why = sprintf("a bootstrap needs %d to %d draws; this one has %s.", BOOT_MIN, BOOT_MAX, bm[2]))
  else if (fx$ok && length(bm) == 3 && !is.null(res$p_value)) fx <- list(ok = FALSE, why = "a bootstrap CI has no p-value in this kit: leave p_value out (report_gap() sets it to NA, write_result() writes null).")
  d <- salaries_raw()
  refit <- NULL
  if (!fx$ok) fail(3, fx$why)
  else {
    keep <- rep(TRUE, nrow(d))
    sx <- if (nzchar(subset_r)) safe_expr(subset_r, SUBSET_FUNS, "subset_r") else list(ok = TRUE, expr = NULL)
    if (!sx$ok) fail(3, sx$why)
    else {
      if (!is.null(sx$expr)) keep <- tryCatch(eval(sx$expr, d, baseenv()), error = function(e) NULL)
      if (!is.logical(keep) || length(keep) != nrow(d) || anyNA(keep)) fail(3, paste("subset_r does not give TRUE/FALSE for every row:", subset_r))
      else if (sum(keep) != n) fail(3, sprintf("subset_r keeps %d rows, but result.json says n = %d.", sum(keep), n))
      else {
        dd <- d[keep, , drop = FALSE]
        fo <- tryCatch(stats::as.formula(fx$expr, env = baseenv()), error = function(e) NULL)
        refit <- tryCatch({
          fit <- lm(fo, data = dd)
          g <- report_gap(fit, data = dd)
          if (length(bm) == 3) {   # re-run the same bootstrap and use its CI
            gb <- report_gap(fit, boot = as.integer(bm[2]), seed = as.integer(bm[3]), data = dd)
            g$ci_low <- gb$ci_low; g$ci_high <- gb$ci_high; g$boot <- TRUE
          }
          g
        }, error = function(e) e)
        if (inherits(refit, "error")) { fail(3, paste("the model formula could not be re-fitted:", conditionMessage(refit))); refit <- NULL }
      }
    }
  }
  if (!is.null(refit)) {
    if (refit$n != n) fail(3, sprintf("the re-fit uses %d rows, result.json says n = %d.", refit$n, n))
    else if (sign(refit$gap_pct) != sign(res$gap_pct) && max(abs(c(refit$gap_pct, res$gap_pct))) >= 0.05)
      fail(3, sprintf("SIGN FLIPPED: the re-fit gives %.2f%% (women vs men), result.json says %.2f%%. Negative must mean women are paid less.",
                      refit$gap_pct, res$gap_pct))
    else if (abs(refit$gap_pct - res$gap_pct) > TOL_PCT)
      fail(3, sprintf("result.json says gap_pct = %.2f, but the formula on these rows gives %.2f.", res$gap_pct, refit$gap_pct))
    else if ((abs(refit$ci_low - res$ci_low) > TOL_PCT || abs(refit$ci_high - res$ci_high) > TOL_PCT))
      fail(3, sprintf("the CI in result.json [%.2f, %.2f] differs from the re-fit [%.2f, %.2f] (%s). If you used robust standard errors, say so in se_type.",
                      res$ci_low, res$ci_high, refit$ci_low, refit$ci_high, se_type))
    else if (se_type == "classical" && (is.null(res$p_value) || abs(refit$p_value - res$p_value) > TOL_P))
      fail(3, sprintf("p_value in result.json (%s) differs from the re-fit (%.4f).", format(res$p_value %||% NA), refit$p_value))
    else {
      pass(3, sprintf("re-fit agrees: %.2f%% (women vs men)%s.", refit$gap_pct,
                      if (isTRUE(refit$boot)) ", bootstrap CI re-run and equal" else ", CI and p too"))
    }
  }

  # ---- rule 6: flags
  if (isTRUE(lock_status()$lock$after_data)) flags <- c(flags, "the plan was made after seeing the real data")
  devs <- as_chr(res$deviations_from_prereg); devs <- devs[nzchar(trimws(devs))]
  if (is_num1(res$gap_pct) && abs(res$gap_pct) > 30) flags <- c(flags, sprintf("|gap| > 30%% (%.1f)", res$gap_pct))
  flags <- c(flags, plan_flags(read_text(RMD)))
  notes <- c(notes, plan_notes(read_text(RMD)))
  if (length(devs)) flags <- c(flags, paste0(length(devs), " deviation(s) from the preregistration"))
  say(if (length(flags)) paste0("FLAG  rule 6  ", paste(flags, collapse = "; "), "  (say so when you report the result)") else "OK    rule 6  no flags.")

  # ---- notes (not rules)
  src <- read_text(RMD)
  if (!grepl("set\\.seed\\(", src)) notes <- c(notes, "PREREG.Rmd does not call set.seed(...) (your card's seed).")
  lg <- read_text("AI-LOG.txt")
  if (!is.null(lg)) {
    m <- regmatches(lg, regexpr("(?m)^Models used:\\s*(.*)$", lg, perl = TRUE))
    if (length(m)) {
      logged <- trimws(strsplit(sub("^Models used:\\s*", "", m), ",")[[1]])
      if (!setequal(tolower(logged), tolower(trimws(models)))) notes <- c(notes, "ai_models_used in result.json differs from 'Models used' in AI-LOG.txt.")
    }
  }
  finish(cd, fails, flags, notes, res)
}

# Late = MY-REVIEW.txt written after an AI review existed, or changed after reveal.R scored it.
late_review <- function(rv) {
  if (isTRUE(rv$review_after_ai)) return(TRUE)
  cur <- if (file.exists("MY-REVIEW.txt")) sha256_file("MY-REVIEW.txt") else NA
  !is.null(rv$my_review_sha256) && !identical(cur, rv$my_review_sha256)
}
finish <- function(cd, fails, flags, notes, res) {
  for (x in notes) say("NOTE  ", x)
  rule_line()
  if (length(fails)) {
    say("NOT DONE: something above says FAIL. Fix it and check again, or ask the AI what it means.")
    unlink("submission.txt")
    return(FALSE)
  }
  rv <- if (file.exists(".reveal.json")) tryCatch(json_parse(read_text(".reveal.json")), error = function(e) NULL) else NULL
  rt <- parse_rating(read_text("RATING.txt"))
  if (!is.null(rv) && !is.null(rt) && nrow(rt)) {   # self-rated: count the "yes" answers; NA = not rated, or no such reviewer
    rv$found_you <- caught(rt$me); rv$found_A <- caught(rt$A); rv$found_B <- caught(rt$B)
    if ("?" %in% c(rt$me, rt$A, rt$B)) say("NOTE  RATING.txt still has a ? in it: what is not rated is left out of your line, not counted as missed.")
    rv$blanket_you <- FALSE
    jd <- parse_judge(read_text("JUDGE.txt"))
    rv$ai_flags_accepted <- sum(jd == "accept"); rv$ai_flags_total <- length(jd)
  } else rv <- NULL
  fo <- tryCatch(stats::as.formula(res$model, env = baseenv()), error = function(e) NULL)
  rhs <- if (is.null(fo)) character(0) else all.vars(fo[[3]])
  subset_r <- as_chr(res$subset_r); subset_r <- if (length(subset_r)) subset_r[1] else ""
  rank_in <- if (grepl("rank", subset_r)) "subset" else if ("rank" %in% rhs) "yes" else "no"
  scale <- if (!is.null(fo) && gsub("\\s", "", paste(deparse(fo[[2]]), collapse = "")) == "salary") "dollar" else "log"
  # covariates from the model itself (what was fitted), not from the self-declared list
  covs <- setdiff(rhs, c("female", "male", "sex"))
  f2 <- function(x) sprintf("%.2f", x)
  line <- paste(c(
    cd$code_word, f2(res$gap_pct), f2(res$ci_low), f2(res$ci_high),
    if (is.null(res$p_value)) "NA" else sprintf("%.4f", res$p_value), as.integer(res$n), scale, rank_in,
    if (length(covs)) paste(gsub("[^A-Za-z0-9._^()]", "", clean(covs)), collapse = "+") else "none",
    cd$card_id, paste(gsub("\\s+", "", clean(as_chr(res$ai_models_used))), collapse = "+"),
    { dv <- as_chr(res$deviations_from_prereg); paste0(sum(nzchar(trimws(dv))), if (isTRUE(lock_status()$lock$after_data)) "+seen") },
    if (is.null(rv)) "NA" else paste0(rv$found_you, "/", rv$found_A, "/", rv$found_B, if (late_review(rv)) "*" else "", if (isTRUE(rv$blanket_you)) "!" else ""),
    if (is.null(rv)) "NA" else rv$planted_total,
    if (is.null(rv)) "NA" else paste0(rv$ai_flags_accepted, "/", rv$ai_flags_total)), collapse = ";")
  write_text(line, "submission.txt")
  say("ALL RULES PASS", if (length(flags)) " (with a flag: see rule 6)" else "", ". Your result in one line (also saved in submission.txt):")
  say("")
  say(line)
  say("")
  say("In a class, give this line to your teacher. It holds your code word, not your name. Alone: see it among 32 analyses (step 4.2).")
  TRUE
}
kit_finish(check_main())
