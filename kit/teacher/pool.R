# pool.R - for teachers: puts the results of a class in one picture. Base R only.
# Collect every submission.txt in one folder (renamed, so that they do not overwrite each other), or the lines in one CSV file
# with a column "Submission". Then ask the AI, or run in the kit folder:
#   Rscript teacher/pool.R <folder | class.csv> [--silberzahn] [--out pool_out]
# It checks only the form of each line. The numbers were checked by check.R on the computer of the learner; a line that somebody typed looks the same here.
# If two learners have the same code word (rare), only the last line counts: the summary names the code word. --silberzahn also draws the 29 published teams (downloaded from OSF).
# Line format (check.R prints it):
#   code;gap;lo;hi;p;n;log_or_dollar;rank_in;covariates;card;models;deviations;planted_found;planted_total;ai_flags_accepted
#                   then * if the student's own review (MY-REVIEW.txt) was changed after the AI reviews or after reveal.R,
#                   then ! (v1 only: blanket flagging; v2 self-rates in RATING.txt, so never set)
#   deviations = how many; then +seen if the plan was locked after the real results were shown on that computer
#   ai_flags_accepted = accepted/total
args <- commandArgs(TRUE)
me <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1])
if (is.na(me)) me <- tryCatch(sys.frame(1)$ofile, error = function(e) NA)   # the Source button
if (length(me) && !is.na(me)) { me <- normalizePath(me); if (!length(args)) setwd(file.path(dirname(me), "..")) }
here <- if (length(me) && !is.na(me)) dirname(normalizePath(me)) else "teacher"
kitlib <- file.path(here, "..", "tools", "kitlib.R")
if (!file.exists(kitlib)) stop("cannot find tools/kitlib.R next to the teacher folder")
sys.source(kitlib, envir = globalenv())

opt <- function(name, default = NULL) { i <- match(name, args); if (is.na(i) || i == length(args)) default else args[i + 1] }
input <- args[!startsWith(args, "--") & !args %in% c(opt("--ai-alone", ""), opt("--out", ""))][1]
if (is.na(input)) {   # started with the Source button or from the menu: the newest table in the folder kit that is not the kit's own
  own <- c("salaries.csv", "salaries_sim.csv", "all-analyses.csv")
  f <- setdiff(list.files(".", pattern = "[.]csv$", ignore.case = TRUE), own)
  if (!length(f)) stop("Put the table with the lines of your class in the folder kit, saved as a CSV file with a column Submission.", call. = FALSE)
  input <- f[which.max(file.mtime(f))]
  say("Reading ", input)
}
out <- opt("--out", "pool_out")
dir.create(out, showWarnings = FALSE, recursive = TRUE)

FIELDS <- c("code", "gap", "lo", "hi", "p", "n", "scale", "rank_in", "covariates", "card", "models", "deviations",
            "planted_found", "planted_total", "ai_flags_accepted")
# field 15 is "accepted/total" or NA, so a CSV column after the line (",other") is not swallowed into it
LINE_RX <- "[A-Za-z]+-[A-Za-z]+-[0-9]{2}(;[^;\"\r\n]*){13};(NA|[0-9]+/[0-9]+)"

