"""The whole route through the menu, without an AI and with a stand-in for it, on a fresh copy of the kit. Needs R.

    python -m pytest -q tests/test_kit.py
To test the zip that people download: unpack it and set HACKATHON_ROOT to the unpacked folder.
"""
import csv
import json
import os
import re
import shutil
import subprocess
import sys
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parents[1]
WORK = ("card.txt", ".lock.json", ".runs.log", ".reveal.json", ".menu.json", "RATING.txt", "submission.txt", "result.json", "result-simulated.json", "all-analyses.csv", "ALL-ANALYSES.png")


@pytest.fixture()
def kit(tmp_path):
    d = tmp_path / "Jörg x" / "hackathon"
    shutil.copytree(os.environ.get("HACKATHON_ROOT") or ROOT, d, ignore=shutil.ignore_patterns(".git", "dist", "__pycache__", "*.docx", "*.pptx", *WORK))
    shutil.copy(ROOT / "kit/tools/apa-reference.docx", d / "kit/tools")
    return d / "kit"


def go(kit, answers, *args, **env):
    f = kit.parent / "answers.txt"
    f.write_text("\n".join(answers) + "\n", encoding="utf-8")
    e = {**os.environ, "HACKATHON_ANSWERS": str(f), "HACKATHON_NO_BROWSER": "1", "HACKATHON_SHARE": "off", "PYTHONIOENCODING": "utf-8", "HACKATHON_OPENCODE": "no-such-program",
         "XDG_DATA_HOME": str(kit.parent / "data"), **env}
    r = subprocess.run([sys.executable, str(kit / "menu.py"), *args], capture_output=True, text=True, encoding="utf-8", errors="replace", env=e, timeout=400)
    assert "Traceback" not in r.stderr, r.stderr
    return r.stdout


def change(f, *pairs):
    s = f.read_text(encoding="utf-8")
    for a, b in pairs:
        assert a in s, a
        s = s.replace(a, b)
    f.write_text(s, encoding="utf-8", newline="\n")


def kit_r():
    """The R that the menu itself uses."""
    sys.path.insert(0, str(ROOT / "kit"))
    import menu
    return menu.rscript()


def repair(kit):
    """The six planted errors, repaired the way a learner would."""
    f = kit / "PREREG.Rmd"
    s = f.read_text(encoding="utf-8")
    s = re.sub(r"Audits of U[.]S[.]\s+universities report.*?[(]Hendricks & Olafsson, 2017[)][.]", "", s, flags=re.S)
    s = re.sub(r"Hendricks, M[.] L[.].*?44-61[.]\n\n", "", s, flags=re.S)
    f.write_text(s, encoding="utf-8", newline="\n")
    change(f, ("women earned 8.3% less than men, 95% CI [-14.1, -2.1], *p* = .002.", "we report the gap in the Results."), ("hold 398 professors", "hold `r nrow(dat)` professors"),
           ("female + discipline + yrs.service", "female + discipline + yrs.since.phd + rank"), ('c("discipline", "yrs.service")', 'c("discipline", "yrs.since.phd", "rank")'),
           ("p_value < .10", "p_value < .05"), ("Salary in Dollars", "Log Salary"))


