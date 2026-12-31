# start.R - prepares this folder: checks R, installs the R Markdown tools if they are missing, draws your code word,
# a point of view and a seed (card.txt), and writes the prompt files for the AI.
# Started from the menu (double-click the start file), by the AI, or in RStudio with the Source button.
# Options:  --cards (list the points of view)   --card C05 (choose one)   --new (draw again; only before you lock)
if (!file.exists("tools/home.R")) { .f <- tryCatch(sys.frame(1)$ofile, error = function(e) NULL); if (is.null(.f)) { .a <- grep("^--file=", commandArgs(FALSE), value = TRUE); if (length(.a)) .f <- sub("^--file=", "", .a[1]) }; if (!is.null(.f) && file.exists(file.path(dirname(.f), "tools", "home.R"))) setwd(dirname(normalizePath(.f))) }
source("tools/home.R")

CARDS <- c(
  C01 = "Think like a labour economist.",
  C02 = "Worry most about confounding: what else differs between the women and the men?",
  C03 = "Worry most about outliers and influential cases.",
  C04 = "Prefer the simplest model that answers the question.",
  C05 = "Think like an HR pay-equity auditor.",
  C06 = "Look at the plots first, then choose.",
  C07 = "Think like a sceptical journal reviewer who hunts for overclaiming.",
  C08 = "Worry most about variables that may be mediators rather than confounders.",
  C09 = "Worry most about the small number of women (39) and what it does to precision.",
  C10 = "Think like a statistician who checks model assumptions (residuals, nonlinearity).",
  C11 = "Think like a policy maker who needs one clear, defensible number.",
  C12 = "Compare like with like: only people who are truly comparable.")
ADJ <- c("amber", "brave", "calm", "dusty", "eager", "fuzzy", "gentle", "happy", "icy", "jolly", "kind", "lucky",
         "mellow", "noble", "olive", "proud", "quiet", "rapid", "silver", "tidy", "urban", "vivid", "witty", "young")
ANIMAL <- c("otter", "falcon", "panda", "heron", "lynx", "koala", "badger", "gecko", "ibis", "marten", "newt",
            "orca", "puffin", "quail", "raven", "seal", "tapir", "viper", "walrus", "yak", "zebra", "bison", "crane", "dingo")

new_card <- "--new" %in% KIT_ARGS
# --card C05: choose your approach card yourself (instead of a random draw); --cards lists them
.ci <- match("--card", KIT_ARGS)
chosen_card <- if (!is.na(.ci) && .ci < length(KIT_ARGS)) toupper(KIT_ARGS[.ci + 1]) else NA_character_
if (!is.na(chosen_card) && !chosen_card %in% names(CARDS)) {
  say("There is no card ", chosen_card, ". The cards are:")
  for (k in names(CARDS)) say("  ", k, "  ", CARDS[[k]])
  quit(status = 1)
}
if ("--cards" %in% KIT_ARGS) {
  say("The points of view (choose one with: Rscript start.R --card C05):")
  for (k in names(CARDS)) say("  ", k, "  ", CARDS[[k]])
  quit(status = 0)
}
if (!is.na(chosen_card)) new_card <- TRUE
ok <- TRUE

rule_line()
say("Many analysts - start.R (kit ", KIT_VERSION, ")")
rule_line()

# ---- 1. R itself
rv <- getRversion()
say("R version: ", as.character(rv), if (rv < "4.1.0") "  (old: please update R from https://cran.r-project.org if anything fails)" else "  OK")
RSCRIPT <- normalizePath(file.path(R.home("bin"), if (.Platform$OS.type == "windows") "Rscript.exe" else "Rscript"),
                         winslash = "/", mustWork = FALSE)
# check.R later knits in fresh R processes: make sure R can start one now, not only at the end of the session.
# (system2() quotes the command itself on every platform: never shQuote() it; but shQuote() any ARGUMENT with
# shell characters such as ( ) or spaces - on macOS/Linux the arguments go to the shell as they are.)
rs_ok <- tryCatch({ o <- suppressWarnings(system2(RSCRIPT, c("--vanilla", "-e", shQuote("cat(42)")), stdout = TRUE, stderr = TRUE, timeout = 60))
                    any(grepl("42", o)) }, error = function(e) FALSE)
if (rs_ok) say("Rscript (check.R needs it): ", RSCRIPT, "  OK") else {
  say("PROBLEM: R could not start a fresh R process (", RSCRIPT, "). Install R again from https://cran.r-project.org."); ok <- FALSE }

