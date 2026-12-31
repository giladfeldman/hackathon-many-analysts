# make_sim.R - builds kit/salaries_sim.csv, the simulated random data learners plan on.
# Same 397 rows, same columns, same counts of each rank, discipline and sex as carData::Salaries, but
# shuffled with a fixed seed. yrs.since.phd and yrs.service are shuffled as a pair, so they still belong together (in 16 rows of the
# real table somebody has more years of service than years since the PhD, and so here). Nothing else is related: any "gap" is chance.
# Run from the repository folder:  Rscript build/make_sim.R
e <- new.env(); utils::data("Salaries", package = "carData", envir = e); d <- as.data.frame(e$Salaries)
set.seed(20261208)
n <- nrow(d)
yrs <- d[sample.int(n), c("yrs.since.phd", "yrs.service")]
sim <- data.frame(rank = as.character(d$rank[sample.int(n)]), discipline = as.character(d$discipline[sample.int(n)]),
                  yrs.since.phd = yrs$yrs.since.phd, yrs.service = yrs$yrs.service,
                  sex = as.character(d$sex[sample.int(n)]), salary = d$salary[sample.int(n)])
out <- file.path("kit", "salaries_sim.csv")
con <- file(out, "wb"); utils::write.csv(sim, con, row.names = FALSE); close(con)
s <- sim; s$female <- s$sex == "Female"
f <- lm(log(salary) ~ female, data = s)
cat(sprintf("wrote %s: %d rows, %d women; raw log-gap %.3f (p = %.3f) - chance only\n", out, nrow(sim), sum(s$female),
            coef(f)[2], summary(f)$coefficients[2, 4]))
