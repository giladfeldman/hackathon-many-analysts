# Many analysts

A free hackathon from the course *AI for (better) metascience*. Do it alone or teach it.

**The lesson:** careful people who ask one question of one table of numbers can get different answers, because they make different reasonable choices; a plan written down first keeps you from picking the answer you like.

| Time | Level | Cost | You need |
|---|---|---|---|
| 2 to 2½ hours in 4 parts; 45 minutes for the short route | beginner, no coding | 0. Every step also works without an AI. If a website asks for a bank card, stop there: never enter a card | a Windows or Mac laptop with two free programs, R and Python. `LEARN` says how to get them |

## What you will be able to do
- **O1** find errors in an analysis plan by comparing its text with the code, the data and the sources, and say which suspicions were false alarms
- **O2** accept or reject each remark of an AI reviewer, with a reason and the place you checked
- **O3** write and lock an analysis plan before you look at the real results, and explain one choice in it, such as whether to compare people of the same rank
- **O4** place your own result among 32 analyses of the same data, name the choice that moves the result most, and say what the picture does not show

## What you do
An AI wrote a short research plan about the pay of women and men professors at one US college (397 real people, 2008-09). We planted
errors in it. You hunt them alone, compare yourself with two AI reviewers, make the plan yours, and lock it. Only then do you open the
real data. (Nothing stops you from looking earlier: all files are in the kit. The lock is a record for yourself, not a guard.) At the end you see your number among 32 analyses of the same data, made with other choices. They do not all answer the same question, and
seeing which choice answers which question is the point.

## What you need to know first
What an average is, and roughly what a 95% confidence interval says: the range of values that fit the data well, if the model is right. That is enough; `LEARN.md` has a list of words.
You will meet one more idea, *holding something equal*. In two minutes: suppose the women in a table have worked there for fewer years.
Part of a pay gap could then be years, not sex. "Holding years equal" means comparing women and men with the same years. A regression
does that for all people at once. You read R code in this hackathon, but you never have to write it from nothing.

## Start here
- **Learning alone:** download the zip from the latest release on this page, unpack it, and open `LEARN.docx`.
- **Teaching:** read `TEACH.md`. Slides with notes are in `slides/`, answers in `answers/`.
- **Improving it:** report a problem or an idea with the *Issues* button, or read `CONTRIBUTING.md` on the project's web page.

What was tested, on which computers, and what was not: `TEST-RESULTS.md` on the project's web page.

## Privacy
Nothing is sent to us unless you say yes to a question at the start. `PRIVACY.md` shows exactly what. Whatever you answer, the kit asks GitHub for the newest list of
free AI models; GitHub then sees your internet address, as with any web page.
The AI service you choose sees what you write to it. Do not paste unpublished manuscripts or personal data.

## Known problems
See `TODO.md`.

## If you build on it
Using the kit, printing it and showing the slides asks nothing of you, and you may change it for yourself. If you share a changed version, or put
a website or tool made from this kit online, it must share its source too, under the same licence (AGPL-3.0). Material made by others keeps
its own terms: `THIRD-PARTY.md`. Before you give a changed copy to others, empty the address after `receiver` in
`share/message.json`: otherwise your learners are asked to send their messages to us. More workshops, courses and tools: https://scirenity.com

<!-- license-citation:start -->
## License and citation

Copyright (C) 2026-2027 Gilad Feldman.

This software is licensed under the [GNU Affero General Public License v3.0](LICENSE) (AGPL-3.0-only). You may use, study, modify and share it, including for commercial purposes, provided that the complete source code of any modified version is published under the same licence - including when the modified version is offered as a hosted online service.

**Commercial licences** without these conditions are available from the author: Gilad Feldman (https://orcid.org/0000-0003-2812-6599).

**How to cite.** If you use this software in research, please cite it. GitHub's *Cite this repository* button (from [CITATION.cff](CITATION.cff)) gives APA and BibTeX. In APA style:

> Feldman, G. (2027). *Many analysts* (Version 1.0.2) [Computer software]. https://github.com/giladfeldman/hackathon-many-analysts

<!-- license-citation:end -->
