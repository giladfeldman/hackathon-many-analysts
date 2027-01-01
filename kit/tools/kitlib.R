# kitlib.R - shared helpers for the Many Analysts kit. Base R only, no packages. You never need to open this file.
#
# The preregistration is an R Markdown manuscript (PREREG.Rmd), planned on simulated data (salaries_sim.csv);
# the lock fingerprints it with the data line blanked, so switching "simulated" to "real" is the only change allowed.
#
# Contents: JSON read/write, SHA-256 (pure R, so it works on every R version), the seal codec,
# card.txt reader, the data loader with the lock guard, and small file helpers.

KIT_VERSION <- "1.0.3"
RMD <- "PREREG.Rmd"
SIM_FILE <- "salaries_sim.csv"
SALARIES_N <- 397L

# ---------------------------------------------------------------- paths
kit_path <- function(...) file.path(getwd(), ...)
read_text <- function(f) {
  if (!file.exists(f)) return(NULL)
  x <- readLines(f, warn = FALSE, encoding = "UTF-8")
  paste(x, collapse = "\n")
}
write_text <- function(txt, f) {
  con <- file(f, open = "wb")
  on.exit(close(con))
  writeBin(charToRaw(enc2utf8(paste0(txt, if (!grepl("\n$", txt)) "\n" else ""))), con)
}
# Installs a package. On Windows R cannot write next to itself: then it needs the person's own library folder, which may not exist yet.
options(timeout = max(900, getOption("timeout")))   # R gives up on a download after 60 seconds, too soon for a slow connection
# The download address that this R is set up with (a university or a cloud computer may have its own), otherwise CRAN's.
kit_repos <- function() {
  r <- getOption("repos")
  if (is.null(r) || !length(r) || any(r == "@CRAN@")) c(CRAN = "https://cloud.r-project.org") else r
}
kit_install <- function(p) {
  lib <- Sys.getenv("R_LIBS_USER")
  if (nzchar(lib)) { dir.create(lib, recursive = TRUE, showWarnings = FALSE); if (dir.exists(lib)) .libPaths(c(lib, .libPaths())) }
  tryCatch(suppressWarnings(utils::install.packages(p, repos = kit_repos(), quiet = TRUE)), error = function(e) NULL)
  requireNamespace(p, quietly = TRUE)
}
utc_now <- function() format(Sys.time(), "%Y-%m-%dT%H:%M:%OS3Z", tz = "UTC")
parse_utc <- function(s) as.POSIXct(sub("Z$", "", s), format = "%Y-%m-%dT%H:%M:%OS", tz = "UTC")
say <- function(...) cat(paste0(..., collapse = ""), "\n", sep = "")
rule_line <- function() say(strrep("-", 66))

