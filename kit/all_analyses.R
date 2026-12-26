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
  if (!isTRUE(lock_status()$ok)) log_run("ran: all_analyses.R before the lock")
  d <- salaries_raw()
  covs <- c("discipline", "yrs.since.phd", "yrs.service", "rank")
  grid <- expand.grid(c(list(outcome = c("log(salary)", "salary")), setNames(rep(list(c(FALSE, TRUE)), 4), covs)), stringsAsFactors = FALSE)
  one <- function(k) {
    f <- paste(grid$outcome[k], "~", paste(c("female", covs[unlist(grid[k, covs])]), collapse = " + "))
    fit <- lm(as.formula(f), data = d)
    g <- report_gap(fit, data = d)
    data.frame(model = f, rank_in = grid$rank[k], gap = g$gap_pct, low = g$ci_low, high = g$ci_high, p = g$p_value)
  }
  a <- do.call(rbind, lapply(seq_len(nrow(grid)), one))
  a <- a[order(a$rank_in, a$gap), ]
  out <- a
  for (v in c("gap", "low", "high")) out[[v]] <- round(out[[v]], 2)
  out$p <- signif(out$p, 3)
  utils::write.csv(out, "all-analyses.csv", row.names = FALSE)

  # your number is stored with fewer digits: a tolerance keeps your own analysis from counting as a larger one
  me <- if (file.exists("result.json")) tryCatch(json_parse(read_text("result.json")), error = function(e) NULL) else NULL
  if (!is.null(me) && !all(vapply(me[c("gap_pct", "ci_low", "ci_high")], is.numeric, TRUE))) me <- NULL
  red <- "#98182a"; blue <- "#0f2347"
  grDevices::png("ALL-ANALYSES.png", width = 1600, height = 1000, res = 150)
  par(mar = c(6.2, 5, 3.5, 1))
  x <- seq_len(nrow(a)); xl <- c(0, nrow(a) + if (is.null(me)) 1 else 3)
  plot(x, a$gap, xlim = xl, ylim = range(a$low, a$high, me$ci_low, me$ci_high, 0), pch = ifelse(a$rank_in, 18, 19), cex = 1.3, xaxt = "n",
       col = ifelse(a$rank_in, blue, red), xlab = "", ylab = "Pay gap, women compared with men (%)", main = "The same 397 professors, 32 analyses", las = 1)
  segments(x, a$low, x, a$high, col = ifelse(a$rank_in, blue, red), lwd = 2)
  abline(h = 0, lty = 2)
  if (!is.null(me)) {
    points(nrow(a) + 2, me$gap_pct, pch = 8, cex = 2, lwd = 3)
    segments(nrow(a) + 2, me$ci_low, nrow(a) + 2, me$ci_high, lwd = 4)
    axis(1, at = nrow(a) + 2, labels = "YOU", font = 2)
  }
  axis(1, at = c(8.5, 24.5), labels = c("rank left out (circles)", "same rank compared (diamonds)"), tick = FALSE)
  mtext("Lines are 95% confidence intervals. Our own analyses, not 32 research teams. Data: Salaries, R package carData.", side = 1, line = 4.5, cex = .8)
  invisible(grDevices::dev.off())

  excl <- function(z) sum(z$high < 0 | z$low > 0)
  say(sprintf("32 analyses of the same data: the gap runs from %.1f%% to %.1f%%.", min(a$gap), max(a$gap)))
  say(sprintf("  Rank left out:       %d of %d intervals exclude zero.", excl(a[!a$rank_in, ]), sum(!a$rank_in)))
  say(sprintf("  Same rank compared:  %d of %d intervals exclude zero.", excl(a[a$rank_in, ]), sum(a$rank_in)))
  say("  An interval that includes zero does not show that there is no gap: it fits a gap too.")
  if (!is.null(me)) say(sprintf("  Yours: %.1f%% [%.1f, %.1f]; %d of the 32 found a larger gap in the same direction.", me$gap_pct, me$ci_low, me$ci_high, sum(a$gap < me$gap_pct - 0.005)))
  say("Written: ALL-ANALYSES.png and all-analyses.csv")
  TRUE
}
kit_finish(all_main())
