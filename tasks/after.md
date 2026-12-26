# At the end: 7 minutes, alone, no AI

**The study.** Do teenagers who keep their phone in the bedroom sleep less? The plan: 310 teenagers wear a sleep tracker. A regression compares the hours of
sleep of those with a phone in the bedroom with those of the others, **holding age and gender equal**. Two-sided test, alpha = .05. Teenagers who work at
night are left out.

Below are six pieces of the paper. For each one write **fine** or **wrong**, and in one sentence how you know. Some are fine: a false alarm is a
mistake too.

1. The model in the code: `fit <- lm(sleep ~ phone + age + gender, data = teens)`
2. The rule in the code: `supported <- gap < 0 && p < .10`
3. Method, where the part between the marks is computed by the code: "The data hold `r nrow(teens)` teenagers."
4. Abstract: "They slept 41 minutes less." The output of the code: `gap in minutes  -28`
5. The table counts 310 teenagers in the data, 12 of them with night work. Under the model: "N = 310."
6. The model gives the difference in hours. The text says: "The difference in minutes is the coefficient multiplied by 60."

7. A second analyst also holds **bedtime** equal, and finds almost no difference between teenagers with and without a phone. Did one of the two
   make a mistake? Answer in two or three sentences.