# ---------------------------------------------------------------- JSON (enough for result.json)
json_parse <- function(txt) {
  if (is.null(txt)) stop("no text to parse")
  s <- txt; i <- 1L; n <- nchar(s)
  chars <- strsplit(s, "")[[1]]
  peek <- function() if (i <= n) chars[i] else ""
  ws <- function() { while (i <= n && chars[i] %in% c(" ", "\n", "\r", "\t")) i <<- i + 1L }
  fail <- function(msg) stop(sprintf("JSON error at character %d: %s", i, msg), call. = FALSE)
  value <- function() {
    ws(); ch <- peek()
    if (ch == "{") return(obj())
    if (ch == "[") return(arr())
    if (ch == "\"") return(str())
    if (ch == "t") { lit("true"); return(TRUE) }
    if (ch == "f") { lit("false"); return(FALSE) }
    if (ch == "n") { lit("null"); return(NULL) }
    if (ch %in% c("-", as.character(0:9))) return(num())
    fail(paste0("unexpected '", ch, "'"))
  }
  lit <- function(w) {
    if (substr(s, i, i + nchar(w) - 1L) != w) fail(paste("expected", w))
    i <<- i + nchar(w)
  }
  num <- function() {
    m <- regmatches(substr(s, i, n), regexpr("^-?[0-9]+(\\.[0-9]+)?([eE][-+]?[0-9]+)?", substr(s, i, n)))
    if (length(m) == 0 || m == "") fail("bad number")
    i <<- i + nchar(m)
    as.numeric(m)
  }
  str <- function() {
    i <<- i + 1L; out <- character(0)
    repeat {
      if (i > n) fail("unterminated string")
      ch <- chars[i]
      if (ch == "\"") { i <<- i + 1L; break }
      if (ch == "\\") {
        nx <- chars[i + 1L]
        if (nx == "u") {
          code <- strtoi(paste(chars[(i + 2L):(i + 5L)], collapse = ""), 16L)
          out <- c(out, intToUtf8(code)); i <<- i + 6L; next
        }
        out <- c(out, switch(nx, "\"" = "\"", "\\" = "\\", "/" = "/", b = "\b", f = "\f",
                             n = "\n", r = "\r", t = "\t", fail("bad escape")))
        i <<- i + 2L; next
      }
      out <- c(out, ch); i <<- i + 1L
    }
    paste(out, collapse = "")
  }
  arr <- function() {
    i <<- i + 1L; out <- list(); ws()
    if (peek() == "]") { i <<- i + 1L; return(out) }
    repeat {
      v <- value(); out[length(out) + 1L] <- list(v); ws()
      ch <- peek(); i <<- i + 1L
      if (ch == "]") break
      if (ch != ",") fail("expected , or ]")
    }
    out
  }
  obj <- function() {
    i <<- i + 1L; out <- list(); ws()
    if (peek() == "}") { i <<- i + 1L; return(out) }
    repeat {
      ws(); if (peek() != "\"") fail("expected a key")
      k <- str(); ws()
      if (peek() != ":") fail("expected :")
      i <<- i + 1L
      v <- value(); out[k] <- list(v); ws()
      ch <- peek(); i <<- i + 1L
      if (ch == "}") break
      if (ch != ",") fail("expected , or }")
    }
    out
  }
  v <- value(); ws()
  if (i <= n) fail("extra text after the JSON value")
  v
}

json_str <- function(x) {
  x <- gsub("\\\\", "\\\\\\\\", x)
  x <- gsub("\"", "\\\\\"", x)
  x <- gsub("\n", "\\\\n", x); x <- gsub("\r", "\\\\r", x); x <- gsub("\t", "\\\\t", x)
  paste0("\"", x, "\"")
}
json_num <- function(x) {
  if (is.null(x) || length(x) == 0 || is.na(x)) return("null")
  formatC(x, digits = 10, format = "g")
}
# Deterministic writer: named list -> object, unnamed list / length>1 vector -> array.
json_write <- function(x, indent = "") {
  nxt <- paste0(indent, "  ")
  if (is.null(x)) return("null")
  if (is.list(x) && !is.null(names(x))) {
    if (length(x) == 0) return("{}")
    parts <- vapply(names(x), function(k) paste0(nxt, json_str(k), ": ", json_write(x[[k]], nxt)), "")
    return(paste0("{\n", paste(parts, collapse = ",\n"), "\n", indent, "}"))
  }
  if (is.list(x) || (is.atomic(x) && length(x) != 1)) {
    if (length(x) == 0) return("[]")
    parts <- vapply(seq_along(x), function(j) json_write(x[[j]], nxt), "")
    return(paste0("[", paste(parts, collapse = ", "), "]"))
  }
  if (is.logical(x)) return(if (is.na(x)) "null" else if (x) "true" else "false")
  if (is.numeric(x)) return(json_num(x))
  json_str(as.character(x))
}

# ---------------------------------------------------------------- SHA-256 (pure R, 32-bit words as doubles)
.sha_K <- c(
  0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5,
  0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174,
  0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
  0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967,
  0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85,
  0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
  0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
  0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2)
.sha_H0 <- c(0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a, 0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19)
.M32 <- 4294967296
.bop <- function(f, a, b) {
  ah <- a %/% 65536; al <- a %% 65536; bh <- b %/% 65536; bl <- b %% 65536
  f(as.integer(ah), as.integer(bh)) * 65536 + f(as.integer(al), as.integer(bl))
}
.xor <- function(a, b) .bop(bitwXor, a, b)
.and <- function(a, b) .bop(bitwAnd, a, b)
.not <- function(a) .M32 - 1 - a
.rotr <- function(x, k) (x %/% 2^k) + (x %% 2^k) * 2^(32 - k)
.shr <- function(x, k) x %/% 2^k

