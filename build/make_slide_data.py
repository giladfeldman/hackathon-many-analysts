"""Makes slides/estimates.json from the kit's own 32 analyses, or checks that it still agrees with them. Needs R.

    python build/make_slide_data.py [--check]
"""
import csv
import json
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
rscript = shutil.which("Rscript") or sys.exit("no R on the path")
with tempfile.TemporaryDirectory() as t:
    k = Path(t) / "kit"
    shutil.copytree(ROOT / "kit", k)
    (k / "result.json").unlink(missing_ok=True)
    subprocess.run([rscript, "all_analyses.R", "--now"], cwd=k, check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    rows = list(csv.DictReader((k / "all-analyses.csv").open()))
points = [[i, float(r["gap"]), float(r["low"]), float(r["high"])] for i, r in enumerate(rows, 1)]
out = "[\n" + ",\n".join(json.dumps({"name": n, "points": p}) for n, p in (("Rank left out", points[:16]), ("Same rank compared", points[16:]))) + "\n]\n"
f = ROOT / "slides/estimates.json"
if "--check" in sys.argv:
    if json.loads(f.read_text()) != json.loads(out):
        sys.exit("slides/estimates.json does not agree with kit/all_analyses.R")
    print("the slide shows the kit's own 32 analyses")
else:
    f.write_text(out, encoding="utf-8", newline="\n")