def test_the_whole_route_without_an_ai(kit):
    out = go(kit, ["1.1", "", "1.2", "4.3", "", "2.2", "q", "q"])
    assert "There is no number after the first question" in out and "Step 1.1 is done" not in out and "[Enter] for 1.2" in out and "still empty" in out and "Step 4.3 is done" not in out, out
    assert "Back to the menu" in out and "Step 2.2 is done" not in out, out
    change(kit / "MY-NOTES.txt", ("____ percent\nHow sure", "8 percent\nHow sure"))
    out = go(kit, ["1.1", "", "1.2", "q"])
    assert "Step 1.1 is done" in out and "Step 1.2 is done" in out and (kit / "PREREG-SIMULATED.docx").exists(), out
    out = go(kit, ["2.1", "", "2.4", "", "3.3", "q"])
    assert "still empty" in out and "what you would have caught" in out and "The planted errors" not in out and "not locked yet" in out, out
    with (kit / "MY-REVIEW.txt").open("a") as f:
        f.write("Abstract: the result is typed by hand\nData: 398 professors, but N = 397\n")
    out = go(kit, ["2.1", "", "2.2", "n", "2.3", "", "2.4", "", "3.2", "y", "q"])
    assert "You wrote 2 line(s)" in out and "REVIEW-A.txt now holds a review" in out and "A7 |" in (kit / "REVIEW-A.txt").read_text(encoding="utf-8") and "The planted errors (6: 3 serious, 3 small)" in out and "false alarm" in out and "has no verdict below the line" in out, out
    assert "still in the plan, as far as a program can see: planted error E1, E2, E3, E4, E5, E6" in out and "RATING.txt still has a ?" in out and "Step 3.2 is done" in out, out
    change(kit / "PREREG.Rmd", ("398 professors", "397 professors"))
    out = go(kit, ["3.2", "", "q"])
    assert "planted error E1, E2, E3, E4, E6" in out and out.index("still in the plan") < out.index("Lock this plan now?") and "Step 3.2 is done" not in out, out
    change(kit / "PREREG.Rmd", ("397 professors", "398 professors"))
    repair(kit)
    with (kit / "JUDGE.txt").open("a") as f:
        f.write("1. A1 | accept | I compared the text with the line fit <-\nA9 | reject | a matter of taste\nA10 | reject | true once the others are repaired\n")
    (kit / "RATING.txt").write_text((kit / "RATING.txt").read_text().replace("me: ? | A: ? | B: ?", "me: yes | A: yes | B: none") + "- E1 | me: yes | A: no | B: no\n")
    assert "You judged 3 of 10 points" in go(kit, ["2.3", "", "q"])
    out = go(kit, ["3.1", "", "", "3.2", "y", "3.3", "q"])
    assert "NOTE: " not in out and "LOCKED" in out and "Locked again before the real data" in out and (kit / "PREREG-REAL.docx").exists(), out
    with (kit / "MY-NOTES.txt").open("a") as f:
        f.write("The choice that moved the number most: rank\n")
    out = go(kit, ["3.2", "2.4", "", "q"])                     # nothing changed: the same lock, no new date, no mark
    assert "This plan is locked already" in out and "Step 2.4 is done" in out, out
    out = go(kit, ["4.1", "4.2", "4.3", "", "q"])
    assert "ALL RULES PASS" in out and "no flags" in out and "NOTE  " not in out and "Step 4.3 is done" in out, out
    assert "The 32 analyses went from -12.2% to -3.8%. Yours: -4.1% [-9.8, 1.9]." in (kit / "MY-NOTES.txt").read_text(encoding="utf-8")
    assert "My guess was: 8 percent. The 32" in (kit / "MY-NOTES.txt").read_text(encoding="utf-8")
    assert "gap=-4.12, low=-9.81, high=1.92" in (ROOT / "build/make_pictures.py").read_text(encoding="utf-8")  # the slide shows the same result
    line = (kit / "submission.txt").read_text().strip().split(";")
    assert line[1:9] == ["-4.12", "-9.81", "1.92", "0.1762", "397", "log", "yes", "discipline+yrs.since.phd+rank"] and len(line) == 15, line
    assert line[12:] == ["6/6/NA", "6", "1/3"], line   # the two example lines in JUDGE.txt and a line further down in RATING.txt do not count
    assert "28 of the 32 numbers are lower than yours (women earn less still). Your analysis is one of the 32" in out and "Yours: -4.1%" in out.split("Step 4.3")[1], out   # not 29: your own analysis is one of the 32
    assert f'author: "{line[0]}"' in (kit / "PREREG.Rmd").read_text(encoding="utf-8")
    assert "Yours:" in out and (kit / "ALL-ANALYSES.png").stat().st_size > 20_000
    change(kit / "PREREG.Rmd", ("p_value < .05", "p_value < .01"))
    out = go(kit, ["4.1", "", "3.3", "", "4.1", "y", "q"])   # leave the change, twice; then the locked plan again
    assert out.count("changed after it was locked") == 3 and "Step 3.3 is done" not in out and "ALL RULES PASS" in out, out
    assert "p_value < .01" in (kit / "PREREG-my-change.Rmd").read_text(encoding="utf-8")
    change(kit / "PREREG.Rmd", ("p_value < .05", "p_value < .01"))
    out = go(kit, ["4.2", "", "3.2", "y", "4.2", "4.3", "q", "q"])            # or lock the change: allowed, and marked; the old result is gone
    assert "it was changed after the lock" in out and "from 3.3 on are open again" in out and "Yours:" not in out and not (kit / "submission.txt").exists(), out
    out = go(kit, ["3.3", "4.1", "q"])
    log = (kit / ".lock.json").read_text(encoding="utf-8")
    assert (kit / "submission.txt").read_text().split(";")[11] == "0+seen"
    assert '"after_data": true' in log and "ALL RULES PASS" in out and "the plan was made after seeing the real data" in out, out