validate <- function(f, src) {   # f: 15 character fields -> list(row = data.frame or NULL, why = reason)
  bad <- function(why) list(row = NULL, why = why)
  if (length(f) != 15) return(bad(sprintf("%d fields, need 15", length(f))))
  f <- trimws(f); names(f) <- FIELDS
  if (!grepl("^[a-z]+-[a-z]+-[0-9]{2}$", f[["code"]])) return(bad("code word is not like amber-otter-47"))
  num <- suppressWarnings(as.numeric(f[c("gap", "lo", "hi")]))
  if (anyNA(num) || any(!is.finite(num))) return(bad("gap, lo or hi is not a finite number"))
  if (any(abs(num) > 100)) return(bad("gap, lo or hi is beyond 100%"))
  if (!(num[2] < num[1] && num[1] < num[3])) return(bad("need lo < gap < hi"))
  p <- if (f[["p"]] %in% c("NA", "")) NA_real_ else suppressWarnings(as.numeric(f[["p"]]))
  if (!f[["p"]] %in% c("NA", "") && (is.na(p) || p < 0 || p > 1)) return(bad("p is not NA or a number from 0 to 1"))
  n <- suppressWarnings(as.integer(f[["n"]]))
  if (is.na(n) || n < 300 || n > 397 || as.character(n) != f[["n"]]) return(bad("n is not a whole number from 300 to 397"))
  if (!f[["scale"]] %in% c("log", "dollar")) return(bad("log_or_dollar must be log or dollar"))
  if (!f[["rank_in"]] %in% c("yes", "no", "subset")) return(bad("rank_in must be yes, no or subset"))
  seen <- grepl("^[0-9]+[+]seen$", f[["deviations"]])
  dv <- suppressWarnings(as.integer(sub("[+]seen$", "", f[["deviations"]])))
  if (is.na(dv) || dv < 0) return(bad("deviations is not a count"))
  pf <- f[["planted_found"]]; pt <- f[["planted_total"]]; aa <- f[["ai_flags_accepted"]]
  fy <- fa <- fb <- tot <- acc <- nfl <- NA_integer_; late <- FALSE; blanket <- FALSE
  if (pf != "NA") {
    m <- regmatches(pf, regexec("^([0-9]+|NA)/([0-9]+|NA)/([0-9]+|NA)(\\*?)(!?)$", pf))[[1]]
    tot <- suppressWarnings(as.integer(pt))
    if (length(m) != 6 || is.na(tot)) return(bad("planted_found must be you/A/B and planted_total a count"))
    count <- function(x) suppressWarnings(as.integer(x))   # NA: not rated, or no such reviewer
    fy <- count(m[2]); fa <- count(m[3]); fb <- count(m[4]); late <- m[5] == "*"; blanket <- m[6] == "!"
    if (max(fy, fa, fb, 0L, na.rm = TRUE) > tot || tot < 1 || tot > 11) return(bad("more planted errors found than planted"))
  } else if (pt != "NA") return(bad("planted_total without planted_found"))
  if (aa != "NA") {
    m <- regmatches(aa, regexec("^([0-9]+)/([0-9]+)$", aa))[[1]]
    if (length(m) != 3 || as.integer(m[2]) > as.integer(m[3])) return(bad("ai_flags_accepted must be accepted/total"))
    acc <- as.integer(m[2]); nfl <- as.integer(m[3])
  }
  flag <- c(if (abs(num[1]) > 30) "|gap|>30", if (dv > 0) paste0(dv, " deviation(s)"), if (seen) "plan made after seeing the real results")
  list(row = data.frame(code = f[["code"]], gap = num[1], lo = num[2], hi = num[3], p = p, n = n, scale = f[["scale"]],
                        rank_in = f[["rank_in"]], covariates = f[["covariates"]], card = f[["card"]], models = f[["models"]],
                        deviations = dv, after_data = seen, found_you = fy, found_A = fa, found_B = fb, planted_total = tot, late_review = late, blanket = blanket,
                        ai_accepted = acc, ai_flags = nfl, flagged = length(flag) > 0, flag = paste(flag, collapse = "; "),
                        source = src, line = paste(f, collapse = ";"), stringsAsFactors = FALSE), why = NA)
}

