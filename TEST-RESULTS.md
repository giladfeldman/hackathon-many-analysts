# What was tested, and what was not

Version 1.0.3. The zip offered for download has SHA-256: 6d1e3501bb4011db3976252d450921f50fb0f05b9cec63eb6439c97cd1c37b64

Which version a row is about: rows dated 2026-12-26 were done with version 1.0.0 or a build before it, and were not repeated unless a later row says so.
Rows dated 2026-12-31, and rows that name 1.0.1, were done with 1.0.1; rows that name 1.0.2 with 1.0.2; rows that name 1.0.3 with this version. What changed: `CHANGELOG.md`.

| What | Where | How we know | Result | Date |
|---|---|---|---|---|
| Kit tests: 19 of 20, as below. The one left out downloads pandoc; our connection was too slow for it | Windows 11, source folder of 1.0.3 | LOCAL-OS, and STUB for the AI steps | passed | 2027-01-01 |
| Kit tests: 19 of 20, as below, and the weighted analysis is no longer one of the 32. The one left out downloads pandoc; our connection was too slow for it | Windows 11, source folder of 1.0.2 | LOCAL-OS, and STUB for the AI steps | passed | 2027-01-01 |
| One AI review of the plan (step 2.2, reviewer A) with the rules of 1.0.2: no web pages, no other folder, no commands | Windows 11, OpenCode | REAL-AI: nemotron-3.5-super-vl found all 6 planted errors; laguna-xs-2.1, gemini-3-flash-preview, gemini-3.5-flash-lite and gemini-flash-lite-latest found 2 to 4 | passed. Gemini-4-hydrogen, gemini-helium and nemotron-3.5-lightning wrote nothing within 5 minutes, so they left the list; OpenCode's own three free models wrote nothing either that day, but did on earlier days | 2027-01-01 |
| The same reviewer, asked to open a web page | Windows 11, OpenCode | REAL-AI: gemini-3.5-flash-lite | refused by the rules, as intended | 2027-01-01 |
| Start file, then every check and the whole route without an AI, on the unpacked zip of 1.0.3 | fresh computers at GitHub: Mac with an Apple chip (macOS 26), Mac with an Intel chip (macOS 15), Windows Server 2025. R was installed by the test | REAL-OS: the workflow `real-computers.yml`; the same zip | passed on all three | 2027-01-01 |
| Start file, then every check and the whole route without an AI, on the unpacked zip of 1.0.2 | fresh computers at GitHub: Mac with an Apple chip (macOS 26), Mac with an Intel chip (macOS 15), Windows Server 2025. R was installed by the test | REAL-OS: the workflow `real-computers.yml`; the same zip | passed on all three | 2027-01-01 |
| Start file, then every check and the whole route without an AI, on the unpacked zip of 1.0.1 | fresh computers at GitHub: Mac with an Apple chip, Mac with an Intel chip, Windows Server. R was installed by the test | REAL-OS: the workflow `real-computers.yml`; the same zip | passed on all three | 2027-01-01 |
| Kit tests: 19 of 20, among them the whole route without an AI, the AI steps with a stand-in, damaged and locked files, a plan changed after the lock, pooling a class. The one left out downloads pandoc: our connection was too slow for it that day | Windows 11, R 4.4, source folder | LOCAL-OS, and STUB for the AI steps | passed | 2026-12-31 |
| One AI review of the plan (step 2.2, reviewer A) in the new folder that holds only the plan, its helper script and the shuffled data | Windows 11, OpenCode | REAL-AI: deepseek-v4.1-flash-free, on a build just before the last corrections of 1.0.1 | found all 6 planted errors. Reviewer B and the repair (step 3.1) were not repeated with a real AI | 2026-12-31 |
| `tools/check.py --self-test`: one planted fault per check | Windows 11 | LOCAL-OS | 63 of 63 found | 2026-12-31 |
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
