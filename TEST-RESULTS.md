# What was tested, and what was not

Version 1.0.0. The zip offered for download has SHA-256: bf683a031b481915e059ee712eebada4a436b4d1db5316d2445d66e44ca14143

| What | Where | How we know | Result | Date |
|---|---|---|---|---|
| Whole route without an AI, through the menu | Windows 11, R 4.4 | LOCAL-OS: `tests/test_kit.py`, in a folder whose name has a space and a foreign letter | passed | 2026-12-26 |
| Changing to another free model, and a request the menu cannot send | Windows 11 | STUB: a stand-in for the AI | passed | 2026-12-26 |
| Two AI reviews of the plan (step 2.2), twice; the second time told to read only the plan, its helper script and the shuffled data | Windows 11, OpenCode 2.6 | REAL-AI: deepseek-v4.1-flash-free and mimo-v2.6-flash-free; gemini-4-hydrogen gave no answer within 5 minutes | both found all 6 planted errors, both times | 2026-12-26 |
| An AI repairs the plan (step 3.1), with rank left out as the learner chose | Windows 11, OpenCode 2.6 | REAL-AI: deepseek-v4.1-flash-free | all 6 errors repaired, text and code agree, the Word file was made | 2026-12-26 |
| Whole route without an AI, through the menu | fresh computers at GitHub: Mac with an Apple chip (macOS 26), Mac with an Intel chip (macOS 15), Windows Server 2025 | REAL-OS: the workflow `real-computers.yml`, the same zip | passed on all three; the first run found two faults, corrected | 2026-12-26 |
| `LEARN.md` followed by a beginner without an AI, and by a free AI on its own | Windows 11 | SIMULATED-LEARNER, on the version before the last corrections | both finished; two counting errors and unclear steps found and corrected | 2026-12-26 |
| A learner who makes mistakes: skips steps, breaks the code, changes the locked plan | Windows 11 | SIMULATED-LEARNER, on the version before the last corrections | 8 problems found and corrected | 2026-12-26 |
| `TEACH.md` followed by a teacher who prepares a class | Windows 11 | SIMULATED-LEARNER, on the version before the last corrections | the 3-hour plan works; class picture, 90-minute plan and hand-in rules corrected | 2026-12-26 |
| First start with R but without RStudio and without any added package: the kit installs what it needs, up to the finished Word file | clean Linux (R 4.4.2, a container) | STAND-IN for a new Windows or Mac computer | passed after corrections: own download address, longer time limit, and pandoc straight from its maker | 2026-12-26 |
| First start without R | clean Linux (a container) | STAND-IN | says what to install and opens the guide | 2026-12-26 |
| First start without R, then with R from CRAN and no added package or pandoc | fresh computers at GitHub: Mac with an Apple chip (macOS 26), Mac with an Intel chip (macOS 15), Windows Server 2025. Python was there already | REAL-OS | passed on all three | 2026-12-26 |
| An AI step on a Mac | | NOT RUN | | |
| The warnings that Windows and Mac show for a downloaded file, seen by a person | | NOT RUN | | |
| The three figures with BetterGG | | NOT RUN | | |
| In a class | | NOT RUN: an earlier version was used in a class; this one was not | | |

STUB: with a stand-in for the AI. STAND-IN: another system playing the part. LOCAL-OS: on the author's own computer.
REAL-OS: on a fresh, real machine. REAL-AI: a real free model did it. SIMULATED-LEARNER: an AI that had only the public
files; it finds missing steps, not confusion. CLASS: used in a class. NOT RUN: not tested.

Not known: whether people learn more with this than without it, and how it works with a screen reader.
A result older than 12 months says little about today's AI services; treat it as not tested.