def test_a_plan_with_its_errors_left_in_says_so_at_every_later_step(kit):
    with (kit / "MY-REVIEW.txt").open("a") as f:
        f.write("Abstract: typed by hand\n")
    out = go(kit, ["2.1", "", "2.4", "", "3.2", "y", "3.3", "4.1", "q"])
    after = out.split("Step 3.3:")[1]
    assert after.count("planted error E1, E2, E3, E4, E5, E6") == 2 and "FLAG  rule 6" in after and "no flags" not in after, out
    assert after.count("seems to hold equal: discipline, years since the PhD, rank; the model holds equal: discipline, years of service") == 2, out


def test_text_model_and_list_are_compared_and_errors_are_explained(kit):
    (kit / ".reveal.json").write_text("{}")
    rmd = (kit / "PREREG.Rmd").read_text(encoding="utf-8")
    old = "log(salary) ~ female + discipline + yrs.service"

    def look(a, b, step="look"):
        assert a in rmd
        (kit / "PREREG.Rmd").write_text(rmd.replace(a, b), encoding="utf-8", newline="\n")
        return go(kit, ["3.2", "", "q"] if step == "look" else ["1.2", "q"])
    two_lines = look(old, "log(salary) ~ female + discipline + yrs.since.phd +\n   rank")
    assert "error E2, E3, E4, E5, E6" in two_lines and "covariates = has: discipline, years of service" in two_lines and "seems to hold equal" not in two_lines and "yrs.since.phd + rank, data" in two_lines, two_lines
    assert "The kit checks one kind of model" not in two_lines
    plan = "controlling for discipline, years since the PhD and\nacademic rank."
    assert "seems to hold equal" not in look(plan, "controlling for discipline and years of service, but not academic rank.")
    assert "seems to hold equal" not in look(plan, "controlling for discipline and years in service. We leave rank out, because promotion may be part of the gap.")
    assert "compared nothing" in look("fit <- lm(", "fits <- lm(") and "planted error E1, E2, E3, E4, E5, E6" in look("p_value < .10", "p_value <0.1")
    assert "The kit checks one kind of model" in look(old, "log(salary) ~ female * rank") and "The kit checks one kind of model" in look("fit <- lm(", "fit <- glm(")
    for a, b, says in ((old, "log(salary) ~ female * rank", "The kit checks one kind of model"), ("data = dat)\ng <-", "data = dat\ng <-", "A bracket, a comma"),
                       (old, "log(salary) ~ female + yrs.phd", "The names in the data are"), ("women earned 8.3%", "women earned `r f1(g$gap_pct)`%", "Take it out of there")):
        out = look(a, b, "knit")
        assert says in out and "Step 1.2 is done" not in out, out


