# Many analysts: work through it alone

At the end you have: a research plan that you repaired and locked, the same text filled with real numbers, and a picture that shows your
result among 32 analyses of the same data. You can stop after any part and continue another day.

**Only 45 minutes?** Do steps 1.1 and 1.2, then 4.2 (answer `y`: the plan then stays unlocked) and 4.3.

**Want to be surprised?** Then read this guide step by step. Nothing in the kit is hidden from you, so you can also spoil it: the folder `answers`, `TEACH.docx`, the slides
and the section *Numbers to compare with* near the end hold the errors and the results. Your guess and your plan are worth most when you make them first.

## Before you start
1. If this is still inside the zip: unpack the whole zip first (right-click > *Extract All* on Windows, double-click on a Mac), best in Documents.
2. Do the task in `tasks/before.docx` (7 minutes, no help). Type your answers in the file, or write them on paper. You do a similar one at the end. It is feedback for yourself, not a test.
3. Double-click `START-WINDOWS.cmd` or `START-MAC.command`. If your computer warns you: on Windows choose *More info > Run anyway*; on a Mac open
   *System Settings > Privacy & Security* and choose *Open Anyway*.
4. A window with a menu opens. The first time a page also asks whether the kit may tell us, without your name, what worked and what did not; answer as you like, nothing is sent without your yes. Write the number of a step and press Enter, or only Enter for the next step. The menu opens the files you need
   and does the computer work. All your files are in the folder `kit`; save them, close them, and go back to the menu.