sha256_raw <- function(bytes) {
  ml <- length(bytes) * 8
  bytes <- c(bytes, as.raw(0x80))
  pad <- (56 - length(bytes) %% 64) %% 64
  bytes <- c(bytes, raw(pad))
  lenb <- raw(8); v <- ml
  for (j in 8:1) { lenb[j] <- as.raw(v %% 256); v <- v %/% 256 }
  bytes <- c(bytes, lenb)
  b <- as.numeric(as.integer(bytes))
  H <- .sha_H0
  for (blk in seq_len(length(b) / 64)) {
    o <- (blk - 1) * 64
    w <- numeric(64)
    for (t in 1:16) {
      q <- o + (t - 1) * 4
      w[t] <- b[q + 1] * 16777216 + b[q + 2] * 65536 + b[q + 3] * 256 + b[q + 4]
    }
    for (t in 17:64) {
      x <- w[t - 15]; y <- w[t - 2]
      s0 <- .xor(.xor(.rotr(x, 7), .rotr(x, 18)), .shr(x, 3))
      s1 <- .xor(.xor(.rotr(y, 17), .rotr(y, 19)), .shr(y, 10))
      w[t] <- (w[t - 16] + s0 + w[t - 7] + s1) %% .M32
    }
    a <- H[1]; bb <- H[2]; cc <- H[3]; d <- H[4]; e <- H[5]; f <- H[6]; g <- H[7]; h <- H[8]
    for (t in 1:64) {
      S1 <- .xor(.xor(.rotr(e, 6), .rotr(e, 11)), .rotr(e, 25))
      ch <- .xor(.and(e, f), .and(.not(e), g))
      t1 <- (h + S1 + ch + .sha_K[t] + w[t]) %% .M32
      S0 <- .xor(.xor(.rotr(a, 2), .rotr(a, 13)), .rotr(a, 22))
      mj <- .xor(.xor(.and(a, bb), .and(a, cc)), .and(bb, cc))
      t2 <- (S0 + mj) %% .M32
      h <- g; g <- f; f <- e; e <- (d + t1) %% .M32
      d <- cc; cc <- bb; bb <- a; a <- (t1 + t2) %% .M32
    }
    H <- (H + c(a, bb, cc, d, e, f, g, h)) %% .M32
  }
  paste(sprintf("%08x", as.integer(H - ifelse(H >= 2^31, .M32, 0))), collapse = "")
}
sha256_text <- function(txt) sha256_raw(charToRaw(enc2utf8(txt)))
sha256_file <- function(f) {
  if (!file.exists(f)) return(NA_character_)
  sha256_raw(readBin(f, "raw", file.size(f)))
}

# ---------------------------------------------------------------- seal codec (hides the list from a glance; not security)
.seal_stream <- function(pass, len) {
  out <- raw(0); k <- 0L
  while (length(out) < len) {
    hx <- sha256_text(paste0("many-analysts|", pass, "|", k))
    out <- c(out, as.raw(strtoi(substring(hx, seq(1, 63, 2), seq(2, 64, 2)), 16L)))
    k <- k + 1L
  }
  out[seq_len(len)]
}
seal_encode <- function(txt, pass) {
  r <- charToRaw(enc2utf8(txt))
  x <- xor(r, .seal_stream(pass, length(r)))
  hx <- paste(sprintf("%02x", as.integer(x)), collapse = "")
  lines <- substring(hx, seq(1, nchar(hx), 64), pmin(seq(64, nchar(hx) + 63, 64), nchar(hx)))
  paste(c("SEALED-v1 (do not edit; reveal.R opens it)", lines), collapse = "\n")
}
seal_decode <- function(sealed, pass) {
  ln <- strsplit(sealed, "\n")[[1]]
  if (!length(ln) || !startsWith(ln[1], "SEALED-v1")) stop("not a sealed key file")
  hx <- paste(trimws(ln[-1]), collapse = "")
  if (nchar(hx) %% 2 != 0 || grepl("[^0-9a-f]", hx)) stop("the sealed key file is damaged")
  r <- as.raw(strtoi(substring(hx, seq(1, nchar(hx), 2), seq(2, nchar(hx), 2)), 16L))
  rawToChar(xor(r, .seal_stream(pass, length(r))))
}
PLANTED_PASS <- "planted-fixed-key-2026"

