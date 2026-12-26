# install_bettergg.R - install BetterGG quietly if missing; never stops loudly.
# Writes one line to .bettergg-status.txt in the working directory:
#   "OK <version>"  or  "FAILED <reason>"
# BetterGG needs R >= 4.5.0 and ggstatsplot >= 1.1.2 (its DESCRIPTION, v0.2.4).
status_file <- file.path(getwd(), ".bettergg-status.txt")
say <- function(x) try(writeLines(x, status_file), silent = TRUE)
have <- function(p) suppressWarnings(requireNamespace(p, quietly = TRUE))
ver_ok <- function(p, min) have(p) && utils::packageVersion(p) >= min

res <- tryCatch({
  options(timeout = max(900, getOption("timeout")))   # R gives up on a download after 60 seconds, too soon for a slow connection
  if (is.null(getOption("repos")) || any(getOption("repos") == "@CRAN@")) options(repos = c(CRAN = "https://cloud.r-project.org"))
  if (have("BetterGG")) {
    paste("OK", utils::packageVersion("BetterGG"))
  } else if (getRversion() < "4.5.0") {
    paste0("FAILED R ", getRversion(), " is too old: BetterGG needs R 4.5 or newer (use PLOTS.fallback.txt)")
  } else {
    say("INSTALLING")
    lib <- Sys.getenv("R_LIBS_USER")
    if (nzchar(lib) && !dir.exists(lib)) dir.create(lib, recursive = TRUE, showWarnings = FALSE)
    if (nzchar(lib) && dir.exists(lib)) .libPaths(c(lib, .libPaths()))
    # ggstatsplot must be >= 1.1.2; upgrade = "never" below would not upgrade it
    if (!ver_ok("ggstatsplot", "1.1.2"))
      suppressMessages(utils::install.packages("ggstatsplot", quiet = TRUE))
    if (!have("remotes"))
      suppressMessages(utils::install.packages("remotes", quiet = TRUE))
    if (!have("remotes")) stop("could not install remotes from CRAN")
    # install_github only WARNS on failure, so check the result afterwards
    suppressMessages(suppressWarnings(
      remotes::install_github("giladfeldman/BetterGG", upgrade = "never", quiet = TRUE)))
    if (have("BetterGG")) paste("OK", utils::packageVersion("BetterGG"))
    else if (!ver_ok("ggstatsplot", "1.1.2")) "FAILED ggstatsplot >= 1.1.2 could not be installed"
    else "FAILED install_github did not install BetterGG (network or GitHub rate limit?)"
  }
}, error = function(e) paste("FAILED", gsub("[\r\n]+", " ", conditionMessage(e))))
say(res)
invisible(res)
