"""Writes verification/docs/test_results.md from the logs of `make results`.

Usage: collect_results.py <log folder>. The hashes are of the files with LF line ends, so a Windows
and a Linux checkout give the same value.
"""
import datetime
import hashlib
import re
import shutil
import sys
from pathlib import Path
from common import CONFIGS, TB_SRCS, rtl_files, run

LOGS = Path(sys.argv[1])
OUT = Path("verification/docs/test_results.md")


def read(name):
    p = LOGS / name
    return p.read_text(encoding="utf-8", errors="replace") if p.exists() else ""


def last(name, pattern):
    m = re.findall(pattern, read(name), re.M)
    return m[-1].strip() if m else "NO RESULT"


def version(cmd):
    out = run(cmd)[1].strip().splitlines()
    return next((l.strip() for l in out if re.search(r"\d+\.\d+", l)), "unknown")


rows = [("Rule check", "`make check`", last("rtl_check_run.log", r"^RESULT.*")),
        ("Lint, Verilator, PARA_INTG_EN = 0 / 1", "`make lint`",
         last("lint_verilator_run.log", r"^RESULT.*") + " / " + last("lint_verilator_intg.log", r"^RESULT.*")),
        ("Lint, slang, PARA_INTG_EN = 0 / 1", "`make lint`",
         last("lint_slang_run.log", r"^RESULT.*") + " / " + last("lint_slang_intg.log", r"^RESULT.*"))]
for sub, opt in (("", "SEED=1 N=400"), ("seed7/", "SEED=7 N=2000")):
    for c in CONFIGS:
        rows.append(("Simulation, " + c, "`make sim-%s %s`" % (c.replace("_", "-"), opt), last(sub + "sim_%s.log" % c, r"^TB PASS.*|^.*TB FAIL.*")))
rows += [("Parameter test (TEST-014)", "`make param`", last("param.log", r"^PARAM TEST.*")),
         ("Structure check (TEST-016 to TEST-018)", "`make struct`", last("struct.log", r"^STRUCTURE CHECK.*")),
         ("Mutation run (TEST-022)", "`make mutation`", last("mutation.log", r"^MUTATION RUN.*"))]
ok = all("NO RESULT" not in r[2] and "FAIL" not in r[2] for r in rows)

t = ["# Test results of m_apb_tlul_bridge", "",
     "Written by `make results` on %s; do not edit by hand. Overall: **%s**." % (datetime.date.today(), "PASS" if ok else "FAIL"), "",
     "Not run, because no tool or library was available: synthesis with a cell library, static timing analysis, a sign-off "
     "CDC or RDC tool, gate-level simulation and formal proof.", "",
     "| Check | Command | Result |", "|---|---|---|"]
t += ["| %s | %s | %s |" % r for r in rows]
t += ["", "## Tools", "", "| Tool | Version |", "|---|---|"]
t += ["| %s | %s |" % (n, version(c)) for n, c in (("Icarus Verilog", ["iverilog", "-V"]), ("Verilator", [shutil.which("verilator_bin") or "verilator", "--version"]),
                                                    ("slang", ["slang", "--version"]), ("Yosys", ["yosys", "-V"]))]
t += ["", "## Source files (SHA-256, LF line ends)", "", "| File | SHA-256 |", "|---|---|"]
t += ["| %s | %s |" % (p.as_posix(), hashlib.sha256(p.read_bytes().replace(b"\r\n", b"\n")).hexdigest())
      for p in rtl_files() + TB_SRCS]
for title, name, pat in (("Structure", "struct.log", r"^(?:PASS|FAIL) .*"), ("Coverage, base configuration", "sim_base.log", r"^  COV-.*|^---- coverage.*|^  error kinds.*"),
                         ("Assertions, base configuration", "sim_base.log", r"^\s*(?:APB|TL|CROSS|DEP)-\d+.*"),
                         ("Faulty copies", "mutation.log", r"^\S+ +\S.*(?:detected|passes|WRONG.*)$"), ("Parameter sets", "param.log", r"^(?:PASS|FAIL) .*")):
    t += ["", "## " + title, "", "~~~text"] + [l.rstrip() for l in re.findall(pat, read(name), re.M)] + ["~~~"]
OUT.write_text("\n".join(t) + "\n", encoding="utf-8", newline="\n")
print("wrote %s: %s" % (OUT.as_posix(), "PASS" if ok else "FAIL"))
sys.exit(not ok)
