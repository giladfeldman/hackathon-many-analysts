# all_analyses.R - puts your estimate among all 32 analyses of one kind: salary in dollars or on a log scale, with or without
# discipline, years since the PhD, years of service, and rank. They are our own analyses of the same 397 people, not other researchers.
# Started from the menu (double-click the start file), by the AI, or in RStudio with the Source button.
# Makes ALL-ANALYSES.png and all-analyses.csv. It shows the real data: before the lock it asks for --now.
if (!file.exists("tools/home.R")) { .f <- tryCatch(sys.frame(1)$ofile, error = function(e) NULL); if (is.null(.f)) { .a <- grep("^--file=", commandArgs(FALSE), value = TRUE); if (length(.a)) .f <- sub("^--file=", "", .a[1]) }; if (!is.null(.f) && file.exists(file.path(dirname(.f), "tools", "home.R"))) setwd(dirname(normalizePath(.f))) }
source("tools/home.R")
source("report_gap.R")

all_main <- function() {
  if (!isTRUE(lock_status()$ok) && !"--now" %in% KIT_ARGS) {
    say("Your plan is not locked. This picture shows the real results, so a plan made afterwards is no longer made blind.")
    say("To see it anyway, choose step 4.2 in the menu and answer y.")
    return(FALSE)
  }
  log_run("ran: all_analyses.R")   # also after the lock: a plan that is locked again later was then made after a look at the results
  d <- salaries_raw()
  covs <- c("discipline", "yrs.since.phd", "yrs.service", "rank")
  grid <- expand.grid(c(list(outcome = c("log(salary)", "salary")), setNames(rep(list(c(FALSE, TRUE)), 4), covs)), stringsAsFactors = FALSE)
  one <- function(k) {
    f <- paste(grid$outcome[k], "~", paste(c("female", covs[unlist(grid[k, covs])]), collapse = " + "))
    fit <- lm(as.formula(f), data = d)
    g <- report_gap(fit, data = d)
    data.frame(model = f, log = grid$outcome[k] == "log(salary)", discipline = grid$discipline[k], phd = grid$yrs.since.phd[k], service = grid$yrs.service[k], rank_in = grid$rank[k], gap = g$gap_pct, low = g$ci_low, high = g$ci_high, p = g$p_value)
  }
  a <- do.call(rbind, lapply(seq_len(nrow(grid)), one))
  a <- a[order(a$rank_in, a$gap), ]
  out <- a[, setdiff(names(a), c("log", "discipline", "phd", "service"))]
  for (v in c("gap", "low", "high")) out[[v]] <- round(out[[v]], 2)
  out$p <- signif(out$p, 3)
  utils::write.csv(out, "all-analyses.csv", row.names = FALSE)

  # your number is stored with fewer digits: a tolerance keeps your own analysis from counting as a larger one
  me <- if (file.exists("result.json") && isTRUE(lock_status()$ok)) tryCatch(json_parse(read_text("result.json")), error = function(e) NULL) else NULL
  if (!is.null(me) && !all(vapply(me[c("gap_pct", "ci_low", "ci_high")], is.numeric, TRUE))) me <- NULL
  # is the learner's analysis one of the 32? The same outcome, the same things held equal, all 397 people
  same_thing <- c("\\b(sexMale|sexFemale|sex|male)\\b" = "female", "\\blog_salary\\b" = "log(salary)")   # other names for the same column
  mine <- if (is.null(me)) NULL else tryCatch(stats::as.formula(Reduce(function(s, k) gsub(k, same_thing[[k]], s, perl = TRUE), names(same_thing), me$model), env = baseenv()), error = function(e) NULL)
  # the same number too: a weighted analysis has the same formula and is another analysis
  one_of_them <- !is.null(mine) && identical(as.integer(me$n), SALARIES_N) && any(mapply(function(m, gap) {
    f <- stats::as.formula(m)
    abs(gap - me$gap_pct) < 0.005 && identical(deparse(f[[2]]), deparse(mine[[2]])) && setequal(attr(stats::terms(f), "term.labels"), attr(stats::terms(mine), "term.labels")) }, a$model, a$gap))
  red <- "#98182a"; blue <- "#0f2347"
  grDevices::png("ALL-ANALYSES.png", width = 1600, height = 1250, res = 150)
  par(mar = c(12, 9, 3.5, 1), xpd = FALSE)
  x <- seq_len(nrow(a)); xl <- c(0, nrow(a) + if (is.null(me)) 1 else 3)
  plot(x, a$gap, xlim = xl, ylim = range(a$low, a$high, me$ci_low, me$ci_high, 0), pch = ifelse(a$rank_in, 18, 19), cex = 1.3, xaxt = "n",
       col = ifelse(a$rank_in, blue, red), xlab = "", ylab = "", main = "The same 397 professors, 32 analyses", las = 1)
  segments(x, a$low, x, a$high, col = ifelse(a$rank_in, blue, red), lwd = 2)
  abline(h = 0, lty = 2)
  mtext("Pay gap, women compared with men (%)", side = 2, line = 3)
  if (!is.null(me)) {
    points(nrow(a) + 2, me$gap_pct, pch = 8, cex = 2, lwd = 3)
    segments(nrow(a) + 2, me$ci_low, nrow(a) + 2, me$ci_high, lwd = 4)
    axis(1, at = nrow(a) + 2, labels = "YOU", font = 2)
  }
  axis(1, at = c(8.5, 24.5), labels = c("rank left out (circles)", "same rank compared (diamonds)"), tick = FALSE, line = -.5)
  # below every dot: the other choices behind it. A filled square means yes
  what <- list("log scale (empty: dollars)" = a$log, "same discipline" = a$discipline, "same years since PhD" = a$phd, "same years of service" = a$service)
  # the same squares for your own analysis, read from the model that was fitted
  yours <- if (is.null(mine)) NULL else { v <- all.vars(mine[[3]]); c(grepl("log", paste(deparse(mine[[2]]), collapse = "")), c("discipline", "yrs.since.phd", "yrs.service") %in% v) }
  usr <- par("usr"); step <- (usr[4] - usr[3]) / par("pin")[2] * .2
  for (i in seq_along(what)) {
    y <- usr[3] - step * (i + 2)
    points(x, rep(y, length(x)), pch = ifelse(what[[i]], 15, 0), cex = .9, col = ifelse(a$rank_in, blue, red), xpd = NA)
    if (!is.null(yours)) points(nrow(a) + 2, y, pch = if (yours[i]) 15 else 0, cex = .9, xpd = NA)
    text(usr[1], y, names(what)[i], adj = 1, cex = .75, xpd = NA)
  }
  mtext("Lines are 95% confidence intervals. Our own analyses, not 32 research teams. Data: Salaries, R package carData.", side = 1, line = 9.5, cex = .8, at = mean(xl) - 2)
  invisible(grDevices::dev.off())

  excl <- function(z) sum(z$high < 0 | z$low > 0)
  say(sprintf("32 analyses of the same data: the gap runs from %.1f%% to %.1f%%.", min(a$gap), max(a$gap)))
  say(sprintf("  Rank left out:       %d of %d intervals exclude zero.", excl(a[!a$rank_in, ]), sum(!a$rank_in)))
  say(sprintf("  Same rank compared:  %d of %d intervals exclude zero.", excl(a[a$rank_in, ]), sum(a$rank_in)))
  say("  An interval that includes zero does not show that there is no gap: it fits a gap too.")
  if (!is.null(me)) say(sprintf("  Yours: %.1f%% [%.1f, %.1f]; %d of the 32 numbers are lower than yours (women earn less still). Your analysis is %s.", me$gap_pct, me$ci_low, me$ci_high, sum(a$gap < me$gap_pct - 0.005),
                                if (one_of_them) "one of the 32" else "not one of the 32: it makes another choice, such as leaving people out"))
  else if (file.exists("result.json")) say("  Your own result is left out: the plan is not locked as it stands now, so the result may belong to another version.")
  say("Written: ALL-ANALYSES.png and all-analyses.csv")
  TRUE
}
kit_finish(all_main())
