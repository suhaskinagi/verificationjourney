#!/usr/bin/env python3
"""
run.py - compile and run the FIFO UVM testbench with the Vivado simulator (xsim).

Before running, put Vivado's tools on your PATH:
  Windows : open "Vivado <version> Tcl Shell"  (or run  <Vivado>\\settings64.bat)
  Linux   : source <Vivado>/settings64.sh

Examples (run from the project root folder):
  python scripts/run.py                          # smoke_test on the correct design
  python scripts/run.py --test random_test
  python scripts/run.py --test fill_drain_test --bug 2
  python scripts/run.py --test random_test --gui # open waveforms in the xsim GUI
  python scripts/run.py --mutation               # Installment 6: bug-catch table
"""
import argparse
import os
import random
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
BUILD = ROOT / "build"
RESULTS = ROOT / "results"

SOURCES = [
    "rtl/stream_fifo.sv",
    "tb/fifo_if.sv",
    "tb/fifo_sva.sv",
    "tb/fifo_pkg.sv",
    "tb/tb_top.sv",
]
TESTS = ["smoke_test", "random_test", "fill_drain_test"]
BUGS = {
    0: "correct design",
    1: "refuses data one entry too early",
    2: "accepts data when full (overwrite)",
    3: "m_valid before data is stored",
    4: "read pointer ignores m_ready",
    5: "level wrong on push+pop",
    6: "flips LSB of word that fills FIFO",
}
WIN = os.name == "nt"


def sh(cmd, log=None):
    """Run a Vivado command (they are .bat files on Windows, hence shell=WIN)."""
    if WIN:
        # Vivado tools are .bat files on Windows. cmd.exe splits arguments at
        # spaces AND at '=', so quote anything containing either
        # (e.g. BUG=0, UVM_TESTNAME=smoke_test, paths like "C:\Users\My Name").
        cmd = " ".join(f'"{a}"' if (" " in a or "=" in a) else a for a in cmd)
        print("  >", cmd)
    else:
        print("  >", " ".join(cmd))
    p = subprocess.run(cmd, cwd=BUILD, shell=WIN, text=True,
                       stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    if log:
        Path(log).write_text(p.stdout)
    return p.returncode, p.stdout


def compile_sources():
    BUILD.mkdir(exist_ok=True)
    srcs = [str(ROOT / s) for s in SOURCES]
    rc, out = sh(["xvlog", "--sv", "-L", "uvm", "--include", str(ROOT / "tb")] + srcs,
                 BUILD / "xvlog.log")
    if rc != 0:
        print(out[-3000:])
        sys.exit("xvlog (compile) failed - see build/xvlog.log")


def elaborate(bug, gui=False):
    snap = f"tb_bug{bug}"
    cmd = ["xelab", "tb_top", "-L", "uvm", "-relax", "-timescale", "1ns/1ps",
           "-s", snap, "-generic_top", f"BUG={bug}"]
    if gui:
        cmd += ["-debug", "typical"]
    rc, out = sh(cmd, BUILD / f"xelab_bug{bug}.log")
    # On Windows, xelab can return an error only because it could not clean up
    # a temp folder (OneDrive / antivirus locks). The snapshot is still fine.
    if rc != 0 and "Built simulation snapshot" in out:
        print("  (xelab cleanup warning ignored - snapshot was built)")
        rc = 0
    if rc != 0:
        print(out[-3000:])
        sys.exit("xelab (elaborate) failed - see build/xelab_bug%d.log" % bug)
    return snap


def simulate(snap, test, seed, gui=False):
    log = BUILD / f"{snap}_{test}.log"
    cmd = ["xsim", snap,
           "-testplusarg", f"UVM_TESTNAME={test}",
           "-testplusarg", "UVM_VERBOSITY=UVM_LOW",
           "-sv_seed", str(seed),
           "-log", str(log)]
    cmd += ["-gui"] if gui else ["-R"]
    rc, out = sh(cmd)
    return parse(out)


def parse(out):
    """Return (passed, which checkers fired)."""
    passed = "*** TEST PASSED ***" in out
    sb = len(re.findall(r"UVM_ERROR .*\[SB\]", out))
    sva = len(re.findall(r"UVM_ERROR .*\[SVA\]", out))
    cov = re.search(r"(\d+) of (\d+) bins hit", out)
    return {
        "passed": passed,
        "sb": sb,
        "sva": sva,
        "cov": f"{cov.group(1)}/{cov.group(2)}" if cov else "?",
        "fatal": "UVM_FATAL" in out and "UVM_FATAL :    0" not in out,
    }


def mutation(seed):
    """Installment 6: run every test against every planted bug."""
    compile_sources()
    rows = []
    for bug, desc in BUGS.items():
        snap = elaborate(bug)
        row = {"bug": bug, "desc": desc}
        for t in TESTS:
            row[t] = simulate(snap, t, seed)
        rows.append(row)

    def cell(r):
        if r["passed"]:
            return "pass"
        who = []
        if r["sb"]:
            who.append(f"SB x{r['sb']}")
        if r["sva"]:
            who.append(f"SVA x{r['sva']}")
        return "CAUGHT (" + ", ".join(who or ["fatal"]) + ")"

    lines = ["| Bug | What is broken | " + " | ".join(TESTS) + " |",
             "|---|---|" + "---|" * len(TESTS)]
    caught = 0
    for r in rows:
        lines.append(f"| {r['bug']} | {r['desc']} | " +
                     " | ".join(cell(r[t]) for t in TESTS) + " |")
        if r["bug"] and any(not r[t]["passed"] for t in TESTS):
            caught += 1
    lines.append("")
    lines.append(f"Bugs caught by the regression: **{caught} / {len(BUGS) - 1}**  "
                 f"(seed {seed}). Bug 0 must pass every test.")
    report = "\n".join(lines)
    RESULTS.mkdir(exist_ok=True)
    (RESULTS / "mutation_report.md").write_text(report + "\n")
    print("\n" + report)
    print(f"\nSaved to {RESULTS / 'mutation_report.md'}")


def main():
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--test", default="smoke_test",
                    choices=TESTS + ["regression_test"])
    ap.add_argument("--bug", type=int, default=0, choices=list(BUGS))
    ap.add_argument("--seed", type=int, default=1,
                    help="random seed (use --seed 0 for a new random one)")
    ap.add_argument("--gui", action="store_true", help="open the xsim waveform GUI")
    ap.add_argument("--mutation", action="store_true",
                    help="run all tests against all planted bugs")
    a = ap.parse_args()
    seed = a.seed or random.randint(1, 1_000_000)

    if a.mutation:
        mutation(seed)
        return

    compile_sources()
    snap = elaborate(a.bug, a.gui)
    r = simulate(snap, a.test, seed, a.gui)
    if not a.gui:
        status = "PASSED" if r["passed"] else "FAILED"
        print(f"\n{a.test}  BUG={a.bug}  seed={seed}:  {status}  "
              f"(scoreboard errors={r['sb']}, assertion errors={r['sva']}, "
              f"coverage bins hit={r['cov']})")
        print(f"Full log: build/tb_bug{a.bug}_{a.test}.log")


if __name__ == "__main__":
    main()