# ---- 2. the data: a copy of carData::Salaries that comes with the kit
d <- tryCatch(salaries_raw(), error = function(e) { say("PROBLEM: ", conditionMessage(e)); NULL })
if (is.null(d)) {
  ok <- FALSE
} else {
  say(sprintf("Data: %d professors, %d women, %d men, %d columns: %s", nrow(d), sum(d$female), sum(d$male), 6L,
              "rank, discipline, yrs.since.phd, yrs.service, sex, salary"))
  say("  (The kit opened the real table only to count it. It shows you nothing about pay yet.)")
}

# ---- 2b. R Markdown: rmarkdown + knitr + pandoc (the converter that makes the .docx)
for (p in c("rmarkdown", "knitr")) if (!requireNamespace(p, quietly = TRUE)) {
  say("Installing the ", p, " package from CRAN (one time)...")
  kit_install(p)
}
if (!requireNamespace("rmarkdown", quietly = TRUE)) {
  say("PROBLEM: the rmarkdown package could not be installed. Check the internet connection and try again, or run this in R: install.packages(\"rmarkdown\")"); ok <- FALSE
} else {
  source("tools/pandoc.R")
  if (kit_find_pandoc(quiet = TRUE)) say("R Markdown: rmarkdown ", as.character(utils::packageVersion("rmarkdown")),
                                         ", pandoc ", as.character(rmarkdown::pandoc_version()), "  OK")
  else { say("PROBLEM: pandoc (makes the Word file) is missing and could not be installed. Install RStudio or Quarto (https://quarto.org)."); ok <- FALSE }
}
d_sim <- tryCatch(salaries_sim(), error = function(e) { say("PROBLEM: ", conditionMessage(e)); NULL })
if (is.null(d_sim)) ok <- FALSE else say("Simulated data: salaries_sim.csv, ", nrow(d_sim), " rows (shuffled: no real effects)  OK")

# ---- 3. card, seed, code word
have_card <- file.exists("card.txt")
if (have_card && new_card && file.exists(LOCK_FILE)) {
  say("Your plan is locked, so you keep your card.")
  new_card <- FALSE
}
if (have_card && !new_card) {
  cd <- read_card()
  say("")
  say("You already have a card (kept from before; your files are untouched):")
} else {
  seed <- as.integer((as.numeric(Sys.time()) * 1000 + Sys.getpid() * 7919) %% 999983) + 1L
  set.seed(seed)
  card_id <- if (!is.na(chosen_card)) chosen_card else sample(names(CARDS), 1)
  code <- sprintf("%s-%s-%02d", sample(ADJ, 1), sample(ANIMAL, 1), sample(10:99, 1))
  if (!is.null(read_lock()$code_word)) code <- read_lock()$code_word   # a new card for a locked plan keeps the word that signed it
  cd <- list(code_word = code, card_id = card_id,
             card_text = CARDS[[card_id]],
             seed = as.character(seed),
             rscript = RSCRIPT, drawn_at = utc_now())
  write_text(paste(sprintf("%s: %s", names(cd), unlist(cd)), collapse = "\n"), "card.txt")
  say("")
  say("Your draw (saved in card.txt):")
}
say("  Code word:     ", cd$code_word, "   (you sign your plan with it, instead of your name)")
say("  Point of view: ", cd$card_id, "  ", if (!is.null(cd$card_text)) cd$card_text else "")
if (!file.exists(LOCK_FILE))
  say("  (Drawn at random. Use it when you make your choices, or ignore it.)")
say("  Seed:          ", cd$seed)

# ---- 4. prompt files, with your card filled in
fill <- function(src, dst, extra = list()) {
  t <- read_text(file.path("prompts", src))
  rep <- c(list(CARD = if (is.null(cd$card_text)) "none" else cd$card_text, SEED = cd$seed, CODE = cd$code_word,
                RSCRIPT = if (is.null(cd$rscript)) RSCRIPT else cd$rscript, DATE = format(Sys.Date())), extra)
  for (k in names(rep)) t <- gsub(paste0("[[", k, "]]"), rep[[k]], t, fixed = TRUE)
  write_text(t, dst)
}
fill("REVIEW.txt", "REVIEW-A-PROMPT.txt", list(L = "A"))
fill("REVIEW.txt", "REVIEW-B-PROMPT.txt", list(L = "B"))
fill("REVISE.txt", "REVISE-PROMPT.txt")
fill("PLOTS.txt", "PLOTS-PROMPT.txt")

say("")
say(if (ok) "READY." else "NOT READY: read the PROBLEM line above. You can show it to the AI and ask for help.")
kit_finish(ok)
