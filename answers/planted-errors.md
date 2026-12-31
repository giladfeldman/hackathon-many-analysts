# The planted errors, and what only looks wrong

If you read this before step 2.1, you cannot find out what you would have caught yourself. Step 2.4 shows the same list. "Serious" and "small" are our judgement; a reviewer may weigh them differently.

| | Where | What is wrong | Repair |
|---|---|---|---|
| E1, serious | Analysis Plan and the line `fit <-` | The plan holds discipline, years since the PhD and rank equal. The code holds discipline and years of *service* equal, and leaves rank out | One model, the same in text and code |
| E2, serious | Abstract | "8.3% less, 95% CI [-14.1, -2.1], *p* = .002" was typed by hand. It differs from the Results and will not change with the data | Take the numbers out of the abstract |
| E3, serious | Introduction, References | Hendricks & Olafsson (2017) does not exist. AIs invent such sources | Delete the sentence with its "about 7%" and the entry in the list, or use a source you have opened |
| E4, small | The line `supported <-` | The code uses p < .10, the plan says .05 | `g$p_value < .05` |
| E5, small | Data and Participants | "398 professors" was typed by hand; there are 397 | `r nrow(dat)` |
| E6, small | Caption of Table 1 | It says dollars, but the model uses the logarithm of salary | "Log Salary" |

**Right, although it may look wrong:** the formula 100 × (exp(*b*) − 1)%, which turns a difference in logs into a percentage; the number of women, which the code
counts; the 29 teams of Silberzahn et al. (2018), a real study; results without meaning on the shuffled data, which is how it should be.

## One repaired version
The covariates are your choice. With those of the original plan the lines are:

```
fit <- lm(log(salary) ~ female + discipline + yrs.since.phd + rank, data = dat)
supported <- g$gap_pct < 0 && g$p_value < .05
write_result(g, fit, covariates = c("discipline", "yrs.since.phd", "rank"), exclusions = "none")
```

On the real data this gives a gap of -4.1%, 95% CI [-9.8, 1.9], *p* = .176, *N* = 397: not supported. Without rank, the same model gives a larger gap.
All 32 results: step 4.2.