read_lines_from <- function(path) {   # -> list(rows, rejected, ignored)
  rows <- list(); rej <- data.frame(where = character(0), text = character(0), why = character(0), stringsAsFactors = FALSE); ign <- 0L
  add_line <- function(txt, where) {
    txt <- gsub("\"\"", "\"", sub("^\ufeff", "", txt))
    pos <- regexpr(LINE_RX, txt)
    if (pos < 0) {
      if (grepl(";", txt)) rej[nrow(rej) + 1, ] <<- list(where, substr(txt, 1, 120), "not a 15-field line with a code word")
      else ign <<- ign + 1L
      return()
    }
    hit <- regmatches(txt, pos)
    if (substr(txt, pos + attr(pos, "match.length"), pos + attr(pos, "match.length")) == ";" ||
        (pos > 1 && substr(txt, pos - 1, pos - 1) == ";")) {
      rej[nrow(rej) + 1, ] <<- list(where, substr(txt, 1, 120), "more than 15 fields")
      return()
    }
    v <- validate(strsplit(hit, ";", fixed = TRUE)[[1]], where)
    if (is.null(v$row)) rej[nrow(rej) + 1, ] <<- list(where, hit, v$why) else rows[[length(rows) + 1]] <<- v$row
  }
  if (dir.exists(path)) {
    for (f in list.files(path, pattern = "\\.json$", full.names = TRUE, recursive = TRUE)) {
      j <- tryCatch(json_parse(read_text(f)), error = function(e) NULL)
      code <- tolower(sub("\\.json$", "", basename(f)))
      if (is.null(j)) { rej[nrow(rej) + 1, ] <- list(basename(f), "", "not JSON"); next }
      fo <- tryCatch(as.formula(j$model, env = baseenv()), error = function(e) NULL)
      rhs <- if (is.null(fo)) character(0) else all.vars(fo[[3]])
      sub_r <- if (is.null(j$subset_r)) "" else as.character(j$subset_r)
      f2 <- function(x) if (is.numeric(x) && length(x) == 1) sprintf("%.2f", x) else "NA"
      line <- c(code, f2(j$gap_pct), f2(j$ci_low), f2(j$ci_high),
                if (is.numeric(j$p_value) && length(j$p_value) == 1) sprintf("%.4f", j$p_value) else "NA",
                if (is.numeric(j$n) && length(j$n) == 1) as.character(j$n) else "NA",
                if (!is.null(fo) && gsub("\\s", "", deparse(fo[[2]])) == "salary") "dollar" else "log",
                if (grepl("rank", sub_r)) "subset" else if ("rank" %in% rhs) "yes" else "no",
                paste(unlist(j$covariates), collapse = "+"), "NA", paste(gsub("\\s", "", unlist(j$ai_models_used)), collapse = "+"),
                length(unlist(j$deviations_from_prereg)), "NA", "NA", "NA")
      v <- validate(line, basename(f))
      if (is.null(v$row)) rej[nrow(rej) + 1, ] <- list(basename(f), paste(line, collapse = ";"), v$why) else rows[[length(rows) + 1]] <- v$row
    }
    # submission lines after the JSON files, so a full line (with the review scores) wins over a bare result.json
    for (f in list.files(path, pattern = "\\.txt$", full.names = TRUE, recursive = TRUE))
      for (l in readLines(f, warn = FALSE, encoding = "UTF-8")) add_line(l, basename(f))
  } else {
    # A CSV with a "Submission..." column (saved from a shared table): read only that column, so a semicolon or a
    # line break in a free-text answer (Findings, Conclusion) is not mistaken for a broken submission line.
    tab <- if (grepl("\\.csv$", path, ignore.case = TRUE))
      tryCatch(utils::read.csv(text = sub("^\ufeff", "", readLines(path, warn = FALSE, encoding = "UTF-8")), colClasses = "character",
                               check.names = FALSE), error = function(e) NULL)
    col <- if (!is.null(tab)) grep("^\\s*submission", names(tab), ignore.case = TRUE)[1] else NA
    if (!is.na(col)) {
      for (k in seq_len(nrow(tab))) add_line(tab[[col]][k], paste0(basename(path), " row ", k + 1))
    } else {
      ln <- readLines(path, warn = FALSE, encoding = "UTF-8")
      for (k in seq_along(ln)) add_line(ln[k], paste0(basename(path), ":", k))
    }
  }
  list(rows = if (length(rows)) do.call(rbind, rows) else NULL, rejected = rej, ignored = ign)
}
`%||%` <- function(a, b) if (is.null(a)) b else a

dedupe <- function(d) {
  if (is.null(d) || !nrow(d)) return(list(d = d, notes = character(0)))
  notes <- character(0)
  # the LAST line each code word sent is the one that counts (X, Y, X keeps X); then say what was dropped
  last <- !duplicated(d$code, fromLast = TRUE)
  dropped <- d[!last, , drop = FALSE]
  keep <- d[last, , drop = FALSE]
  if (nrow(dropped)) {
    exact <- dropped$line %in% keep$line[match(dropped$code, keep$code)] & dropped$line == keep$line[match(dropped$code, keep$code)]
    if (any(exact)) notes <- c(notes, sprintf("%d exact duplicate line(s) dropped", sum(exact)))
    if (any(!exact)) notes <- c(notes, sprintf("code %s sent different lines: kept the last", paste(unique(dropped$code[!exact]), collapse = ", ")))
  }
  list(d = keep, notes = notes)
}

# ---------------------------------------------------------------- read
cls <- read_lines_from(input)
dd <- dedupe(cls$rows); class_d <- dd$d
if (is.null(class_d) || !nrow(class_d)) stop("no valid lines in ", input)
class_d$group <- "class"
ai_d <- NULL
if (!is.null(opt("--ai-alone"))) {
  runs <- utils::read.csv(opt("--ai-alone"), stringsAsFactors = FALSE)
  ok <- runs[runs$status == "PASS" & nzchar(runs$line), , drop = FALSE]
  rr <- lapply(seq_len(nrow(ok)), function(k) validate(strsplit(ok$line[k], ";", fixed = TRUE)[[1]], paste0("ai-alone run ", ok$run[k])))
  good <- Filter(function(v) !is.null(v$row), rr)
  if (length(good)) {
    ai_d <- do.call(rbind, lapply(good, `[[`, "row"))
    ai_d$group <- paste0("AI alone", ifelse(ok$card_mode[vapply(rr, function(v) !is.null(v$row), TRUE)] == "no-card", " (no card)", ""))
  }
  say(sprintf("AI-alone file: %d runs, %d PASS, %d valid lines", nrow(runs), nrow(ok), length(good)))
}

