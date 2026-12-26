# report_gap.R - the kit's helpers for PREREG.Rmd Base R only.
#
#   source("report_gap.R")
#   d   <- load_salaries("simulated")            # planning data; "real" only after PREREG.Rmd is locked
#   fit <- lm(log(salary) ~ female + discipline + yrs.since.phd, data = d)
#   g   <- report_gap(fit)                       # % gap women vs men, 95% CI, p, n
#   write_result(g, fit, covariates = c("discipline", "yrs.since.phd"), exclusions = "none",
#                ai_models_used = c("none"))
#
# The one number everybody reports: the salary gap, women vs men, in percent (negative = women paid less).
#   log-salary model:    100 * (exp(b_female) - 1), the same transform on both CI ends
#   dollar-salary model: 100 * b_female / mean salary of the men in the analysed sample, same scaling on the CI
# Columns in load_salaries(): rank, discipline, yrs.since.phd, yrs.service, sex, salary, plus
#   female (1 = woman, 0 = man), male (1 = man), log_salary (= log(salary)).

local({
  here <- if (file.exists("tools/kitlib.R")) "tools/kitlib.R" else stop("Run this from the kit folder (tools/kitlib.R not found).")
  sys.source(here, envir = globalenv())
})

# load_salaries("simulated"): the simulated random data (salaries_sim.csv) - use it to plan, any time.
# load_salaries("real"):      salaries.csv - only after lock.R has locked PREREG.Rmd.
# Changing "simulated" to "real" in PREREG.Rmd is the ONE edit allowed after the lock.
load_salaries <- function(source = c("simulated", "real")) {
  source <- match.arg(source)
  if (source == "simulated") {
    d <- salaries_sim()
    lab <- "simulated random data (salaries_sim.csv: every column shuffled, so no real effects; for planning only)"
  } else {
    st <- lock_status()
    if (!isTRUE(st$ok)) {
      log_run("refused: real data asked for before the lock")
      stop("load_salaries(\"real\") refused: ", st$why,
           "
The real data open only after PREREG.Rmd is signed and locked: run lock.R.", call. = FALSE)
    }
    log_run("ran: real data loaded")
    d <- salaries_raw()
    lab <- "the real data (Salaries, R package carData; Fox & Weisberg, 2019)"
  }
  assign("KIT_DATA_SOURCE", source, envir = globalenv())
  attr(d, "data_label") <- lab
  attr(d, "data_source") <- source
  d
}
.gap_scale <- function(fit) {
  lhs <- paste(deparse(formula(fit)[[2]]), collapse = "")
  lhs <- gsub("\\s", "", lhs)
  if (lhs %in% c("log(salary)", "log_salary")) return("log")
  if (lhs == "salary") return("dollar")
  stop("The outcome must be log(salary), log_salary or salary; this model has ", lhs, call. = FALSE)
}

.gap_term <- function(fit) {
  # The sex variable may appear only once, as a plain main effect: with an interaction (female * rank) or a
  # second sex term (I(female * yrs.since.phd)) the main coefficient is a subgroup gap, not THE gap.
  labs <- attr(stats::terms(fit), "term.labels")
  sex_terms <- labs[vapply(labs, function(l) any(c("female", "male", "sex") %in% all.vars(str2lang(l))), TRUE)]
  if (length(sex_terms) > 1 || (length(sex_terms) == 1 && !sex_terms %in% c("female", "male", "sex")))
    stop("The sex variable must appear exactly once, as a main effect (female, male or sex), with no interaction ",
         "or transformation; this model has: ", paste(sex_terms, collapse = ", "),
         ". An interaction gives a subgroup gap, not the gap; put it in robustness = list(...) instead.", call. = FALSE)
  cf <- names(coef(fit))
  if ("female" %in% cf) return(list(term = "female", sign = 1))
  if ("sexFemale" %in% cf) return(list(term = "sexFemale", sign = 1))
  if ("sexMale" %in% cf) return(list(term = "sexMale", sign = -1))
  if ("male" %in% cf) return(list(term = "male", sign = -1))
  stop("No sex term in the model. Use female (1 = woman) or sex as a predictor (a main effect, not only an interaction).",
       call. = FALSE)
}

# Transform a coefficient on the women-vs-men scale into a % gap.
.to_pct <- function(b, scale, men_mean) if (scale == "log") 100 * (exp(b) - 1) else 100 * b / men_mean

report_gap <- function(fit, level = 0.95, vcov. = NULL, boot = 0, seed = NULL, data = NULL) {
  if (!inherits(fit, "lm") || inherits(fit, "glm")) stop("report_gap() needs a model made with lm().", call. = FALSE)
  scale <- .gap_scale(fit)
  tm <- .gap_term(fit)
  mf <- model.frame(fit)
  dat <- if (!is.null(data)) data else eval(fit$call$data, environment(formula(fit)))
  used <- if (!is.null(dat)) dat[rownames(mf), , drop = FALSE] else NULL
  sal <- if (!is.null(used) && "salary" %in% names(used)) used$salary else exp(mf[[1]])
  sexv <- if (!is.null(used) && "sex" %in% names(used)) used$sex else NULL
  if (is.null(sexv)) stop("report_gap() needs the data to have the sex column (use load_salaries()).", call. = FALSE)
  men_mean <- mean(sal[sexv == "Male"])
  b <- tm$sign * unname(coef(fit)[tm$term])
  df <- fit$df.residual
  if (boot > 0) {
    if (is.null(seed)) stop("A bootstrap needs a seed: report_gap(fit, boot = 2000, seed = <your seed>).", call. = FALSE)
    set.seed(seed)
    n <- nrow(used)
    draws <- vapply(seq_len(boot), function(k) {
      idx <- sample.int(n, n, replace = TRUE)
      f2 <- lm(formula(fit), data = used[idx, , drop = FALSE])
      bb <- tm$sign * unname(coef(f2)[tm$term])
      mm <- mean(used$salary[idx][used$sex[idx] == "Male"])
      .to_pct(bb, scale, mm)
    }, 0)
    a <- (1 - level) / 2
    ci <- unname(quantile(draws, c(a, 1 - a), type = 7))
    p <- NA_real_
    se_type <- paste0("bootstrap percentile, ", boot, " draws, seed ", seed)
  } else {
    V <- if (is.null(vcov.)) vcov(fit) else vcov.
    se <- sqrt(V[tm$term, tm$term])
    q <- qt(1 - (1 - level) / 2, df)
    ci_b <- sort(c(b - q * se, b + q * se))
    ci <- .to_pct(ci_b, scale, men_mean)
    p <- 2 * pt(abs(b / se), df, lower.tail = FALSE)
    se_type <- if (is.null(vcov.)) "classical" else "custom vcov"
  }
  list(gap_pct = .to_pct(b, scale, men_mean), ci_low = min(ci), ci_high = max(ci), p_value = p,
       n = nrow(mf), scale = scale, term = tm$term, se_type = se_type,
       model = paste(deparse(formula(fit), width.cutoff = 500L), collapse = ""))
}

# The AI models you used: read from the line "Models used: ..." in AI-LOG.txt (so PREREG.Rmd never needs to change).
models_from_log <- function(f = "AI-LOG.txt") {
  t <- read_text(f); if (is.null(t)) return("none")
  ln <- strsplit(t, "\n", fixed = TRUE)[[1]]
  m <- ln[startsWith(ln, "Models used:")]
  if (!length(m)) return("none")
  x <- trimws(strsplit(sub("^Models used:[[:space:]]*", "", m[1]), ",")[[1]]); x <- x[nzchar(x)]
  if (length(x)) x else "none"
}

write_result <- function(g, fit = NULL, covariates = character(0), exclusions = "none", subset_r = "",
                         deviations_from_prereg = character(0), ai_models_used = models_from_log(),
                         robustness = NULL,
                         file = if (identical(get0("KIT_DATA_SOURCE", envir = globalenv()), "real")) "result.json" else "result-simulated.json") {
  card <- tryCatch(read_card(), error = function(e) list(seed = NA))
  res <- list(
    gap_pct = g$gap_pct, ci_low = g$ci_low, ci_high = g$ci_high,
    p_value = if (is.na(g$p_value)) NULL else g$p_value,
    n = g$n, model = g$model, method = "lm", se_type = g$se_type,
    covariates = as.list(covariates), exclusions = exclusions, subset_r = subset_r,
    deviations_from_prereg = as.list(deviations_from_prereg),
    ai_models_used = as.list(ai_models_used),
    seed = suppressWarnings(as.integer(card$seed)))
  if (!is.null(robustness)) res$robustness <- robustness
  write_text(json_write(res), file)
  say(sprintf("Gap women vs men: %.1f%% [%.1f, %.1f], p = %s, n = %d  ->  written to %s",
              g$gap_pct, g$ci_low, g$ci_high, if (is.na(g$p_value)) "NA" else formatC(g$p_value, digits = 3, format = "f"),
              g$n, file))
  invisible(res)
}
