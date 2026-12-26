# pandoc.R - finds pandoc (the converter rmarkdown uses to make the .docx), or installs it once.
# Order: already found by rmarkdown -> RStudio's or Quarto's own copy -> a copy installed earlier by the
# 'pandoc' R package -> install it now with the 'pandoc' R package (one download, no admin rights).
kit_find_pandoc <- function(install = TRUE, quiet = FALSE) {
  msg <- function(...) if (!quiet) cat(..., "\n", sep = "")
  if (!requireNamespace("rmarkdown", quietly = TRUE)) return(FALSE)
  if (rmarkdown::pandoc_available("2.0")) return(TRUE)
  exe <- if (.Platform$OS.type == "windows") "pandoc.exe" else "pandoc"
  home <- Sys.getenv(if (.Platform$OS.type == "windows") "USERPROFILE" else "HOME")
  cand <- c(Sys.getenv("RSTUDIO_PANDOC"),
            "C:/Program Files/RStudio/resources/app/bin/quarto/bin/tools",
            "C:/Program Files/RStudio/resources/app/bin/pandoc",
            "C:/Program Files/RStudio/bin/quarto/bin/tools", "C:/Program Files/RStudio/bin/pandoc",
            "C:/Program Files/Positron/resources/app/quarto/bin/tools",
            file.path(home, "AppData/Local/Programs/Quarto/bin/tools"),
            file.path(home, "AppData/Local/Programs/Positron/resources/app/quarto/bin/tools"),
            "C:/Program Files/Quarto/bin/tools", "C:/Program Files/Quarto/bin/tools/x86_64",
            "/Applications/RStudio.app/Contents/Resources/app/quarto/bin/tools",
            "/Applications/RStudio.app/Contents/Resources/app/quarto/bin/tools/aarch64",
            "/Applications/RStudio.app/Contents/Resources/app/quarto/bin/tools/x86_64",
            "/Applications/RStudio.app/Contents/MacOS/quarto/bin/tools",
            "/Applications/quarto/bin/tools", "/Applications/quarto/bin/tools/aarch64",
            "/Applications/quarto/bin/tools/x86_64", "/opt/quarto/bin/tools", "/usr/local/bin", "/opt/homebrew/bin")
  for (d in cand[nzchar(cand)]) if (file.exists(file.path(d, exe))) {
    Sys.setenv(RSTUDIO_PANDOC = d)
    rmarkdown::find_pandoc(cache = FALSE)
    if (rmarkdown::pandoc_available("2.0")) { msg("pandoc: using ", d); return(TRUE) }
  }
  use_pkg <- function() {
    if (!requireNamespace("pandoc", quietly = TRUE)) return(FALSE)
    v <- tryCatch(pandoc::pandoc_installed_versions(), error = function(e) character(0))
    if (!length(v)) return(FALSE)
    d <- dirname(pandoc::pandoc_bin(v[1]))
    Sys.setenv(RSTUDIO_PANDOC = d)
    rmarkdown::find_pandoc(cache = FALSE)
    rmarkdown::pandoc_available("2.0")
  }
  if (use_pkg()) { msg("pandoc: using the copy installed by the pandoc R package"); return(TRUE) }
  if (!install) return(FALSE)
  msg("pandoc not found: installing it once with the 'pandoc' R package (about 30 MB, a minute)...")
  ok <- tryCatch({
    for (p in c("pandoc", "gh")) if (!requireNamespace(p, quietly = TRUE)) kit_install(p)   # gh: pandoc needs it for the download
    suppressMessages(pandoc::pandoc_install())
    TRUE
  }, error = function(e) { msg("pandoc install failed: ", conditionMessage(e)); FALSE })
  ok && use_pkg()
}
