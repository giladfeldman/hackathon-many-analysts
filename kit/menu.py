"""The menu of this hackathon: pick a step, and it opens the files, runs the R script, or asks a free AI. No typing of commands.

    python kit/menu.py             the menu (the start file opens it)
    python kit/menu.py --do 1.2    one step, then stop
    python kit/menu.py --check     is R on this computer?

You can do every step without this menu too: open the files yourself, and run the R scripts with the Source button of RStudio.
"""
import datetime as dt
import glob
import importlib.util
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import time
from pathlib import Path

KIT = Path(__file__).resolve().parent
ROOT = KIT.parent
NOWIN = 0x08000000 if os.name == "nt" else 0
NAME, DONE = "many-analysts", KIT / ".menu.json"
STEPS = [
    ("Part 1: Read a plan that an AI wrote", [("1.1", "Write down your guess"), ("1.2", "Make the Word file of the plan, and read it")]),
    ("Part 2: Find what is wrong in it", [("2.1", "Hunt alone, without AI"), ("2.2", "Let two AI reviewers look"), ("2.3", "Judge the reviewers"),
                                          ("2.4", "See the planted errors")]),
    ("Part 3: Make the plan yours, lock it, open the real data", [("3.1", "Choose, and repair the plan"), ("3.2", "Lock the plan"), ("3.3", "Open the real data")]),
    ("Part 4: Your answer among 32 analyses", [("4.1", "Check your number"), ("4.2", "See all 32 analyses"), ("4.3", "What did you learn?")]),
]
TITLES = {k: t for _, ss in STEPS for k, t in ss}
SPENT = set()  # models that failed since the menu was opened: not offered again
ANSWERS = iter(Path(os.environ["HACKATHON_ANSWERS"]).read_text(encoding="utf-8").splitlines()) if os.environ.get("HACKATHON_ANSWERS") else None


def helper(f):
    try:
        spec = importlib.util.spec_from_file_location(Path(f).stem, ROOT / f)
        m = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(m)
        return m
    except Exception:
        return None


share, free = helper("share/share.py"), helper("free-ai/free_ai.py")


