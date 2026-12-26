# make_key.R - seals build/planted-key.txt into kit/.planted-key.sealed (obfuscation, not security).
# Run from the repository folder:  Rscript build/make_key.R
sys.source("kit/tools/kitlib.R", envir = globalenv())
key <- paste(readLines("build/planted-key.txt", warn = FALSE, encoding = "UTF-8"), collapse = "\n")
k <- parse_planted(key)
stopifnot(nrow(k) == 6, all(k$severity %in% c("SERIOUS", "SILLY")))
writeLines(seal_encode(key, PLANTED_PASS), "kit/.planted-key.sealed", useBytes = TRUE)
stopifnot(identical(seal_decode(read_text("kit/.planted-key.sealed"), PLANTED_PASS), key))
cat("sealed", nrow(k), "planted errors into kit/.planted-key.sealed\n")