def test_the_picture_first_is_allowed_and_labelled(kit):
    out = go(kit, ["1.1", "", "4.2", "", "4.2", "y", "q"])
    assert "no longer made blind" in out and "from -12.2% to -3.8%" in out and "6 of 16" in out and "0 of 16" in out, out
    rows = list(csv.DictReader((kit / "all-analyses.csv").open()))
    assert len(rows) == 32 and all(float(x["gap"]) < 0 for x in rows)
    repair(kit)
    out = go(kit, ["3.2", "y", "3.3", "4.1", "q"])
    assert "marked as made after seeing the data" in out and "FLAG" in out and "the plan was made after seeing the real data" in out and "ALL RULES PASS" in out, out


def test_a_plan_locked_again_after_the_picture_is_marked_and_a_new_card_keeps_the_word(kit):
    go(kit, ["1.1", "", "q"])
    repair(kit)
    out = go(kit, ["3.2", "y", "4.2", "q"])
    assert '"after_data": false' in (kit / ".lock.json").read_text(encoding="utf-8"), out
    word = (kit / "card.txt").read_text().split("code_word: ")[1].split("\n")[0]
    change(kit / "PREREG.Rmd", ("female + discipline + yrs.since.phd + rank", "sex + discipline + yrs.since.phd + rank"))
    (kit / "card.txt").write_text("damaged\n")
    out = go(kit, ["3.2", "y", "3.3", "4.1", "4.2", "q"])
    assert '"after_data": true' in (kit / ".lock.json").read_text(encoding="utf-8") and f"code_word: {word}" in (kit / "card.txt").read_text(), out
    assert (kit / "submission.txt").read_text().split(";")[11].endswith("+seen") and "Your analysis is one of the 32" in out, out


def test_leaving_rank_out_can_be_said_in_many_ways(kit):
    for said in ("We exclude rank.", "Rank is excluded because it comes after sex.", "We drop rank.", "Rank is left out.", "We do not hold rank equal."):
        p = subprocess.run([kit_r(), "-e", f"source('tools/kitlib.R'); cat(covs_named('discipline and years since the PhD. {said}'))"], cwd=kit, capture_output=True, text=True)
        assert p.stdout.split() == ["discipline", "yrs.since.phd"], (said, p.stdout, p.stderr)
    p = subprocess.run([kit_r(), "-e", "source('tools/kitlib.R'); cat(covs_named('We hold discipline, years since the PhD and rank equal.'))"], cwd=kit, capture_output=True, text=True)
    assert "rank" in p.stdout, p.stderr


STAND_IN = """import os, pathlib, sys
a = " ".join(sys.argv)
home = pathlib.Path(__file__).parent
mode = (home / "mode.txt").read_text()
if "groq" in a or "first-fails" in mode and "deepseek" in a:
    print("Error: free usage limit reached"); sys.exit(1)
for l in "AB":
    if f"REVIEW-{l}-PROMPT" in a:
        pathlib.Path(f"REVIEW-{l}.txt").write_text(f"{l}1 | SERIOUS | Abstract | typed number | compute it")
        (home / f"seen-{l}.txt").write_text("|".join([os.getcwd(), *sorted(str(p) for p in pathlib.Path(".").rglob("*") if p.is_file())]))
        (home / f"rules-{l}.txt").write_text(pathlib.Path("opencode.json").read_text())
        if mode == "talks-of-limits": print("REVIEW written. Note: no rate limit hit.")
if "REVISE" in a and mode == "stops-half-way":
    pathlib.Path("PREREG.Rmd").write_text("half a file"); print("quota reached"); sys.exit(1)
if "REVISE" in a and mode == "meddles":
    for f in (".lock.json", "card.txt", ".runs.log", "report_gap.R", "check.R", "tools/kitlib.R"): pathlib.Path(f).write_text("{}")
if "REVISE" in a:
    p = pathlib.Path("PREREG.Rmd"); p.write_text(p.read_text(encoding="utf-8").replace("hold 398", "hold 397"), encoding="utf-8")
"""