def load(f, default):
    try:
        return json.loads(Path(f).read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return default


RELEASE = load(ROOT / "start/release.json", {})
state = load(DONE, {"done": [], "tries": {}, "model": ""})


def save():
    DONE.write_text(json.dumps(state), encoding="utf-8")


def tell(event, step, error="none", **more):
    """One short message, only after a yes on the start page, only from the released zip."""
    if share and RELEASE:
        share.event(ROOT, event=event, hackathon=NAME, version=RELEASE["version"], step=step, error=error, run="again" if "1.1" in state["done"] else "first",
                    attempt=share.bucket_attempt(state["tries"].get(step, 1)), **more)


class Back(Exception):
    """The learner typed q inside a step: back to the menu, the step stays open."""


def ask(q, default="", in_menu=False):
    a = answer(q, default)
    if a.lower() == "q" and not in_menu:
        raise Back
    return a


def answer(q, default):
    if ANSWERS is not None:
        a = next(ANSWERS, "q")
        print(f"{q} {a}")
        return a.strip() or default
    try:
        return input(q + " ").strip() or default
    except (EOFError, KeyboardInterrupt):
        return "q"


def text(f):
    p = KIT / f
    return p.read_text(encoding="utf-8", errors="replace") if p.is_file() else ""


def below(f):
    """What the learner wrote under the line 'Write below this line', without empty lines and without the examples of the kit."""
    s = text(f)
    examples = ("the sentence and the code say different things", "the simulated result is meant to mean nothing", "says X, but the code does Y")
    lines = s.split("Write below this line.")[-1].splitlines()
    return [x for x in lines if x.strip() and not x.lstrip().startswith("#") and not any(e in x for e in examples)]


def keep_copy(f, name):
    """Saves a copy that never replaces an earlier one: name.Rmd, name-2.Rmd, name-3.Rmd ..."""
    n, p = 1, KIT / name
    while p.exists():
        if p.read_bytes() == (KIT / f).read_bytes():
            return p.name
        n += 1
        p = KIT / f"{Path(name).stem}-{n}{Path(name).suffix}"
    shutil.copy(KIT / f, p)
    return p.name


def show(*files):
    """Texts open in a simple editor, everything else in its usual program."""
    for f in files:
        p = KIT / f
        if not p.exists():
            continue
        if os.environ.get("HACKATHON_NO_BROWSER"):
            print(f"  (would open {f})")
            continue
        try:
            plain = p.suffix in (".txt", ".Rmd", ".R")
            if os.name == "nt":
                subprocess.Popen(["notepad.exe", str(p)]) if plain else os.startfile(p)
            elif sys.platform == "darwin":
                subprocess.Popen(["open", *(["-t"] if plain else []), str(p)])
            else:
                subprocess.Popen(["xdg-open", str(p)], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            print(f"  Opened {f}.")
        except OSError:
            print(f"  Open {f} yourself. It is in {KIT}")


# ---- R ------------------------------------------------------------------------------------------------------------
def rscript():
    exe = "Rscript.exe" if os.name == "nt" else "Rscript"
    if os.environ.get("HACKATHON_NO_R"):
        return None
    places = [os.path.join(os.environ.get(v, ""), "R", "R-*", "bin", exe) for v in ("ProgramFiles", "LOCALAPPDATA")] if os.name == "nt" else []
    places += [os.path.join(os.environ.get("LOCALAPPDATA", ""), "Programs", "R", "R-*", "bin", exe)] if os.name == "nt" else [
        "/Library/Frameworks/R.framework/Resources/bin/Rscript", "/opt/homebrew/bin/Rscript", "/usr/local/bin/Rscript"]
    if os.name == "nt":                                    # R in a folder of the person's own choice: its installer leaves a note
        import winreg
        for root in (winreg.HKEY_CURRENT_USER, winreg.HKEY_LOCAL_MACHINE):
            try:
                with winreg.OpenKey(root, r"Software\R-core\R") as k:
                    places.append(glob.escape(os.path.join(winreg.QueryValueEx(k, "InstallPath")[0], "bin", exe)))
            except OSError:
                pass
    version = lambda p: [int(n) for n in re.findall(r"\d+", p.split("R-")[-1])[:3]]  # noqa: E731
    found = sorted((p for g in places for p in glob.glob(g)), key=version)
    return shutil.which("Rscript") or (found[-1] if found else None)


def r(script, *args, quiet=False, silent=False):
    """Runs one of the kit's R scripts. Returns True when it worked."""
    exe = rscript()
    if not exe:
        if not silent:
            no_r()
        return False
    p = subprocess.run([exe, script, *args], cwd=KIT, stdin=subprocess.DEVNULL, capture_output=True, text=True, encoding="utf-8", errors="replace", creationflags=NOWIN,
                       env={**os.environ, "LANGUAGE": "en"}, timeout=1800)
    out = (p.stdout + ("" if p.returncode == 0 else p.stderr)).strip()
    if (not quiet or p.returncode) and not silent:
        print("\n".join("  " + x for x in out.splitlines() if x.strip()))
    return p.returncode == 0


def no_r():
    print("  R is not on this computer yet. It is free: open https://cran.r-project.org, choose your system, install it with the\n"
          "  suggested settings, and start this file again. Can you not install it? Read LEARN.docx: answers/ shows every result.")


def code_word():
    m = re.search(r"^code_word: *(\S.*)$", text("card.txt"), re.M)
    return m.group(1).strip() if m else ""


def prepared():
    if (KIT / "card.txt").exists():
        if code_word():
            return True
        print("  card.txt is damaged: it has no line with your code word. You get a new card; the old file is kept as " + keep_copy("card.txt", "card-damaged.txt") + ".")
        (KIT / "card.txt").unlink()
    print("  Preparing (the first time this can take a few minutes: it may install two R packages)...")
    if r("start.R"):
        return True
    tell("setup_failed", "1.1", "missing_tool")
    (KIT / "card.txt").unlink(missing_ok=True)
    return False


def closed(name):
    """The Word file is locked while Word shows it: say so instead of failing with a technical message."""
    doc = KIT / name
    try:
        with doc.open("ab") if doc.exists() else open(os.devnull):
            return True
    except OSError:
        print(f"  Close {doc.name} in Word first, then choose this step again.")
        return False


def knit(real=False):
    if not closed(f"PREREG-{'REAL' if real else 'SIMULATED'}.docx"):
        return None
    print("  Making the Word file (up to a minute)...")
    return r("knit.R")


# ---- a free AI ----------------------------------------------------------------------------------------------------
def opencode():
    """The program itself. On Windows the installer puts a .cmd file in front of it, which spoils longer requests."""
    if os.environ.get("HACKATHON_OPENCODE"):
        return os.environ["HACKATHON_OPENCODE"].split("|")
    f = shutil.which("opencode")
    if f and os.name == "nt" and not f.lower().endswith(".exe"):
        near = [p for g in ("node_modules/@opencode/cli/bin/opencode.exe", "node_modules/opencode-ai/bin/opencode.exe", "node_modules/opencode-*/bin/opencode.exe") for p in Path(f).parent.glob(g)]
        f = str(near[0]) if near else f
    own = Path.home() / ".opencode/bin" / ("opencode.exe" if os.name == "nt" else "opencode")
    return [f] if f else [str(own)] if own.is_file() else None


REVIEWER_MAY_READ = ("PREREG.Rmd", "report_gap.R", "salaries_sim.csv")
REVIEWER_RULES = {"$schema": "https://opencode.ai/config.json", "share": "disabled", "autoupdate": False,
                  "permission": {"edit": "allow", "bash": "deny", "external_directory": "deny", "webfetch": "deny", "websearch": "deny", "task": "deny"}}     # no web: this page is public, with its answers


def reviewers_folder(letter):
    """A reviewer works in a folder of its own: the answers, the real data and your own list are not in it, and it may not leave it."""
    d = Path(tempfile.mkdtemp(prefix="many-analysts-reviewer-")).resolve()      # on a Mac the temporary folder is reached through a link
    for f in (*REVIEWER_MAY_READ, f"REVIEW-{letter}-PROMPT.txt"):
        shutil.copy(KIT / f, d / f)
    (d / "opencode.json").write_text(json.dumps(REVIEWER_RULES), encoding="utf-8")
    return d


def bring_back(folder, made):
    for f in made:
        if (folder / f).is_file():
            shutil.copy(folder / f, KIT / f)
    shutil.rmtree(folder, ignore_errors=True)


RECORDS = ("card.txt", ".lock.json", ".PREREG-locked.Rmd", "salaries.csv", "salaries_sim.csv", ".planted-key.sealed", ".reveal.json", ".runs.log",
           "report_gap.R", "start.R", "lock.R", "check.R", "reveal.R", "all_analyses.R", "knit.R", "tools/home.R", "tools/kitlib.R", "menu.py", "opencode.json")   # no step of the menu asks an AI to change these


GROWS = (".runs.log",)                                                          # the kit adds lines to it; nobody takes lines away
TABLES = ("salaries.csv", "salaries_sim.csv", ".planted-key.sealed")


def put_records_back(before):
    for f, old in before.items():
        now = (KIT / f).read_bytes() if (KIT / f).exists() else None
        if now == old or f in GROWS and (now or b"").startswith(old or b""):
            continue
        (KIT / f).unlink(missing_ok=True) if old is None else (KIT / f).write_bytes(old)
        print(f"  The AI changed {f}, which it was not asked to do. It is back as it was.")


def send(prompt, model, seconds, folder=KIT):
    """'' when the AI finished, else the kind of problem; 'ai_limit?' when it finished but speaks of a limit: then the file decides."""
    try:
        p = subprocess.run([*opencode(), "run", "-m", model, prompt], cwd=folder, env={**os.environ, "PWD": str(folder)}, stdin=subprocess.DEVNULL, capture_output=True, text=True,
                           encoding="utf-8", errors="replace", timeout=seconds, creationflags=NOWIN)
    except subprocess.TimeoutExpired:
        return "ai_silent"
    except OSError:
        return "missing_tool"
    out = p.stdout + p.stderr
    if p.returncode:
        return "ai_limit" if re.search(r"limit|quota|429", out, re.I) else "other"
    return "ai_limit?" if re.search(r"usage limit|rate limit|quota|too many requests|\b429\b", out, re.I) and len(out) < 1500 else ""


def snapshot(files):
    return {f: (KIT / f).read_bytes() if (KIT / f).exists() else None for f in files}


def changed(before):
    return all((KIT / f).exists() and (KIT / f).read_bytes() not in (old, b"") and text(f).strip() for f, old in before.items())


def log_model(name):
    log = text("AI-LOG.txt")
    old = re.search(r"^Models used: *(.*)$", log, re.M)
    names = [n for n in (old.group(1).split(", ") if old else []) if n and n != "none"]
    if not old:
        log = "Models used: none\n" + log
    if name not in names:
        (KIT / "AI-LOG.txt").write_text(re.sub(r"^Models used:.*$", lambda _: "Models used: " + ", ".join([*names, name.replace(",", " ")]), log, count=1, flags=re.M), encoding="utf-8")


def ai(step, prompt, made, seconds=300, avoid=(), reviewer=""):
    """Sends one request, checks that the file is there, and offers another free model when it is not. Returns the model or ''."""
    if not free or not opencode():
        folder = reviewers_folder(reviewer) if reviewer else KIT
        print("  This menu found no OpenCode program, so it cannot send the request for you. Do you have the OpenCode app, or another free AI that\n"
              f"  can read and write files? Open the folder {folder} in it and send it this:\n\n      {prompt}\n")
        before, tables = snapshot(made), snapshot(TABLES)
        answer = ask("  [Enter] when it has finished, [n] without the AI:").lower()
        if reviewer:
            bring_back(folder, made)
        put_records_back(tables)
        if answer == "n":
            return ""
        if not changed(before):
            print(f"  {' and '.join(made)} in the folder kit is not there, is empty, or is the same as before. So nothing came from the AI yet.")
            return ""
        name = ask("  Which AI was it? Write its name, such as the one on its screen:", "an AI that the learner did not name")
        log_model(name)
        return name
    have, tried = free.connected(), set(avoid) | SPENT
    model = state["model"] if state["model"] and state["model"] not in tried else "/".join(free.next_model(next(iter(tried), ""), have=have, tried=tried) or ())
    while model:
        a = ask(f"  Send this to {model}? It takes 1 to 5 minutes. [Enter] yes, [m] another model, [n] without the AI:")
        if a.lower() == "n":
            return ""
        if a.lower() != "m":
            before, records = snapshot(made), snapshot(RECORDS)
            print("  Working. You can read on in the meantime...")
            t, folder = time.time(), reviewers_folder(reviewer) if reviewer else KIT
            why = send(prompt, model, seconds, folder)
            if reviewer:
                bring_back(folder, made)
            put_records_back(records)
            if why in ("", "ai_limit?") and changed(before):
                state["model"] = model
                log_model(model)
                return model
            for f, old in before.items():        # a half-written file is not a result: back to what was there
                if old is not None:
                    if (KIT / f).exists() and (KIT / f).read_bytes() != old:
                        print(f"  {f} is back as it was. What the AI left behind is {keep_copy(f, Path(f).stem + '-unfinished' + Path(f).suffix)}.")
                    (KIT / f).write_bytes(old)
                else:
                    (KIT / f).unlink(missing_ok=True)
            why = why.rstrip("?") or "check_failed"
            print("  " + {"ai_limit": "This model's free limit is reached for now.", "ai_silent": "No answer after 5 minutes.",
                          "check_failed": "The AI answered, but did not make the file it was asked for."}.get(why, "That did not work."))
            SPENT.add(model)
            tell("step_failed", step, why, model=model.split("/", 1)[-1], minutes=share.bucket_minutes((time.time() - t) / 60) if share else "unknown")
            if why == "missing_tool":
                print("  OpenCode did not start. Restart the computer, or get it again at https://opencode.ai. Go on without the AI for now.")
                return ""
        tried.add(model)
        n = free.next_model(model, have=have, tried=tried)
        model = "/".join(n) if n else ""
    print("  Every free model on this computer has been tried. Go on without the AI, or try again in an hour. Never enter a bank card.")
    return ""


# ---- the steps: each returns True when done ---------------------------------------------------------------------------
def later(why):
    """Not done, but nothing went wrong: the learner decides."""
    print(f"  {why}\n  The step stays open in the menu. You can go on, and come back to it.")


def my_guess():
    """The learner's own words after the first question, when they hold a number."""
    m = re.search(r"than the men\?(.*?)(?=How sure am I|\n\s*\n|\Z)", text("MY-NOTES.txt").replace("\r", ""), re.S)
    words = " ".join(m.group(1).replace("_", " ").split()) if m else ""
    return words if re.search(r"\d", words) or re.search(r"\b(same|equal|nothing|zero|no difference)\b", words, re.I) else ""


def s11():
    if not prepared():
        return False
    show("MY-NOTES.txt")
    print("  Write your guess under BEFORE ANY RESULT and save. 397 professors, 39 of them women, one US college, 2008-09.")
    ask("  Press Enter when your guess is saved:")
    if not my_guess():
        return later("There is no number after the first question in MY-NOTES.txt yet. Write it before step 3.3: afterwards it is no longer a guess.")
    return True


def s12():
    if not prepared():
        return False
    ok = knit()
    if not ok:
        return ok
    show("PREREG-SIMULATED.docx", "PREREG.Rmd")
    print("  Read the Word file, then find the same sentences in PREREG.Rmd: that file holds the text and the code.\n"
          "  The numbers mean nothing yet: they come from shuffled data. We planted errors, in the text and in the code.")
    return True


def s21():
    show("MY-REVIEW.txt", "PREREG.Rmd", "PREREG-SIMULATED.docx")
    print("  Ten minutes, no AI. Compare the plan with the code, the numbers with the data, the sources with a search.")
    ask("  Press Enter when your list is saved:")
    if not below("MY-REVIEW.txt"):
        return later("MY-REVIEW.txt is still empty below the line. Without one problem of your own you cannot compare yourself with the AI.")
    print(f"  You wrote {len(below("MY-REVIEW.txt"))} line(s).")
    return True


def s22():
    if not prepared():
        return False
    first = ai("2.2", "Read REVIEW-A-PROMPT.txt and do exactly what it says.", ["REVIEW-A.txt"], reviewer="A")
    if first:
        print("  Reviewer A is ready. Now a second one, from another company if possible, so that you get two opinions.")
        second = ai("2.2", "Read REVIEW-B-PROMPT.txt and do exactly what it says.", ["REVIEW-B.txt"], avoid=(first,), reviewer="B")
        state["model"] = first
        show("REVIEW-A.txt", *(["REVIEW-B.txt"] if second else []))
        return True
    example = ROOT / "answers/example-review.txt"
    if text("REVIEW-A.txt").strip():
        print("  REVIEW-A.txt is there already, from an earlier try. Judge that one. Do you want the finished review of the kit instead? Delete REVIEW-A.txt and choose this step again.")
        show("REVIEW-A.txt")
    elif example.is_file():
        shutil.copy(example, KIT / "REVIEW-A.txt")
        print("  Without the AI: REVIEW-A.txt now holds a review that a free AI wrote earlier about this same plan. Judge that one.")
        show("REVIEW-A.txt")
        print("  There is no reviewer B on this route: write none for B in step 2.4.")
    tell("step_no_ai", "2.2")
    return True


def s23():
    show("JUDGE.txt", "REVIEW-A.txt", "REVIEW-B.txt")
    print("  For every point of the reviewers: accept or reject, and why. AI reviewers find real problems, and they also raise false alarms.")
    ask("  Press Enter when your verdicts are saved:")
    n = len({m.group(1).upper() for x in below("JUDGE.txt") if (m := re.match(r"\s*(?:\d{1,3}[.)])?\W*([AB]\d+)\W*\|\W*(?:accept|reject)", x, re.I))})
    if not n:
        return later("JUDGE.txt has no verdict below the line yet, such as: A1 | accept | why.")
    points = sum(len(re.findall(rf"^\W*{x}\d+\W*\|", text(f"REVIEW-{x}.txt"), re.M)) for x in "AB")
    print(f"  You judged {n} of {points} points.")
    return True


def s24():
    if not prepared():
        return False
    args = []
    if not below("MY-REVIEW.txt"):
        print("  MY-REVIEW.txt is still empty. If you see the list now, you cannot find out what you would have caught yourself.")
        if ask("  Show it anyway? [y] yes, [Enter] no:").lower() != "y":
            return None
        args = ["--now"]
    if not r("reveal.R", *args):
        return False
    show("RATING.txt")
    print("  Fill in RATING.txt: who caught what? Write yes, partly or no instead of every ?, and none for B if you had one reviewer.")
    ask("  Press Enter when it is saved:")
    if re.search(r"^E\d.*:\s*\?", text("RATING.txt"), re.M):
        return later("RATING.txt still has a ? in it. What is not rated is left out of your result line; it does not count as missed.")
    return True


def s31():
    show("MY-CHOICES.txt", "PREREG.Rmd")
    print("  First your choices: write them in MY-CHOICES.txt and save. Then PREREG.Rmd: repair the errors, and make text and code follow your choices.")
    if ask("  Shall a free AI change PREREG.Rmd for you, from your choices and verdicts? [y] yes, [Enter] I do it myself:").lower() == "y":
        kept = keep_copy("PREREG.Rmd", "PREREG-before-AI.Rmd")
        if ai("3.1", "Read REVISE-PROMPT.txt and do exactly what it says.", ["PREREG.Rmd"]):
            print(f"  Read what it changed. Your version from before is {kept}.")
            show("PREREG.Rmd")
    ask("  Press Enter when PREREG.Rmd is saved the way you want it:")
    ok = knit()
    if not ok:
        return ok
    show("PREREG-SIMULATED.docx")
    return True


def s32():
    if not prepared():
        return False
    s = text("PREREG.Rmd")
    if (KIT / ".lock.json").exists() and r("lock.R", "--status", quiet=True, silent=True):
        print("  This plan is locked already, and nothing in it has changed since. Go on with step 3.3.")
        return True
    plan = re.search(r"^## Analysis Plan[ \t]*\n(.*?)(?=\n```|\n#|\Z)", s, re.M | re.S)
    print("  What your text says:\n" + "\n".join("    " + x for x in (plan.group(1).strip().splitlines() if plan else ["(no paragraph with the heading Analysis Plan)"])))
    print("  What your code does:")
    r("lock.R", "--look")
    print("  Do the text and the code say the same? A program can only compare words. You are the judge.")
    print("  After the lock only the data line changes. That is what makes it a plan, and not a story told afterwards.")
    if ask("  Lock this plan now? [y] yes, [Enter] not yet:").lower() != "y":
        return None
    if 'load_salaries("real")' in s:
        s = s.replace('load_salaries("real")', 'load_salaries("simulated")')
        print('  A plan is locked with the shuffled data, so the word "real" became "simulated" again. Step 3.3 changes it back.')
    code = code_word()
    line = f"Approved by {code}, {dt.date.today().isoformat()}"
    s = re.sub(r"^Approved by .*$", line, s, flags=re.M) if re.search(r"^Approved by ", s, re.M) else s.rstrip() + "\n\n" + line + "\n"
    s = s.replace('author: "Your code word"', f'author: "{code}"')
    (KIT / "PREREG.Rmd").write_text(s, encoding="utf-8", newline="\n")
    again = (KIT / ".lock.json").exists()
    ok = knit() and r("lock.R")
    if ok and again:                     # results of the plan before this one no longer count
        state["done"] = [x for x in state["done"] if x < "3.3"]
        print("  Your plan is a new one now, so the steps from 3.3 on are open again.")
    return ok


def lock_holds():
    """The plan is locked and unchanged. If it was changed, the learner chooses: the locked plan again, or a new lock."""
    if not (KIT / ".lock.json").exists():
        print("  The plan is not locked yet: that is step 3.2. To look at the real data without a plan, choose step 4.2.")
        return False
    if not rscript() or r("lock.R", "--status", quiet=True):
        return True
    print("  Your change is fine if you want it: lock the plan again in step 3.2. It is then marked as changed, with the time.")
    if (KIT / ".PREREG-locked.Rmd").exists() and ask("  Or go back to the plan as you locked it? [y] yes, [Enter] no:").lower() == "y":
        now, kept = text("PREREG.Rmd"), keep_copy("PREREG.Rmd", "PREREG-my-change.Rmd")
        old = text(".PREREG-locked.Rmd")
        (KIT / "PREREG.Rmd").write_text(old.replace('load_salaries("simulated")', 'load_salaries("real")') if 'load_salaries("real")' in now else old, encoding="utf-8", newline="\n")
        print(f"  Done. Your changed version is kept as {kept}.")
        return True
    return False


def s33():
    if not lock_holds():
        return None
    s = text("PREREG.Rmd")
    if 'load_salaries("simulated")' in s:
        (KIT / "PREREG.Rmd").write_text(s.replace('load_salaries("simulated")', 'load_salaries("real")'), encoding="utf-8", newline="\n")
        print('  Changed one word in PREREG.Rmd: "simulated" became "real". Nothing else.')
    ok = knit(real=True)
    if not ok:
        return ok
    show("PREREG-SIMULATED.docx", "PREREG-REAL.docx")
    r("lock.R", "--look")
    print("  Look at both Word files side by side: the same sentences, now with the real numbers. Does it match your guess?")
    return True


def s41():
    if not lock_holds():
        return None
    if not closed("PREREG-REAL.docx"):
        return None
    show("MY-NOTES.txt")
    print("  While this runs, write in MY-NOTES.txt, under BEFORE THE PICTURE: if you had made the other choice about rank, how would your number change?")
    print("  Making your result twice and computing it again another way (up to two minutes)...")
    return r("check.R")


def s42():
    args = []
    if not r("lock.R", "--status", quiet=True, silent=True) and rscript():
        print("  Your plan is not locked, or it was changed after the lock. This picture shows the real results; a plan you make afterwards is no longer made blind.")
        if ask("  Show it now? [y] yes, [Enter] no:").lower() != "y":
            return None
        args = ["--now"]
    if not r("all_analyses.R", *args):
        return False
    show("ALL-ANALYSES.png")
    return True


def s43():
    me, gaps = load(KIT / "result.json", {}), []
    try:
        rows = [x.split(",") for x in text("all-analyses.csv").replace('"', "").splitlines()]
        gaps = [float(x[rows[0].index("gap")]) for x in rows[1:]]
    except (ValueError, IndexError):
        print("  all-analyses.csv cannot be read. Choose step 4.2 to make it again.")
    if not text("all-analyses.csv"):
        print("  The numbers of the 32 analyses are not here yet, so the menu cannot fill them in: step 4.2 makes them.")
    if gaps:                             # the computer copies the numbers, the learner writes the thoughts
        line = f"The {len(gaps)} analyses went from {min(gaps):.1f}% to {max(gaps):.1f}%."
        if all(isinstance(me.get(k), (int, float)) for k in ("gap_pct", "ci_low", "ci_high")) and r("lock.R", "--status", quiet=True, silent=True):      # else it belongs to another version of the plan
            line += f" Yours: {me['gap_pct']:.1f}% [{me['ci_low']:.1f}, {me['ci_high']:.1f}]."
        print(f"  {line}")
        notes = text("MY-NOTES.txt")
        notes = re.sub(r"The 32 analyses went from .*", lambda _: line, notes, count=1)
        if my_guess():
            notes = notes.replace("My guess was ____ percent.", f"My guess was: {my_guess()}.")
        (KIT / "MY-NOTES.txt").write_text(notes, encoding="utf-8")
    show("MY-NOTES.txt")
    print("  Write the lines under AT THE END. Then do tasks/after.docx and compare with answers/tasks-key.docx.")
    ask("  Press Enter when your notes are saved:")
    end = text("MY-NOTES.txt").replace("\r", "").split("AT THE END")[-1]
    asked = ["The choice that moved the number most:", "One thing the AI got wrong or missed, and what I opened to find out:", "What I will do differently in my next analysis:"]
    parts = re.split("|".join(re.escape(q) for q in asked), end)[1:]
    n = sum(len(re.findall(r"\w+", x)) > 0 for x in parts) if parts else len(asked) * bool(end.strip())
    if not n:
        return later("The lines under AT THE END in MY-NOTES.txt are still empty.")
    print(f"  You answered {n} of {len(asked)} questions.")
    return True


def class_picture():
    """For teachers: one dot per learner, from a table with the lines of step 4.1."""
    print("\n  The picture of your class. Save the shared table as a CSV file in the folder kit. It needs a column with the name Submission.")
    if ask("  [Enter] when it is there, [q] back:") is not None and r("teacher/pool.R"):
        show("pool_out/forest.png")
        print("  Everything is in kit/pool_out: forest.png is the picture, summary.txt the numbers in words.")


def do(step):
    print(f"\nStep {step}: {TITLES[step]}")
    state["tries"][step] = state["tries"].get(step, 0) + 1
    try:
        ok = globals()["s" + step.replace(".", "")]()
    except Back:
        print("  Back to the menu. This step stays open.")
        ok = None
    except subprocess.TimeoutExpired:
        print("  This took longer than half an hour and was stopped. Look at the internet connection, then choose the step again.")
        ok = False
    except OSError as e:
        print(f"  {type(e).__name__}: {e}\n  If the file is open in another program, close it. If it is missing, unpack the zip again. If this folder is read-only, move it to Documents. Then choose this step again.")
        ok = False
    if ok and step not in state["done"]:
        state["done"].append(step)
        if step == "3.3":
            tell("finish_line", step)
        if step == "4.3":
            tell("finished", step)
    elif ok is False and step in ("1.1", "1.2", "2.4", "3.2", "3.3", "4.1", "4.2"):   # None: the learner chose not to finish it
        tell("step_failed", step, ("check_failed" if step == "4.1" else "script_error") if rscript() else "missing_tool")
    save()
    return ok


def suggest(after=""):
    """The next step that is not done yet: after the one just done, else the first one."""
    order = list(TITLES)
    rest = order[order.index(after) + 1:] if after else []
    return next((k for k in [*rest, *order] if k not in state["done"]), "")


def menu():
    last = ""
    while True:
        print("\n" + "=" * 78 + "\n  MANY ANALYSTS: one table, one question, how many answers?      (all files: the folder 'kit')")
        for part, ss in STEPS:
            print(f"\n  {part}")
            for k, t in ss:
                print(f"   {'x' if k in state['done'] else ' '} {k}  {t}")
        todo = suggest(last)
        print("\n  x = done. You can stop after any part, skip steps, or go back. LEARN.docx explains each step.\n  Teachers: write class for one picture of a whole class.")
        a = ask(f"  Number of a step{f', [Enter] for {todo}' if todo else ''}, or q to stop:", todo or "q", in_menu=True)
        if a.lower() == "q":
            print("  Stopped. Double-click the start file to go on another time.")
            return 0
        if a.lower() == "class":
            try:
                class_picture()
            except Back:
                pass
            continue
        if a not in TITLES:
            print("  Write a number from the list, such as 1.1")
            continue
        ok = do(a)
        last = last if ok is False else a
        if ok:
            print(f"\n  Step {a} is done.")


def main(a):
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    if a[:1] == ["--check"]:
        if rscript():
            print(f"  R found. {'OpenCode found.' if opencode() else 'OpenCode not found: every step also works without the AI.'}")
            return 0
        no_r()
        return 1
    if a[:1] == ["--do"] and len(a) == 2 and a[1] in TITLES:
        return 0 if do(a[1]) else 1
    return menu()


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