**You need two free programs**, both with the suggested settings: Python (https://www.python.org/downloads/) for the menu, and R (https://cran.r-project.org) for the
analysis. If one is missing, the start file says so. The first start may take some minutes and needs the internet: it fetches what is missing, such as two R packages, and Python if this computer has the helper program `uv`.
**A free AI is optional**: see below.

**A word you do not know?** See *Words you will meet*, near the end of this guide.

**The menu does not start, or you cannot install Python?** Open the files in `kit` yourself. In RStudio (free, https://posit.co/downloads/), open one of the scripts and press the *Source* button: `start.R`, `knit.R`,
`reveal.R`, `lock.R`, `check.R` or `all_analyses.R`. Each step says which one.

## The free AI: get it, open it, change it
It is optional: every step also works without it.
1. **Get it:** OpenCode is free, https://opencode.ai. Its own free models needed no account when we last looked (26 December 2026); such offers change. **Never enter a bank card.** If a page asks for one, close it.
2. **Use it:** the menu finds it, sends the requests and offers a free model. You can also open the folder `kit` in OpenCode yourself, choose a free model, and paste a
   request from this guide.
3. **It stops, is silent, or says that a limit is reached:** the menu offers the next free model. In OpenCode itself, press Stop, choose another free model, and write
   `continue`. Nothing is lost.
4. **Still nothing after ten minutes:** do the step *Without the AI*. It counts the same.

## Part 1: Read a plan that an AI wrote (20 minutes)
*Serves: O1*

**Finish line:** your guess is written down, and you can point to one sentence of the Word file and to the line of code that makes its number.

### Step 1.1: Write down your guess
**Do this:** choose `1.1`. The table holds 397 professors at one US college, 39 of them women, with their pay for nine months in 2008-09. Write in
`MY-NOTES.txt`: how much less, or more, do the women earn, in percent? How sure are you? (Script: `start.R`)

**You should see:** `READY.` in the menu, and your own words in `MY-NOTES.txt`. The menu also drew a code word, such as `calm-panda-43`, and a point of
view, such as *Think like an HR pay-equity auditor*. Use the point of view later when you make choices, or ignore it.

### Step 1.2: Make the Word file of the plan, and read it
**Do this:** choose `1.2`. Two files open: the Word file `PREREG-SIMULATED.docx`, and `PREREG.Rmd`, the text file it is made from. `PREREG.Rmd` holds the
sentences and the R code. (Script: `knit.R`)

**You should see:** a paper of a few pages with an introduction, a method, one table and one figure. Its results mean nothing yet: they come from
shuffled data, so that you can repair the plan before you know the answer.

**Check yourself:** The Word file says "39 are women". Where does that number come from? Look for `sum(dat$female)` in `PREREG.Rmd`. *Answer first; what we say is at the end of this guide.*

## Part 2: Find what is wrong in it (45 minutes)
*Serves: O1, O2*

We planted errors in the text and in the code. We tell you how many in step 2.4.

**Finish line:** a filled `RATING.txt`: what you caught, what the AI caught, and who raised false alarms.

### Step 2.1: Hunt alone, without AI
**Do this:** choose `2.1` and take ten minutes. Compare four things: the plan with the code, the numbers with the data, the captions with the figures and tables,
and the sources with a search on the web. For a source, paste its title into Google Scholar or https://search.crossref.org. A real article shows up with the same
authors, year and journal. If nothing like it shows up, be suspicious. Write one problem per line in `MY-REVIEW.txt`, below the line *Write below this line*.

**You should see:** `You wrote 4 line(s).`, or however many you found. Stuck after five minutes? Read the paragraph *Analysis Plan*, then the line that starts
with `fit <-`. Do they say the same?

### Step 2.2: Let two AI reviewers look
**Do this:** choose `2.2` and press Enter for the free AI model it offers. While it works (1 to 5 minutes each), read your own list again and mark your least sure point.

**Ask the AI:**
> Read REVIEW-A-PROMPT.txt and do exactly what it says.

The menu gives each reviewer a separate folder with only the plan, its helper script and the shuffled data, so the answers are not there. If you ask an AI yourself in the folder
`kit`, only the request tells it what not to read.

**You should see:** `REVIEW-A.txt`, and `REVIEW-B.txt` from a second model: numbered lines such as `A1 | SERIOUS | where | what is wrong | how to fix it`.

**Without the AI:** answer `n`. The menu then gives you a review that a free AI wrote earlier about this same plan, as `REVIEW-A.txt`. There is no reviewer B on
this route: write `none` for B in step 2.4.

### Step 2.3: Judge the reviewers
**Do this:** choose `2.3`. For every point write a line in `JUDGE.txt`: accept or reject, and why. Open the place it is about before you decide.

**You should see:** your verdicts, such as `A4 | accept | the data have 397 rows, I counted them in salaries_sim.csv`.

### Step 2.4: See the planted errors
**Do this:** choose `2.4`. Then fill in `RATING.txt`: who caught what, you or the AI? (Script: `reveal.R`)

**You should see:** `The planted errors (6: 3 serious, 3 small)`, each with the place and the repair. Below it are four things that look wrong but are right.
A reviewer may call an error serious that our list calls small, or the other way round. That is its opinion against ours: rate whether it *found* the error. It may also be right about something that
we did not plant; then accept it in `JUDGE.txt`.

**Check yourself:** Did you or an AI call something an error that is on the second list? *Answer first; what we say is at the end of this guide.*

## Part 3: Make the plan yours, lock it, open the real data (45 minutes)
*Serves: O3*

**Finish line:** `PREREG-REAL.docx`: your own plan, unchanged, filled with the real numbers.

### Step 3.1: Choose, and repair the plan
**Do this:** choose `3.1`. First write your choices in `MY-CHOICES.txt`. The most important one: do you compare women and men **of the same rank**? If women
are promoted more slowly, part of the pay gap runs through rank, and holding rank equal takes that part away. Leaving rank out keeps it in.
Neither is a mistake. They answer different questions. (And "the gap within a rank" is not simply "discrimination": rank itself comes after sex, and things that
nobody measured can affect both promotion and pay.) Discipline, years since the PhD and years of service also come after sex, so holding them equal changes the question too. Rank is only
the clearest case.
Then change `PREREG.Rmd`: repair the errors, and make the text, the line that starts with `fit <-`, and the list `covariates =` follow your choices. The text names them in four places: the abstract, the
hypothesis (H1), *Measures* and *Analysis Plan*.
The names in the data are `discipline`, `yrs.since.phd`, `yrs.service` and `rank`. A complete model line looks like this:
`fit <- lm(log(salary) ~ female + discipline + yrs.since.phd, data = dat)`. This one leaves rank out. It shows the form, not the right answer.
Do you leave people out? Then add a line below `dat <- ...`, such as `dat <- dat[dat$yrs.since.phd <= 40, ]`, say it in the *Analysis Plan*, and tell `write_result(...)`: `exclusions = "more than 40 years since the PhD", subset_r = "yrs.since.phd <= 40"`.
The invented source goes twice: the sentence with its "about 7%" in the introduction, and its entry in the references.

**Ask the AI:** (answer `y` in the menu)
> Read REVISE-PROMPT.txt and do exactly what it says.

**You should see:** a new Word file in which the text and the table say the same. If an AI changed the file, read every change; your version from before is
`PREREG-before-AI.Rmd`.

**Without the AI:** change the lines yourself. The list from step 2.4 gives the repair for each planted error. Forgot one? The menu tells you in step 3.2.

### Step 3.2: Lock the plan
**Do this:** choose `3.2`, read the line with your analysis, and answer `y` if it is what you want. (Script: `lock.R`)

**You should see:** your paragraph *Analysis Plan* and your model, one above the other. You judge whether they say the same. A `NOTE` appears if a planted error seems
to be left, or if the words and the code seem to differ. A program compares words, not meaning, so the note can be wrong. You may lock anyway. Then `LOCKED`, with the time and a fingerprint of your file. The menu signs the plan with your code word. From now on, a change in the plan
can be seen. The lock is a record of what you decided and when. It does not prove that nobody peeked: the data are in the folder.

### Step 3.3: Open the real data
**Do this:** choose `3.3`. The menu changes one word in your file: `"simulated"` becomes `"real"`. Compare the result with your guess in `MY-NOTES.txt`.

**You should see:** two Word files side by side with the same sentences and different numbers. Your number depends on your
choices. The result of one common choice stands in *Numbers to compare with*, near the end.

**Check yourself:** Does your interval include zero, or would it with another choice? Does that show that there is no gap? *Answer first; what we say is at the end of this guide.*

## Part 4: Your answer among 32 analyses (25 minutes)
*Serves: O4, O2*

**Finish line:** the picture `ALL-ANALYSES.png`, with your own result in it, and four sentences in `MY-NOTES.txt`.

### Step 4.1: Check your number
**Do this:** choose `4.1`. The menu makes your result twice and computes it again in another way. It takes up to two minutes. Meanwhile,
write in `MY-NOTES.txt`, which the menu opens: if you had made the other choice about rank, how would your number change? (Script: `check.R`)

**You should see:** `ALL RULES PASS`, and one line with your code word and your result. In a class, that is the line you hand in.

### Step 4.2: See all 32 analyses
**Do this:** choose `4.2`. We ran every combination of five choices: salary in dollars or on a log scale, and discipline, years since the PhD, years of
service and rank, each in or out. (Script: `all_analyses.R`)

**You should see:** a picture with 32 dots and yours; a minus means that women earn less. The squares under each dot say which choices were made: filled is yes. Count for yourself: how many of the 16 intervals without rank exclude
zero, and how many of the 16 with rank? The menu prints the answer, and it also stands in *Numbers to compare with*. All 32 are in `all-analyses.csv`.
The two scales do not measure exactly the same. In dollars, the gap is a difference in average pay, given as a percentage of the average pay of the men. On the log scale it compares typical pay (the geometric
mean), which a few very high salaries move less. Here the two are close; in other data they need not be.

**Check yourself:** Which choice moves the answer most? And are these 32 research teams who disagree? *Answer first; what we say is at the end of this guide.*

### Step 4.3: What did you learn?
**Do this:** choose `4.3` and write the lines under *AT THE END* in `MY-NOTES.txt`. Answer this too: if somebody shows you only *one* of the 32
results, what would you ask?

**You should see:** your guess from step 1.1, your result, and what you make of them, in one file. The menu has filled in the numbers, if you did step 4.2.

## Where was the AI wrong, and how did you know?
Write down one thing an AI got wrong or missed, and what you opened to find out: the source, the data or the code. "It looked wrong" is not a check.
If both reviewers found every planted error, look at their *other* points: which one would have made the plan worse?
Then do `tasks/after.docx` and compare your points with `answers/tasks-key.docx`.

## Your own idea
- **Make the 32 into 64.** Ask the AI: "Add one more choice to `all_analyses.R`: leave out the assistant professors, or not. Explain each line you change."
- **Different figures.** Send the AI the request in `kit/PLOTS-PROMPT.txt`. It adds three figures to a copy of your paper, with BetterGG, an R package.
- **Another table.** Take a table you know, and one question. Write down the choices that a careful person could make differently before you analyse it.
- **A paper you like.** Find its analysis section. Which choices do the authors explain? Which ones would you want to see done the other way?

What does this not show? Pay at one US college in 2008-09. It does not say why ranks differ, and nothing about today or other places.

## Numbers to compare with
**Step 3.3.** With discipline, years since the PhD and rank held equal, on the log scale, women earned 4.1% less, 95% CI [-9.8, 1.9]. The interval includes zero, and it also fits a gap of almost 10%.

**Step 4.2.** The gap runs from -12.2% to -3.8%. Without rank, 6 of 16 intervals exclude zero. With rank, none of 16 does. That does not show that there is no gap within a rank: all 16 of those intervals
also fit a gap of more than 9%.

## Words you will meet
| Word | What it means here |
|---|---|
| Regression | A calculation that compares groups while holding other things equal, such as years or rank |
| Covariate | One of those other things that are held equal |
| Model | The line that starts with `fit <-`: what is compared, and what is held equal |
| Log scale | Salaries are turned into logarithms before the comparison. Differences then become percentages, and a few very high salaries weigh less |
| *b*, SE | The difference the regression finds, and how uncertain it is (standard error) |
| 95% confidence interval (CI) | The range of values that fit the data well, if the model is right. If many studies were done the same way, about 95 of 100 such intervals would hold the true value |
| *p*, alpha | *p* is small when a difference this large *or larger* would be rare if there were no difference at all and the model were right. Alpha is the limit chosen beforehand, here .05 |
| Two-sided | The test counts a gap in either direction, not only the one you expect. The plan calls the hypothesis supported only when the gap is in the expected direction, so chance alone gives that verdict in about 2.5 of 100 studies, not 5 |
| Planted error | A mistake we put in on purpose |
| `PREREG.Rmd`, knitting | A text file with sentences and R code. Knitting runs the code and makes the Word file (a program called pandoc does the last part) |
| Inline code | A piece of code inside a sentence, such as `` `r nrow(dat)` ``. The Word file shows its result: 397 |
| The top of the file | The lines between the two `---`: title, author and abstract. It is read before the code runs, so computed numbers do not work there |
| Lock, fingerprint | The menu computes a short code from your plan. If one letter of the plan changes, the code changes too |
| Seed | A start number for chance, so that every run gives the same result |

## Check yourself: what we say
**Step 1.2.** The Word file says "39 are women". Where does that number come from? Look for `sum(dat$female)` in `PREREG.Rmd`. The usual wrong answer is "somebody typed it". The code counted it, so it stays right when the data change. Now look for numbers that *were* typed.

**Step 2.4.** Did you or an AI call something an error that is on the second list? The usual wrong idea is that more remarks make a better review. A false alarm costs time, and "repairing" it can break something that was right. An example from our own test: the abstract ends with "We discuss what the size of the gap means for pay-equity audits". An AI reviewer wanted that sentence out, because the plan has no Discussion section. It is a fair remark about a finished paper, but no error in a plan: the discussion is written after the results. We would reject it, and say why.

**Step 3.3.** Does your interval include zero, or would it with another choice? Does that show that there is no gap? The usual wrong answer is yes. An interval that includes zero shows that these data, with 39 women, fit both no gap and a gap as large as the other end of the interval. "We cannot tell" is different from "there is none".

**Step 4.2.** Which choice moves the answer most? The usual wrong answer is "log or dollars". Compare the two colours: it is rank. And are these 32 research teams who disagree? No. They are our own analyses, made by one program. In real life, 29 teams did analyse one data set, and their answers differed too (Silberzahn et al., 2018, https://doi.org/10.1177/2515245917747646).

## If something goes wrong
| You see | Do this |
|---|---|
| The AI stops, or says a limit is reached | The menu offers another free model: press Enter. Or answer `n` and use *Without the AI*. Never enter a bank card |
| `R is not on this computer yet` | Install it from https://cran.r-project.org with the suggested settings, and start again. No permission to install? Read this guide with the files in `answers/` |
| `pandoc is missing` | Install RStudio or Quarto (https://quarto.org), which bring it along, and start again |
| `Close PREREG-SIMULATED.docx in Word first` | Close the Word file, then choose the step again |
| `knitting stopped with this error` | Look at the line it names in `PREREG.Rmd`: often a bracket or a misspelt name. Or copy the message to the AI and ask it to repair that line |
| `could not find function "f1"` or `object 'g' not found` | A computed number stands in the abstract, which is read before the analysis has run. Take the number out of the abstract |
| `changed after it was locked` | You, or an AI, changed the plan after step 3.2. The menu offers to bring the locked plan back; your version is kept. Or lock the change in step 3.2: it is then marked |
| `NOTE`: the paragraph and the model seem to hold different things equal | Compare them. If they differ, change one, then do steps 3.2, 3.3 and 4.1 again. If they mean the same, ignore the note |
| `FLAG`: planted errors are still in the plan | `ALL RULES PASS` means that the number can be recomputed, not that the paper is right. Repair the plan and lock it again, or say in your notes what is left |
| `The kit checks one kind of model` | Use the form in step 3.1. Keep `female` once, without `*` or `:` |
| `Python was not found` | Install it from https://www.python.org/downloads/ and start again |
| The start window closes at once | Move the whole folder to Documents and start again; the folder may still be inside the zip |