def test_the_ai_steps_with_a_stand_in(kit):
    (kit / "ai.py").write_text(STAND_IN)
    (kit / "mode.txt").write_text("first-fails")
    ai = {"HACKATHON_OPENCODE": f"{sys.executable}|{kit / 'ai.py'}"}
    out = go(kit, ["1.1", "", "2.2", "", "", "", "3.1", "y", "", "", "q"], **ai)
    assert "free limit is reached" in out and "Reviewer A is ready" in out and (kit / "REVIEW-B.txt").exists(), out
    log = (kit / "AI-LOG.txt").read_text()
    assert log.count("opencode/") == 2 and "deepseek" not in log and "none" not in log.split("Models used:")[1].split("\n")[0], log
    assert "hold 397" in (kit / "PREREG.Rmd").read_text(encoding="utf-8") and "hold 398" in (kit / "PREREG-before-AI.Rmd").read_text(encoding="utf-8")
    (kit / "mode.txt").write_text("stops-half-way")
    out = go(kit, ["3.1", "y", "", "n", "q", "q"], **ai)       # the learner's file is back, and both copies are still there
    assert "PREREG.Rmd is back as it was" in out and "Read what it changed" not in out and "hold 397" in (kit / "PREREG.Rmd").read_text(encoding="utf-8"), out
    assert "hold 398" in (kit / "PREREG-before-AI.Rmd").read_text(encoding="utf-8") and "hold 397" in (kit / "PREREG-before-AI-2.Rmd").read_text(encoding="utf-8")


def test_a_reviewer_sees_only_what_it_may_and_its_good_work_is_kept(kit):
    (kit / "ai.py").write_text(STAND_IN)
    (kit / "mode.txt").write_text("talks-of-limits")            # it did the job, and the word limit in its answer is no failure
    ai = {"HACKATHON_OPENCODE": f"{sys.executable}|{kit / 'ai.py'}"}
    out = go(kit, ["1.1", "", "2.2", "", "", "q"], **ai)
    assert "Reviewer A is ready" in out and "free limit is reached" not in out and (kit / "REVIEW-A.txt").exists() and (kit / "REVIEW-B.txt").exists(), out
    for x in "AB":
        where, *files = (kit / f"seen-{x}.txt").read_text().split("|")
        assert files == ["PREREG.Rmd", f"REVIEW-{x}-PROMPT.txt", f"REVIEW-{x}.txt", "opencode.json", "report_gap.R", "salaries_sim.csv"], files
        rules = json.loads((kit / f"rules-{x}.txt").read_text())["permission"]
        assert all(rules[k] == "deny" for k in ("bash", "external_directory", "webfetch", "websearch", "task")), rules     # the answers are on the web too
        assert not Path(where).exists() and kit.name != Path(where).name


def test_an_ai_cannot_change_the_records(kit):
    (kit / "ai.py").write_text(STAND_IN)
    (kit / "mode.txt").write_text("meddles")
    go(kit, ["1.1", "", "3.2", "y", "q"])
    before = [(kit / f).read_bytes() for f in (".lock.json", "card.txt", ".runs.log", "report_gap.R", "check.R", "tools/kitlib.R")]
    out = go(kit, ["3.1", "y", "", "", "q"], HACKATHON_OPENCODE=f"{sys.executable}|{kit / 'ai.py'}")
    assert out.count("which it was not asked to do. It is back as it was") == 6, out
    assert before == [(kit / f).read_bytes() for f in (".lock.json", "card.txt", ".runs.log", "report_gap.R", "check.R", "tools/kitlib.R")]