# ---------------------------------------------------------------- card.txt
read_card <- function(f = "card.txt") {
  if (!file.exists(f)) stop("card.txt is missing: do step 1.1 first (it runs start.R).", call. = FALSE)
  x <- readLines(f, warn = FALSE, encoding = "UTF-8")
  kv <- regmatches(x, regexec("^([a-z_]+):\\s*(.*)$", x))
  out <- list()
  for (m in kv) if (length(m) == 3) out[[m[2]]] <- m[3]
  for (k in c("code_word", "card_id", "seed")) if (is.null(out[[k]]) || !nzchar(out[[k]]))
    stop("card.txt is damaged (no ", k, "). Run start.R again with --new.", call. = FALSE)
  out
}

# ---------------------------------------------------------------- the data
SALARIES_LEVELS <- list(rank = c("AsstProf", "AssocProf", "Prof"), discipline = c("A", "B"),
                        sex = c("Female", "Male"))
prep_salaries <- function(d) {
  for (v in names(SALARIES_LEVELS)) d[[v]] <- factor(as.character(d[[v]]), levels = SALARIES_LEVELS[[v]])
  d$yrs.since.phd <- as.integer(d$yrs.since.phd); d$yrs.service <- as.integer(d$yrs.service)
  d$salary <- as.numeric(d$salary)
  d$female <- as.integer(d$sex == "Female")
  d$male <- 1L - d$female
  d$log_salary <- log(d$salary)
  rownames(d) <- NULL
  if (nrow(d) != SALARIES_N || anyNA(d)) stop("The Salaries data did not load correctly (rows: ", nrow(d), ").", call. = FALSE)
  d
}
salaries_raw <- function() {
  if (!file.exists("salaries.csv")) stop("salaries.csv is missing: unpack the zip again.", call. = FALSE)
  prep_salaries(utils::read.csv("salaries.csv", stringsAsFactors = FALSE))
}
# Simulated random data: the same columns and the same mix of ranks, disciplines and sexes as the real data,
# but shuffled, so sex, rank, discipline and pay have nothing to do with each other (any "gap" in it is chance).
# The two columns with years were shuffled as a pair, so they still belong together.
salaries_sim <- function() {
  if (!file.exists(SIM_FILE)) stop(SIM_FILE, " is missing: unzip the kit again.", call. = FALSE)
  prep_salaries(utils::read.csv(SIM_FILE, stringsAsFactors = FALSE))
}

# ---------------------------------------------------------------- the lock
LOCK_FILE <- ".lock.json"
RUNS_LOG <- ".runs.log"
read_lock <- function() {
  if (!file.exists(LOCK_FILE)) return(NULL)
  tryCatch(json_parse(read_text(LOCK_FILE)), error = function(e) NULL)
}
# The fingerprint ignores which data PREREG.Rmd loads: load_salaries("simulated") and load_salaries("real")
# count as the same line, so swapping the data is the one change the lock allows.
DATA_LINE_RX <- "load_salaries[(][[:space:]]*(source[[:space:]]*=[[:space:]]*)?[\"'](real|simulated)[\"'][[:space:]]*[)]"
normalize_rmd <- function(txt) gsub(DATA_LINE_RX, "load_salaries(<DATA>)", gsub("\r", "", txt, fixed = TRUE), perl = TRUE)
rmd_sha <- function(f = RMD) { t <- read_text(f); if (is.null(t)) NA_character_ else sha256_text(normalize_rmd(t)) }
rmd_data_source <- function(f = RMD) {
  t <- read_text(f); if (is.null(t)) return(NA_character_)
  m <- regmatches(t, gregexpr(DATA_LINE_RX, t, perl = TRUE))[[1]]
  if (!length(m)) return("none")
  s <- unique(ifelse(grepl("real", m), "real", "simulated"))
  if (length(s) > 1) "both" else s
}
lock_status <- function() {
  lk <- read_lock()
  if (is.null(lk)) return(list(ok = FALSE, why = "PREREG.Rmd is not locked yet (run lock.R)."))
  if (!file.exists(RMD)) return(list(ok = FALSE, why = "PREREG.Rmd is missing."))
  if (!identical(rmd_sha(), lk$sha256))
    return(list(ok = FALSE, why = "PREREG.Rmd was changed after it was locked (only the data line may change: \"simulated\" -> \"real\").", lock = lk))
  list(ok = TRUE, lock = lk)
}
log_run <- function(what) {
  cat(sprintf("%s\t%s\n", utc_now(), what), file = RUNS_LOG, append = TRUE)
}
read_runs <- function() {
  if (!file.exists(RUNS_LOG)) return(data.frame(time = character(0), what = character(0)))
  x <- readLines(RUNS_LOG, warn = FALSE)
  x <- x[nzchar(x)]
  p <- strsplit(x, "\t", fixed = TRUE)
  data.frame(time = vapply(p, `[`, "", 1), what = vapply(p, function(z) if (length(z) > 1) z[2] else "", ""),
             stringsAsFactors = FALSE)
}

