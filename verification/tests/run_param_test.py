"""TEST-014: legal parameter sets elaborate, illegal ones are reported (REQ-PARAM-001)."""
import sys
from common import CONFIGS, ENV, TB, TB_SRCS, TOP, parallel, rtl_files, run

LEGAL = list(CONFIGS.values()) + [
    dict(PARA_ADDR_W=32, PARA_SRC_W=8, PARA_SRC_ID=255, PARA_A_USER_W=32, PARA_D_SINK_W=4, PARA_D_USER_W=32),
    dict(PARA_SRC_W=1, PARA_SRC_ID=0, PARA_PPROT_CHK=1)]
ILLEGAL = [("PARA_ADDR_W", dict(PARA_ADDR_W=15)), ("PARA_ADDR_W", dict(PARA_ADDR_W=33)),
           ("PARA_SRC_W", dict(PARA_SRC_W=9)), ("PARA_SRC_ID", dict(PARA_SRC_ID=256)),
           ("PARA_SRC_ID", dict(PARA_SRC_W=1, PARA_SRC_ID=2)), ("PARA_A_USER_W", dict(PARA_A_USER_W=33)),
           ("PARA_D_SINK_W", dict(PARA_D_SINK_W=5)), ("PARA_D_USER_W", dict(PARA_D_USER_W=33)),
           ("PARA_INTG_EN", dict(PARA_INTG_EN=2, PARA_A_USER_W=23)),
           ("PARA_INTG_EN = 1", dict(PARA_INTG_EN=1, PARA_A_USER_W=17)),
           ("PARA_PPROT_CHK", dict(PARA_PPROT_CHK=0)), ("PARA_PPROT_CHK", dict(PARA_PPROT_CHK=4))]


def job(item):
    tool, want, par = item
    if tool == "icarus":     # the testbench instantiates the check
        cmd = ["iverilog", "-g2012", "-t", "null", "-s", TB] + ["-P%s.%s=%d" % (TB, k, v) for k, v in par.items()]
        cmd += rtl_files() + TB_SRCS
    else:                    # the check is bound to the RTL top, as in an SoC
        cmd = ["slang", "--top", TOP] + ["-G%s=%d" % kv for kv in par.items()]
        cmd += rtl_files() + [ENV / "apb_tlul_param_chk.sv", ENV / "apb_tlul_bind.sv"]
    rc, out = run(cmd)
    ok = (rc == 0 and "PARAM:" not in out) if want is None else (rc != 0 and "PARAM: " + want in out)
    return ok, "%s %-6s %-8s %s" % ("PASS" if ok else "FAIL", tool, "legal" if want is None else "illegal",
                                    " ".join("%s=%d" % kv for kv in par.items()) or "defaults"), out


items = [(t, w, p) for t in ("icarus", "slang") for w, p in [(None, p) for p in LEGAL] + ILLEGAL]
res = parallel(job, items)
for ok, line, out in res:
    print(line)
    if not ok:
        print(out[-600:])
bad = sum(not r[0] for r in res)
print("PARAM TEST %s: %d of %d cases" % ("FAIL" if bad else "PASS", len(res) - bad, len(res)))
sys.exit(bad != 0)
