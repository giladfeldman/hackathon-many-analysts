# Many analysts: teach it

Plan 3 hours: about 2 hours and 40 minutes of work, and a break. It was built for students of psychology and other social sciences, from the third year on, and works
from one person to a full room. Slides with notes: `slides/deck.pptx`.

## Prepare
**A week before.** Do it once yourself with `LEARN.docx`. Send the learners the zip and one request: "unpack it, double-click the start file, choose step 1.1,
and tell me what you see at the end". Most trouble in class is R that is not installed, and this finds it. If they want a free AI, let them install OpenCode at home.
Ask them to do `tasks/before.docx` at home too, without help.

**The day before.** Run steps 1.1 to 2.2 on the computer and the network you will use. Decide: everyone alone, or in pairs with one computer. Pairs talk more and need half the working computers.

**The morning.** Open the deck and the start file. Put the zip on a USB stick for those who come without it.

## Minute plan
| Minutes | What | Checkpoint | If late |
|---|---|---|---|
| 0-10 | Slides 1-4: 29 teams, the guess, the goals | everyone has a number in `MY-NOTES.txt` | skip slide 4 |
| 10-30 | Slides 5-6, steps 1.1-1.2: read the plan | everyone can point to a sentence and its code | read the Word file only |
| 30-42 | Slide 7, step 2.1: hunt alone, no AI | three problems on every list | 8 minutes of hunting instead of 10 |
| 42-62 | Slide 8, steps 2.2-2.3: two AI reviewers, then judge them | reviews 5 to 10 minutes, then judge them: a verdict with a reason for five points | one reviewer; answer `n` for the finished review |
| 62-77 | Slides 9-10, step 2.4: false alarms, the planted errors | `RATING.txt` is filled in | show of hands instead of the file |
| 77-90 | Break | | |
| 90-97 | Slide 11: rank | pairs can say which question each version answers | never cut this one |
| 97-125 | Slide 12, steps 3.1-3.2: choose, repair, lock | the menu says `LOCKED` | the AI repairs the plan; the learner reads the changes |
| 125-135 | Slide 13, step 3.3: the real data | two Word files side by side | |
| 135-145 | Slide 14, step 4.1: what an interval says | nobody says "so there is no gap" | step 4.1 runs during the next slide; it makes the line for the picture of your class |
| 145-160 | Slide 15, step 4.2: the 32 analyses, or the picture of your class | everyone names the choice that moves the result most | |
| 160-175 | Slides 16-17, step 4.3, `tasks/after.docx` | one sentence each: where was the AI wrong? | the task at home |

**One picture of the whole class.** Step 4.1 prints one line per learner, with a code word instead of a name. It is also in `kit/submission.txt`. Collect the lines in a
shared table with a column `Submission`, and save it as a CSV file in the folder `kit` on your computer. Then write `class` in the menu. You get `kit/pool_out/forest.png`,
with one dot per learner, and `summary.txt`. Share the table only with your class. A dot shows a number that can be recomputed, not a plan without errors: a learner who
repairs nothing gets a dot too, at -7.6%, and a `FLAG` on their own screen. A plan that was locked after the real results were shown on that computer carries `+seen` in its line
and gets an open dot. The picture trusts the lines: it cannot tell a line from `check.R` from one that somebody typed. If two learners happen to have the same code word (under 1 in 100 for a class of 30), only the last line
counts, and the summary names the word: let one of them start again in a new folder.

**What learners hand in**, if you want to give points: `MY-REVIEW.txt`, `JUDGE.txt`, `RATING.txt`, `MY-CHOICES.txt`, `PREREG.Rmd`, `PREREG-REAL.docx` and `MY-NOTES.txt`, all from the folder
`kit`. `card.txt` holds the code word: ask for it only if you must know who is who, and keep that list to yourself.

## When the AI or the network fails
A whole class shares one internet address, so a free AI can stop for everyone at once. The menu offers the next free model by itself.
More than 10 minutes stuck: everyone answers `n`, and the kit gives them a finished AI review of the same plan. No step needs an AI, and after step 1.1 has run
once on a computer no step needs the internet, except looking up a source.