# ---------------------------------------------------------------- judgements
# Lines may start with list bullets, numbering, quote marks, table pipes or **bold** markers.
LINE_PREFIX <- "^[\\s>*+|\\-]*(?:\\d{1,3}[.)]\\s*)?[\\s*]*"
parse_judge <- function(txt) {
  if (is.null(txt)) return(setNames(character(0), character(0)))
  ln <- strsplit(sub("(?s)^.*?Write below this line[^\n]*", "", txt, perl = TRUE), "\n")[[1]]   # the examples above it are not verdicts
  ln <- ln[!grepl("the sentence and the code say different things|the simulated result is meant to mean nothing", ln)]
  m <- regmatches(ln, regexec(paste0(LINE_PREFIX, "([AB]\\d+)\\**\\s*\\|\\s*\\**\\s*(accept|reject)(?:ed)?\\b"), ln, ignore.case = TRUE, perl = TRUE))
  m <- m[lengths(m) == 3]
  v <- tolower(vapply(m, `[`, "", 3)); names(v) <- toupper(vapply(m, `[`, "", 2))
  v[!duplicated(names(v), fromLast = TRUE)]
}

# ---------------------------------------------------------------- v2: planted errors and the self-rating
# Key lines: E<n> | SERIOUS or SILLY | where | what is wrong | the fix
parse_planted <- function(txt) {
  ln <- strsplit(txt, "\n")[[1]]
  p <- strsplit(ln[grepl("^E[0-9]+ \\|", ln)], " | ", fixed = TRUE)
  data.frame(id = vapply(p, `[`, "", 1), severity = vapply(p, `[`, "", 2), where = vapply(p, `[`, "", 3),
             wrong = vapply(p, `[`, "", 4), fix = vapply(p, function(z) paste(z[-(1:4)], collapse = " | "), ""),
             stringsAsFactors = FALSE)
}
# Places that look wrong but are right: OK<n> | where | why it is right
read_correct <- function(f = ".planted-key.sealed") {
  ln <- strsplit(seal_decode(read_text(f), PLANTED_PASS), "\n")[[1]]
  strsplit(ln[grepl("^OK[0-9]+ \\|", ln)], " | ", fixed = TRUE)
}
# The covariates that a piece of text names as held equal, as far as a program can read that.
covs_named <- function(x) {
  x <- gsub("\\s+", " ", paste(x, collapse = " "))
  # leave out what is said NOT to be held equal, up to the end of that sentence: "but not rank", "we leave rank out"
  x <- gsub("(^|[.,;:]| but | and )((?!,| but | and |[.;:]).)*\\b(not|without|leave|leaves|leaving|left|omit|omits|omitted|exclud(e|es|ed|ing)|drop(s|ped|ping)?|remov(e|es|ed|ing)|ignor(e|es|ed|ing))\\b[^.;:]*", " ", x, perl = TRUE, ignore.case = TRUE)
  names(COV_WORDS)[vapply(COV_WORDS, function(w) grepl(w, x, ignore.case = TRUE, perl = TRUE), TRUE)]
}
plan_part <- function(words) regmatches(words, regexpr("(?s)\n## Analysis Plan[ \t]*\n.*?(?=\n#|$)", words, perl = TRUE))
# Which planted errors are still in the manuscript, as far as a program can see. Used by lock.R; it advises, never stops you.
still_there <- function(txt) {
  t <- gsub("[[:space:]]+", " ", txt)
  model <- plan_model(txt)
  abstract <- regmatches(txt, regexpr("(?m)^abstract:.*$", txt, perl = TRUE))
  c(E1 = !is.null(model) && !"rank" %in% model$covs && all(c("rank", "yrs.since.phd") %in% covs_named(plan_part(gsub("(?s)\n```[{]r.*?\n```", "\n", txt, perl = TRUE)))),
    E2 = any(grepl("[0-9.]+% (less|more|lower|higher)|CI [[]-?[0-9]", abstract)), E3 = grepl("Hendricks|about 7%|Journal of Academic Compensation", t), E4 = grepl("p_value *<=? *0?[.]10?\\b", t, perl = TRUE),
    E5 = grepl("(?<!not )\\b398\\b", t, perl = TRUE), E6 = grepl("Table 1[.][^\"]*[Dd]ollars", t) && !is.null(model) && grepl("log", model$outcome))
}
# Does a plan say one thing and do another? Used before the lock, with the real data, and by check.R. It informs and never stops you.
COV_WORDS <- c(discipline = "\\bdisciplines?\\b", yrs.since.phd = "years (since|after) (the |their |a )?(Ph\\.?D|doctorate)", yrs.service = "years (of|in) service|service years|length of service", rank = "\\brank\\b")
COV_NAMES <- c(discipline = "discipline", yrs.since.phd = "years since the PhD", yrs.service = "years of service", rank = "rank")
cov_list <- function(v) if (length(v)) paste(COV_NAMES[v], collapse = ", ") else "nothing"
MODEL_HELP <- paste("The kit checks one kind of model: lm(), with log(salary) or salary on the left, and female once, without * or : behind it. For example",
                    "fit <- lm(log(salary) ~ female + discipline, data = dat). Another kind of model can go next to it, as an extra result: ask the AI how.")
