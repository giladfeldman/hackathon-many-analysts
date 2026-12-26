# pandoc.R - finds pandoc (the converter rmarkdown uses to make the .docx), or installs it once.
# Order: already found by rmarkdown -> RStudio's or Quarto's own copy -> a copy this kit downloaded earlier
# -> download it now (once, no admin rights, into the person's own R data folder).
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
  if (kit_own_pandoc()) { msg("pandoc: using the copy that this kit installed earlier"); return(TRUE) }
  if (!install) return(FALSE)
  msg("pandoc not found: downloading it once (30 to 50 MB, a minute or more)...")
  tryCatch(kit_get_pandoc(), error = function(e) msg("pandoc: ", conditionMessage(e)))
  kit_own_pandoc()
}

# A fixed version, straight from its maker's release page: name of the file and its SHA-256. The usual R package first asks GitHub for a list, and
# GitHub answers only 60 such questions an hour to one internet address, which a whole class shares.
PANDOC <- "3.15"
PANDOC_FILES <- c("windows-x86_64.zip" = "e2a4ef90759932b574f4e4afcf624b7f8b9b14cbba8744e86266a9096d351247",
                  "arm64-macOS.zip" = "71b87dae3a842e217588afcc2a263562eed7e97c262b15793721d7a687f17903",
                  "x86_64-macOS.zip" = "90e0c66d00fb4dd2333c11d26498f57093548a68e58a1d0f5ffe874dd8624ca8",
                  "linux-amd64.tar.gz" = "b1b952cf00581713d9141f571b1855bc40fc766061ea97e51bba6f48efa0ddac",
                  "linux-arm64.tar.gz" = "715e5137b7594c243c4f5462ebae6d62d9d3f5bfa826f4ae833ade5e40a07052")
PANDOC_SIZES <- c("windows-x86_64.zip" = 46261717, "arm64-macOS.zip" = 46507246, "x86_64-macOS.zip" = 30539068, "linux-amd64.tar.gz" = 38867415, "linux-arm64.tar.gz" = 41672664)
kit_pandoc_folder <- function() file.path(tools::R_user_dir("many-analysts", "data"), paste0("pandoc-", PANDOC))

kit_own_pandoc <- function() {
  exe <- list.files(kit_pandoc_folder(), "^pandoc(\\.exe)?$", recursive = TRUE, full.names = TRUE)
  if (!length(exe)) return(FALSE)
  Sys.setenv(RSTUDIO_PANDOC = dirname(exe[1]))
  rmarkdown::find_pandoc(cache = FALSE)
  rmarkdown::pandoc_available("2.0")
}

kit_get_pandoc <- function() {
  arm <- grepl("arm64|aarch64", R.version$arch)
  f <- if (.Platform$OS.type == "windows") "windows-x86_64.zip" else if (Sys.info()[["sysname"]] == "Darwin") {
    if (arm) "arm64-macOS.zip" else "x86_64-macOS.zip" } else if (arm) "linux-arm64.tar.gz" else "linux-amd64.tar.gz"
  part <- file.path(tempdir(), f)
  url <- sprintf("%s/download/%s/pandoc-%s-%s", "https://github.com/jgm/pandoc/releases", PANDOC, PANDOC, f)
  whole <- function() file.exists(part) && file.size(part) == PANDOC_SIZES[[f]] &&
    (!exists("sha256sum", asNamespace("tools")) || getExportedValue("tools", "sha256sum")(part) == PANDOC_FILES[[f]])      # R 4.5 and newer can compare the SHA-256
  for (try in 1:3) {                                             # a weak connection can break off half-way
    tryCatch(suppressWarnings(utils::download.file(url, part, mode = "wb", quiet = TRUE)), error = function(e) NULL)
    if (whole()) break
    unlink(part)
  }
  if (!whole()) stop("the download broke off three times. Try again on a better connection.")
  to <- kit_pandoc_folder()
  dir.create(to, recursive = TRUE, showWarnings = FALSE)
  if (endsWith(f, ".zip")) utils::unzip(part, exdir = to) else utils::untar(part, exdir = to)
  unlink(part)
  if (.Platform$OS.type != "windows") Sys.chmod(list.files(to, "^pandoc$", recursive = TRUE, full.names = TRUE), "755")
}