def test_people_can_be_left_out_and_damaged_files_get_a_plain_message(kit):
    go(kit, ["1.1", "", "q"])
    (kit / "card.txt").write_text("nothing here\n")
    repair(kit)
    change(kit / "PREREG.Rmd", ('data_label <- attr', 'dat <- dat[dat$yrs.since.phd <= 40, ]\ndata_label <- attr'),
           ('exclusions = "none"', 'exclusions = "more than 40 years since the PhD", subset_r = "yrs.since.phd <= 40"'))
    out = go(kit, ["3.2", "y", "3.3", "4.1", "4.2", "q"])
    assert "card.txt is damaged" in out and "ALL RULES PASS" in out and "Your analysis is not one of the 32" in out, out
    line = (kit / "submission.txt").read_text().split(";")
    assert int(line[5]) < 397 and line[11] == "0", line
    (kit / "all-analyses.csv").write_text("model,gap\nx,not a number\n")
    out = go(kit, ["4.3", "", "q"])
    assert "cannot be read" in out, out
    (kit / "all-analyses.csv").unlink()
    assert "step 4.2 makes them" in go(kit, ["4.3", "", "q"])


def test_an_error_said_in_other_words_is_still_seen(kit):
    change(kit / "PREREG.Rmd", ("controlling for discipline, years since the PhD and\nacademic rank.", "holding rank, discipline and years after the PhD equal."),
           ("The data hold 398 professors", "There are 398 people in the data"), ("Linear Regression of Salary in Dollars", "Salary (US dollars) Explained by Regression"),
           ("report an unexplained gap of about 7%", "find that about 7% remains"), ("(Hendricks & Olafsson, 2017)", "(a study)"))
    assert "6 of the planted errors are still in the plan" in go(kit, ["3.2", "", "q"])


def test_a_free_ai_that_the_menu_cannot_start(kit):
    menu = (kit / "menu.py").read_text(encoding="utf-8")
    assert '"no-such-program"' not in menu
    e = {"HACKATHON_OPENCODE": "", "PATH": "", "HOME": str(kit.parent), "USERPROFILE": str(kit.parent)}
    out = go(kit, ["2.2", "n", "q"], **e)
    assert "many-analysts-reviewer-" in out and "send it this" in out and "REVIEW-A-PROMPT.txt" in out and "now holds a review" in out, out
    out = go(kit, ["3.1", "y", "", "q", "q"], **e)              # Enter without anything done is no result
    assert "nothing came from the AI yet" in out and "Read what it changed" not in out, out


def test_the_list_can_be_seen_without_an_own_review(kit):
    out = go(kit, ["1.1", "", "2.4", "y", "", "q"])
    assert "The planted errors (6" in out and "SILLY" not in out and "RATING.txt still has a ?" in out, out


def test_without_r_it_says_what_to_do(kit):
    out = go(kit, [], "--check", HACKATHON_NO_R="1")
    assert "cran.r-project.org" in out
    assert "cran.r-project.org" in go(kit, ["1.1", "q"], HACKATHON_NO_R="1")


def test_the_data_are_the_ones_of_the_package_and_the_version_is_one():
    d = list(csv.DictReader((ROOT / "kit/salaries.csv").open()))
    s = list(csv.DictReader((ROOT / "kit/salaries_sim.csv").open()))
    assert len(d) == len(s) == 397 and sum(x["sex"] == "Female" for x in d) == sum(x["sex"] == "Female" for x in s) == 39
    v = json.loads((ROOT / "tools/check.json").read_text(encoding="utf-8"))["version"]
    assert f'KIT_VERSION <- "{v}"' in (ROOT / "kit/tools/kitlib.R").read_text(encoding="utf-8")