# The R code of the plan, read by R itself, so line breaks and spaces do not matter.
plan_code <- function(txt) {
  ch <- regmatches(txt, gregexpr("(?s)\n```[{]r.*?\n```", txt, perl = TRUE))[[1]]
  unlist(lapply(sub("^\n[^\n]*\n", "", sub("\n```$", "", ch)), function(x) tryCatch(as.list(parse(text = x, keep.source = FALSE)), error = function(e) NULL)))
}
plan_model <- function(txt) {
  hit <- Filter(function(e) is.call(e) && as.character(e[[1]])[1] %in% c("<-", "=") && identical(e[[2]], quote(fit)) && is.call(e[[3]]), plan_code(txt))
  if (length(hit) != 1) return(NULL)
  mk <- hit[[1]][[3]]
  f <- Filter(function(a) is.call(a) && identical(a[[1]], quote(`~`)) && length(a) == 3, as.list(mk)[-1])
  if (!length(f)) return(NULL)
  f <- f[[1]]
  labs <- tryCatch(attr(stats::terms(stats::as.formula(f)), "term.labels"), error = function(e) "?")
  sex <- grepl("\\b(female|male|sex)\\b", labs)
  list(fun = paste(deparse(mk[[1]]), collapse = ""), covs = intersect(names(COV_WORDS), all.vars(f[[3]])), outcome = paste(deparse(f[[2]]), collapse = ""),
       plain = sum(sex) == 1 && labs[sex] %in% c("female", "male", "sex"), text = paste(trimws(deparse(hit[[1]], width.cutoff = 200L)), collapse = " "))
}
# What is certainly wrong
plan_flags <- function(txt) {
  out <- character(0)
  left <- names(which(still_there(txt)))
  if (length(left)) out <- if (file.exists(".reveal.json")) paste0("still in the plan, as far as a program can see: planted error ", paste(left, collapse = ", ")) else
    paste(length(left), "of the planted errors are still in the plan (step 2.4 shows which)")
  m <- plan_model(txt)
  wr <- Filter(function(e) is.call(e) && identical(e[[1]], quote(write_result)), plan_code(txt))
  if (is.null(m) || length(wr) != 1) return(out)
  listed <- if (is.null(wr[[1]]$covariates)) character(0) else tryCatch(as.character(eval(wr[[1]]$covariates, baseenv())), error = function(e) NULL)
  if (!is.null(listed) && !setequal(intersect(listed, names(COV_WORDS)), m$covs))
    out <- c(out, paste0("the list covariates = has: ", cov_list(intersect(listed, names(COV_WORDS))), "; the model holds equal: ", cov_list(m$covs)))
  out
}
# What a program can only guess from the words: the learner decides
plan_notes <- function(txt) {
  m <- plan_model(txt)
  if (is.null(m)) return("the program could not read the line that starts with fit <- , so it compared nothing. Compare it with your text yourself")
  words <- gsub("(?s)\n```[{]r.*?\n```", "\n", txt, perl = TRUE)
  part <- plan_part(words)
  named <- covs_named
  out <- character(0)
  if (length(part)) {
    if (!setequal(named(part), m$covs)) out <- paste0("the paragraph Analysis Plan seems to hold equal: ", cov_list(named(part)), "; the model holds equal: ", cov_list(m$covs),
                                                      ". Do they say the same? (A program reads words, not meaning: if they do, ignore this)")
    rest <- sub("(?s)\n# References.*$", "", sub(part, "", words, fixed = TRUE), perl = TRUE)
    more <- setdiff(named(rest), m$covs)
    if (length(more)) out <- c(out, paste0("other parts of the text also name ", cov_list(more), ", which the model does not hold equal. Look at the abstract, the hypothesis and Measures"))
  }
  out
}
# What an error message of R means here, in plain words.
plain_error <- function(msg) {
  if (grepl("could not find function \"f1\"|object 'g' not found", msg)) return("A computed number stands in the abstract, or above the line g <- . Take it out of there: the abstract is read before the analysis has run.")
  if (grepl("needs a model made with lm|must appear exactly once|outcome must be|No sex term|subscript out of bounds", msg)) return(MODEL_HELP)
  if (grepl("missing value where TRUE/FALSE needed|argument is not interpretable as logical", msg)) return("A test got no answer (NA). Often: a bootstrap interval has no p-value in this kit, and the line supported <- needs one. Use report_gap(fit) for the result, and put the bootstrap next to it as an extra.")
  if (grepl("unexpected|parse|incomplete", msg)) return("A bracket, a comma or a quotation mark is missing or too many in one of the code parts. The line number counts from the start of that part. Look at the lines you changed last.")
  if (grepl("object '[^']+' not found", msg)) return("A name in the code does not exist. The names in the data are female, discipline, yrs.since.phd, yrs.service, rank and salary. Capitals count.")
  "Look at the line the error names. If that does not help, copy the message to the AI."
}
read_planted <- function(f = ".planted-key.sealed") parse_planted(seal_decode(read_text(f), PLANTED_PASS))
# RATING.txt lines: E1 | me: yes | A: no | B: partly   (yes / partly / no, or none = no such reviewer; ? = not rated yet)
parse_rating <- function(txt) {
  if (is.null(txt)) return(NULL)
  ln <- strsplit(txt, "\n")[[1]]
  ln <- sub(LINE_PREFIX, "", ln, perl = TRUE)
  ln <- ln[grepl("^E[0-9]+\\s*\\|", ln)]
  get <- function(l, k) { m <- regmatches(l, regexec(paste0("\\b", k, "\\s*:\\s*([A-Za-z?]+)"), l, ignore.case = TRUE))[[1]]
                          if (length(m) == 2) tolower(m[2]) else "?" }
  data.frame(id = sub("\\s*\\|.*$", "", ln), me = vapply(ln, get, "", "me"), A = vapply(ln, get, "", "A"),
             B = vapply(ln, get, "", "B"), stringsAsFactors = FALSE, row.names = NULL) -> out
  out[!duplicated(out$id), , drop = FALSE]   # a remark about E1 further down is not a second rating
}
# How many planted errors somebody caught: only "yes" counts. NA when there was no such reviewer or the rating is not finished.
caught <- function(x) if (length(x) && all(x %in% c("yes", "partly", "no"))) sum(x == "yes") else NA

signed_by <- function(txt, code) {
  grepl(paste0("Approved by\\s+", gsub("([.-])", "\\\\\\1", code), "\\s*,\\s*\\S+"), txt, ignore.case = TRUE)
}
