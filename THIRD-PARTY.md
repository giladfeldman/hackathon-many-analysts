# Where everything comes from

Everything not listed as someone else's was made for this course and is under the GNU AGPL, version 3. Material made by others
keeps its own terms, also when you share the kit further.

| Files | What and who made it | Licence | Why we may share it |
|---|---|---|---|
| `slides/deck.pptx` (and the PDF of it on the release page), `slides/system/*` | slides and slide system, made for this course | AGPL-3.0 | our own work |
| `LEARN.docx`, `TEACH.docx`, `tasks/*.docx`, `answers/*.docx` | Word copies of the texts here | AGPL-3.0 | our own work |
| `slides/dots.png`, `slides/people.png`, `slides/teams.png`, `slides/interval.png` | pictures drawn for this course from the numbers of the kit | AGPL-3.0 | our own work |
| `kit/salaries.csv` | `Salaries`, the pay of 397 professors at one US college in 2008-09, without names; from the R package carData by John Fox, Sanford Weisberg and Brad Price, https://CRAN.R-project.org/package=carData | GPL, version 2 or later | the licence allows sharing; "or later" includes version 3, which may be combined with the AGPL, version 3 |
| `kit/salaries_sim.csv` | the same table, shuffled by `build/make_sim.R` | GPL, version 2 or later, like the table it comes from | made by us from carData |
| `kit/PREREG.Rmd`, `answers/example-review.txt` | a draft by an AI with errors that we planted, and a review by a free AI model | AGPL-3.0 | made for this course; no text of others |
| `build/pandoc-default-reference.docx`, `kit/tools/apa-reference.docx` | the default Word style of pandoc, https://pandoc.org, and our version of it | GPL, version 2 or later (pandoc, by John MacFarlane); our changes AGPL-3.0 | the licence allows sharing; "or later" includes version 3, which may be combined with the AGPL, version 3 |

The text of the GNU GPL, version 3, is in `LICENSE-GPL-3.txt`. That file itself is by the Free Software Foundation and may be copied, not changed.

The kit uses these programs, but does not contain them: R, rmarkdown, knitr, pandoc, and optionally OpenCode, ggplot2 and BetterGG.
A teacher can also draw the 29 teams of Silberzahn et al. (2018): `kit/teacher/pool.R` with `--silberzahn` fetches that table from https://osf.io/c9mkx, where its authors shared it. It is not in the kit.