| Trouble | What helps |
|---|---|
| R cannot be installed on a computer | work in pairs, or follow with `answers/` and the slides |
| The Word file does not appear | it is still open in Word; close it and choose the step again |
| Everybody found everything with the AI | good: now ask which of the AI's other points were a matter of taste, and who checked |

## Answers
Everything is in `answers/`, and learners have it too. `planted-errors` has the six errors, four things that are right although they look wrong, and one
repaired version. `example-review` is a real AI review. `tasks-key` has the two short tasks. Tell learners that the folder exists, and that reading it before
step 2.1 costs them the comparison with the AI. The guide says so at its start. In the example review some errors have another weight (serious or small) than in our list: weight is an opinion, finding is not.

**What learners usually get wrong**
- "Not significant, so there is no gap." The interval runs from almost 10% less to 2% more.
- "Rank must be held equal, it is a confounder." No. A confounder comes before both sex and pay, and nothing here comes before sex. Rank comes after it: if women are
  promoted more slowly, rank is part of the way to lower pay. Holding rank equal answers another question, the gap among people of one rank. Even that gap is not simply
  "discrimination": something nobody measured may affect both promotion and pay. Discipline, years since the PhD and years of service come after sex too, so holding
  them equal also changes the question; rank is the clearest case, not the only one.
- "With rank, 0 of 16 intervals exclude zero, so within a rank there is no gap." The same mistake as the first one, sixteen times.
- "The more the AI flags, the better." Every false alarm costs time, and some "repairs" do damage.
- "The lock makes the plan good." It only records what was decided, and when. It cannot prove that nobody looked first.

## Assessment
Points for reasons and for checks that were written down, not for finding everything. "I found no error here" is a good
answer when it is true.

| | 0 | 1 | 2 |
|---|---|---|---|
| Own hunt (O1) | nothing written | problems without a place or a repair | place, problem and repair; afterwards, any false alarms named, or "none" |
| Verdicts on the AI (O2) | none, or all "accept" | verdicts with a reason | reasons that name what was opened |
| Plan (O3) | text and code differ | they agree | they agree, and the choice about rank is explained with the question it answers |
| Reading the 32 (O4) | nothing written, or "the answer is X%" | names the choice that matters most | also says what the picture does not show |

A result that is not significant, or a plan that was changed after the lock and says so, costs no points.

## Make it shorter or change it
- **90 minutes**, without an AI and without a lock. Learners do step 1.1 at home. Points only for O1 and O4.

  | Minutes | What |
  |---|---|
  | 0-10 | Slides 1-3: 29 teams, the guess |
  | 10-25 | Slides 5-6, step 1.2: read the plan |
  | 25-40 | Slide 7, step 2.1: hunt alone |
  | 40-52 | Slide 10, step 2.4, by show of hands: who found which error? |
  | 52-60 | Slide 11: rank |
  | 60-75 | Slide 15, step 4.2 (answer `y`): the 32 analyses, without a dot of their own |
  | 75-82 | Slide 14: the interval includes zero, is there no gap? |
  | 82-90 | Slide 17. Ask: which of your suspicions was a false alarm, and how did you find out? |

- **45 minutes, no computers for learners:** slides only. Before class, do step 1.2 yourself and print `kit/PREREG-SIMULATED.docx` and `kit/PREREG.Rmd`; learners hunt on paper.
- **Two sessions:** stop after part 2. Writing the choices is good homework.
- **Other errors:** for this you need the whole project from its web page, not only the zip. `build/planted-key.txt` holds the list. Change it and `kit/PREREG.Rmd` together,
  change `still_there` in `kit/tools/kitlib.R`, and run `build/make_key.R`. An AI can do this with you.
- **Other data:** the kit is written for this table. A new table needs changes in `kit/report_gap.R`, `kit/tools/kitlib.R` and `kit/all_analyses.R`.

## Five questions after class
Your answers improve the next version. Please open an issue with them; name no learners.
1. Where did learners get stuck, and what did the screen say?
2. Which step took much longer or shorter than planned?
3. What did they misunderstand?
4. What did you skip or change?
5. What would you do differently next time?
