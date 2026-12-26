# home.R - every kit script loads this after moving into the kit folder (the two lines at the top of
# each script do that for the RStudio Source button, source("x.R") and Rscript x.R alike).
if (!file.exists("tools/kitlib.R"))
  stop("This must run inside the kit folder (the folder with start.R in it). In RStudio: Session > Set Working Directory > ",
       "To Source File Location, then run it again.", call. = FALSE)
sys.source("tools/kitlib.R", envir = globalenv())
KIT_ARGS <- commandArgs(TRUE)
if (exists("KIT_ARGS_OVERRIDE", envir = globalenv())) {   # used once, then forgotten
  KIT_ARGS <- get("KIT_ARGS_OVERRIDE", envir = globalenv())
  rm("KIT_ARGS_OVERRIDE", envir = globalenv())
}
kit_finish <- function(ok) {
  if (!interactive()) quit(save = "no", status = if (ok) 0 else 1)
  invisible(ok)
}