# ---------------------------------------------------------------- tables
grp <- function(d, by) {
  s <- split(d, d[[by]])
  do.call(rbind, lapply(names(s), function(k) { x <- s[[k]]
    data.frame(grouping = by, value = k, n = nrow(x), median_gap = round(median(x$gap), 2), min_gap = round(min(x$gap), 2),
               max_gap = round(max(x$gap), 2), share_ci_below_0 = round(mean(x$hi < 0), 2), stringsAsFactors = FALSE) }))
}
both <- rbind(class_d, ai_d)
groups <- rbind(grp(class_d, "rank_in"), grp(class_d, "scale"), grp(class_d, "card"), grp(class_d, "models"),
                if (!is.null(ai_d)) grp(both, "group"))
utils::write.csv(class_d[, setdiff(names(class_d), "line")], file.path(out, "valid.csv"), row.names = FALSE)
utils::write.csv(cls$rejected, file.path(out, "rejected.csv"), row.names = FALSE)
utils::write.csv(groups, file.path(out, "groups.csv"), row.names = FALSE)
pl <- class_d[!is.na(class_d$planted_total), , drop = FALSE]
share <- function(x, d = pl) { k <- !is.na(x); if (any(k)) round(sum(x[k]) / sum(d$planted_total[k]), 2) else NA }
det <- if (nrow(pl)) data.frame(
  students = nrow(pl), planted_errors = sum(pl$planted_total),
  found_by_students = sum(pl$found_you, na.rm = TRUE), found_by_reviewer_A = sum(pl$found_A, na.rm = TRUE), found_by_reviewer_B = sum(pl$found_B, na.rm = TRUE),
  share_students = share(pl$found_you),
  share_reviewer_A = share(pl$found_A), share_reviewer_B = share(pl$found_B),
  late_reviews = sum(pl$late_review), blanket_reviews = sum(pl$blanket),
  share_students_clean = { cl <- pl[!pl$late_review & !pl$blanket, , drop = FALSE]; if (nrow(cl)) share(cl$found_you, cl) else NA }, ai_flags_total = sum(pl$ai_flags, na.rm = TRUE), ai_flags_accepted = sum(pl$ai_accepted, na.rm = TRUE)) else
  data.frame(students = 0)
utils::write.csv(det, file.path(out, "detection.csv"), row.names = FALSE)

# ---------------------------------------------------------------- plots
COL <- c(class = "#1f4e79", "AI alone" = "#c55a11", "AI alone (no card)" = "#7f6000")
png(file.path(out, "forest.png"), width = 1400, height = max(700, 22 * nrow(both) + 160), res = 130)
o <- both[order(both$gap), ]
par(mar = c(4.5, 9, 3, 1))
y <- seq_len(nrow(o))
plot(o$gap, y, xlim = range(c(o$lo, o$hi, 0)), yaxt = "n", ylab = "", xlab = "Salary gap, women vs men (%), 95% CI",
     pch = ifelse(o$flagged, 1, ifelse(o$group == "class", 19, 17)), col = COL[o$group],
     main = sprintf("Many analysts, one dataset: %d class estimates%s", sum(o$group == "class"),
                    if (!is.null(ai_d)) sprintf(" + %d AI-alone", nrow(ai_d)) else ""))
segments(o$lo, y, o$hi, y, col = COL[o$group])
abline(v = 0, lty = 2); abline(v = median(class_d$gap), col = COL["class"], lty = 3)
axis(2, at = y, labels = o$code, las = 1, cex.axis = 0.6)
legend("bottomright", bty = "n", cex = 0.8, legend = c(names(COL)[names(COL) %in% o$group], "flagged (open)"),
       col = c(COL[names(COL) %in% o$group], "black"), pch = c(c(19, 17, 17)[names(COL) %in% o$group], 1))
