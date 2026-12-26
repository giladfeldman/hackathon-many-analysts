# knit.R - turns your R Markdown manuscript into a Word file.
# Started from the menu (double-click the start file), by the AI, or in RStudio with the Source button.
# Rscript knit.R FINAL.Rmd knits another .Rmd in this folder.
# The Word file is named after the data the manuscript loads:
#   load_salaries("simulated")  ->  PREREG-SIMULATED.docx      load_salaries("real")  ->  PREREG-REAL.docx
# so the simulated and the real version sit side by side.
if (!file.exists("tools/home.R")) { .f <- tryCatch(sys.frame(1)$ofile, error = function(e) NULL); if (is.null(.f)) { .a <- grep("^--file=", commandArgs(FALSE), value = TRUE); if (length(.a)) .f <- sub("^--file=", "", .a[1]) }; if (!is.null(.f) && file.exists(file.path(dirname(.f), "tools", "home.R"))) setwd(dirname(normalizePath(.f))) }
source("tools/home.R")
source("tools/pandoc.R")

Sys.setenv(LANGUAGE = "en")   # error messages in English: plain_error() explains them
knit_main <- function() {
  args <- KIT_ARGS[!startsWith(KIT_ARGS, "--")]
  f <- if (length(args)) basename(args[1]) else RMD
  if (!grepl("\\.Rmd$", f, ignore.case = TRUE)) f <- paste0(f, ".Rmd")
  if (!file.exists(f)) { say("FAIL: ", f, " is not in this folder."); return(FALSE) }
  for (p in c("rmarkdown", "knitr")) if (!requireNamespace(p, quietly = TRUE)) {
    say("Installing the ", p, " package (one time)...")
    kit_install(p)
  }
  if (!requireNamespace("rmarkdown", quietly = TRUE)) { say("FAIL: the rmarkdown package could not be installed.")
    say("Fix: check the internet connection and try again, or run this in R: install.packages(\"rmarkdown\")"); return(FALSE) }
  if (!kit_find_pandoc()) {
    say("FAIL: pandoc (needed to make the Word file) was not found and could not be installed.")
    say("Fix: install RStudio (it includes pandoc) or Quarto (https://quarto.org), then run knit.R again.")
    return(FALSE)
  }
  src <- rmd_data_source(f)
  if (identical(src, "both")) { say("FAIL: ", f, " loads both the simulated and the real data. Keep one load_salaries(...) line."); return(FALSE) }
  tag <- if (identical(src, "real")) "REAL" else "SIMULATED"
  out <- paste0(sub("\\.Rmd$", "", f, ignore.case = TRUE), "-", tag, ".docx")
  say("Knitting ", f, " (", tolower(tag), " data) -> ", out, " ...")
  t0 <- Sys.time()
  r <- tryCatch({
    rmarkdown::render(f, output_format = "word_document", output_file = out, envir = new.env(parent = globalenv()),
                      quiet = TRUE)
    TRUE
  }, error = function(e) { say("FAIL: knitting stopped with this error:"); say("  ", conditionMessage(e)); say(plain_error(conditionMessage(e))); FALSE })
  if (!r) {
    say("Repair it in ", f, ", save, and do this step again.")
    return(FALSE)
  }
  say(sprintf("DONE in %.0f s: %s  (open it in Word; close it in Word before you knit again)", as.numeric(Sys.time() - t0, units = "secs"), out))
  TRUE
}
kit_finish(knit_main())