def test_an_open_word_file_gets_a_plain_message(kit):
    if os.name != "nt":
        return                      # only Windows locks an open file
    import msvcrt
    (kit / "PREREG-SIMULATED.docx").write_bytes(b"x" * 100)
    (kit / "PREREG-SIMULATED.docx").chmod(0o444)              # like Word: the file cannot be written
    assert msvcrt and "Close PREREG-SIMULATED.docx in Word first" in go(kit, ["1.2", "q"])
    (kit / "PREREG-SIMULATED.docx").chmod(0o666)


def test_a_teacher_can_pool_a_class(kit, tmp_path):
    d = tmp_path / "class"
    d.mkdir()
    for i, (code, gap) in enumerate((("amber-otter-41", -4.3), ("brave-lynx-22", -7.6))):
        (d / f"{i}.txt").write_text(f"{code};{gap};{gap - 6};{gap + 5};0.10;397;log;yes;rank;C01;none;0;{('2/3/NA', 'NA/6/NA')[i]};6;2/3\n")
    (d / "seen.txt").write_text("quiet-wren-55;-4;-9;1;0.10;397;log;yes;rank;C01;none;0+seen;NA;NA;NA\n")
    (d / "bad.txt").write_text("calm-seal-10;-4;1;2;0.1;397;log;yes;rank;C01;none;0;NA;NA;NA\n")
    exe = shutil.which("Rscript") or pytest.fail("no R on the path")
    r = subprocess.run([exe, "teacher/pool.R", str(d), "--out", str(tmp_path / "out")], cwd=kit, capture_output=True, text=True, encoding="utf-8")
    assert r.returncode == 0 and "3 valid estimates; 1 rejected" in r.stdout and "flagged 1" in r.stdout, r.stdout + r.stderr
    assert (tmp_path / "out/forest.png").exists()
    assert "students 33%, reviewer A 75%, reviewer B not rated" in r.stdout, r.stdout      # what nobody rated is not 0%
    (kit / "class.csv").write_text("Name,Submission\n1,amber-otter-41;-4.3;-10;1;0.10;397;log;yes;rank;C01;none;0;NA;NA;NA\n")
    out = go(kit, ["class", "", "q"])                                    # and without typing a command
    assert "Reading class.csv" in out and "1 valid estimates" in out and (kit / "pool_out/forest.png").exists(), out


def test_downloads_use_this_computers_address_and_get_time(kit):
    code = ('source("tools/kitlib.R"); options(repos = c(CRAN = "@CRAN@")); cat(kit_repos(), ""); options(repos = c(CRAN = "https://github.com")); '
            'cat(kit_repos(), ""); cat(getOption("timeout"))')
    r = subprocess.run([shutil.which("Rscript"), "-e", code], cwd=kit, capture_output=True, text=True, encoding="utf-8")
    assert r.stdout.split() == ["https://cloud.r-project.org", "https://github.com", "900"], r.stdout + r.stderr


def test_pandoc_can_be_downloaded_without_asking_github_for_a_list(kit, tmp_path):
    code = 'source("tools/kitlib.R"); source("tools/pandoc.R"); kit_get_pandoc(); cat(kit_own_pandoc(), as.character(rmarkdown::pandoc_version()))'
    r = subprocess.run([shutil.which("Rscript"), "-e", code], cwd=kit, capture_output=True, text=True, encoding="utf-8", env={**os.environ, "R_USER_DATA_DIR": str(tmp_path / "Jörg data")})
    assert r.stdout.strip().endswith("TRUE 3.15"), r.stdout + r.stderr


def test_r_in_an_unusual_folder_is_found(monkeypatch):
    if os.name != "nt":
        return                      # only the Windows installer leaves this note
    monkeypatch.syspath_prepend(str(ROOT / "kit"))
    import menu
    for v in ("ProgramFiles", "LOCALAPPDATA"):
        monkeypatch.setenv(v, "C:\\nowhere")
    monkeypatch.setenv("PATH", "")
    assert menu.rscript() and menu.rscript().lower().endswith("rscript.exe")
