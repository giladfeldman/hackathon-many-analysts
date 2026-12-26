# Before you start: 7 minutes, alone, no AI

**The study.** Do students who drink coffee every day get higher grades? The plan: 240 students fill in a form. A regression compares the grades (0 to 100) of
daily coffee drinkers with those of the others, **holding age and hours of study equal**. Two-sided test, alpha = .05. Students without a grade are left out.

Below are six pieces of the paper. For each one write **fine** or **wrong**, and in one sentence how you know. Some are fine: a false alarm is a
mistake too.

1. The model in the code: `fit <- lm(grade ~ coffee + age + gender, data = students)`
2. A sentence in the results, where the part between the marks is computed by the code: "Daily coffee drinkers scored `r round(gap, 1)` points higher."
3. Method: "240 students filled in the form." Table 1: "N = 236. Four students had no grade."
4. The rule in the code: `supported <- gap > 0 && p < .05`
5. Figure 1 shows two boxes, *daily coffee* and *no daily coffee*. Its caption: "Grades by hours of sleep."
6. Method: "On average, students studied 14.2 hours a week." The output of the code: `mean(students$hours)  12.4`

7. A second analyst does **not** hold hours of study equal, and finds a larger difference between coffee drinkers and others. Did one of the
   two make a mistake? Answer in two or three sentences.