invisible(dev.off())
png(file.path(out, "histogram.png"), width = 1200, height = 800, res = 130)
br <- seq(floor(min(both$gap)) - 1, ceiling(max(both$gap)) + 1, by = 1)
hist(class_d$gap, breaks = br, col = "#9dc3e6", border = "white", main = "Class estimates of the gap",
     xlab = "Salary gap, women vs men (%)", ylab = "Students")
if (!is.null(ai_d)) rug(ai_d$gap, col = COL["AI alone"], lwd = 2)
abline(v = 0, lty = 2)
invisible(dev.off())

silb <- NULL
if ("--silberzahn" %in% args) {
  cache <- file.path(out, "silberzahn_2018_team_ORs.csv")
  if (!file.exists(cache)) tryCatch(utils::download.file("https://osf.io/download/fa743/", cache, mode = "wb", quiet = TRUE),
                                    error = function(e) say("Could not download the Silberzahn file: ", conditionMessage(e)))
  if (file.exists(cache) && !identical(sha256_file(cache), "203ffd998fe997b160ad5d4cb08b880aa6c326c97514e2361682aa41ece4ed09")) {
    say("The file from OSF is not the one this script was written for, so its picture is left out."); unlink(cache)
  }
  if (file.exists(cache)) {
    silb <- utils::read.csv(cache, stringsAsFactors = FALSE)
    if (!all(c("Team", "OR", "OR_lo", "OR_hi") %in% names(silb))) { say("The Silberzahn file has unexpected columns; panel skipped."); silb <- NULL }
  }
  if (!is.null(silb)) {
    s <- silb[order(silb$OR), ]
    png(file.path(out, "silberzahn_published.png"), width = 1200, height = 900, res = 130)
    par(mar = c(5, 5, 4, 1))
    yy <- seq_len(nrow(s))
    plot(s$OR, yy, log = "x", xlim = range(c(s$OR_lo, s$OR_hi)), pch = 19, yaxt = "n", ylab = "Team",
         xlab = "Odds ratio, dark- vs light-skin players' red cards (95% CI)",
         main = sprintf("Published evidence: %d expert teams, one dataset\nSilberzahn et al. (2018), red-card data (osf.io/c9mkx, CC0)", nrow(s)))
    segments(s$OR_lo, yy, s$OR_hi, yy); abline(v = 1, lty = 2)
    axis(2, at = yy, labels = s$Team, las = 1, cex.axis = 0.6)
    invisible(dev.off())
  }
}

# ---------------------------------------------------------------- summary
sm <- c(
  sprintf("Class: %d valid estimates; %d rejected lines; %d other lines ignored. %s", nrow(class_d), nrow(cls$rejected), cls$ignored,
          paste(dd$notes, collapse = "; ")),
  sprintf("Gap women vs men: median %.1f%%, range %.1f%% to %.1f%%; CI below 0 in %d of %d; flagged %d.",
          median(class_d$gap), min(class_d$gap), max(class_d$gap), sum(class_d$hi < 0), nrow(class_d), sum(class_d$flagged)),
  if (!is.null(ai_d)) sprintf("AI alone: %d estimates, median %.1f%%, range %.1f%% to %.1f%%.", nrow(ai_d), median(ai_d$gap), min(ai_d$gap), max(ai_d$gap)),
  if (nrow(pl)) { pc <- function(x) if (is.na(x)) "not rated" else sprintf("%.0f%%", 100 * x)
    sprintf("Planted errors caught, by those who rated them: students %s, reviewer A %s, reviewer B %s.", pc(det$share_students), pc(det$share_reviewer_A), pc(det$share_reviewer_B)) },
  if (nrow(pl) && !is.na(det$share_students_clean)) sprintf("  Without the %d late and %d blanket reviews (marked * and ! in the line): students found %.0f%%.",
                        det$late_reviews, det$blanket_reviews, 100 * det$share_students_clean),
  if (!is.null(silb)) sprintf("Silberzahn et al. (2018): %d teams, OR %.2f to %.2f (published evidence, separate panel).", nrow(silb), min(silb$OR), max(silb$OR)))
writeLines(sm, file.path(out, "summary.txt"))
say(paste(sm, collapse = "\n"))
say("By grouping (groups.csv):")
print(groups, row.names = FALSE)
if (nrow(cls$rejected)) { say("Rejected lines (rejected.csv):"); print(cls$rejected, row.names = FALSE) }
say("Written to ", normalizePath(out), ": forest.png, histogram.png, groups.csv, detection.csv, valid.csv, rejected.csv, summary.txt",
    if (!is.null(silb)) ", silberzahn_published.png" else "")
