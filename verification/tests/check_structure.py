"""TEST-016 (CDC part), TEST-017 and TEST-018: structural checks on the netlist of Yosys.

Checks: no latch, tri-state, memory or combinational loop; every flip-flop has the clock and the
asynchronous reset of the ports and resets to 0; every output bit is constant or the Q of a
flip-flop (REQ-IF-003); the asynchronous input goes only to a chain of two flip-flops (REQ-CLK-002);
m_apb_if has no TL-UL port and m_tlul_if has no APB port (REQ-IF-007).
Usage: check_structure.py [rtl folder]
"""
import json
import re
import sys
from pathlib import Path
from common import CONFIGS, TOP, parallel, rtl_files, run

ASYNC_IN = "i_ctrl_pprot_filter_en"
FOLDER = sys.argv[1] if len(sys.argv) > 1 else "rtl"


def job(name):
    tag = "build/struct_%s_%s" % (re.sub(r"\W", "_", FOLDER), name)
    Path("build").mkdir(exist_ok=True)
    par = "".join(" -chparam %s %d" % kv for kv in CONFIGS[name].items())
    script = "read_verilog -sv %s; hierarchy -check -top %s%s; proc; write_json %s_h.json; flatten; opt_clean; " \
             "check -assert; write_json %s.json; techmap; opt; abc -g AND,OR,XOR,MUX; opt_clean; ltp -noff; stat" % (
                 " ".join(p.as_posix() for p in rtl_files(FOLDER)), TOP, par, tag, tag)
    rc, out = run(["yosys", "-p", script])
    if rc:
        return name, ["yosys: " + out.strip()[-300:]], ""
    errs = []
    for mod, d in json.loads(Path(tag + "_h.json").read_text())["modules"].items():
        for port in d["ports"]:
            if ("m_apb_if" in mod and "_tlul_" in port) or ("m_tlul_if" in mod and "_apb_" in port):
                errs.append("REQ-IF-007: port %s in %s" % (port, mod))
    m = json.loads(Path(tag + ".json").read_text())["modules"][TOP]
    port = {k: v["bits"] for k, v in m["ports"].items()}
    q, use, n_ff = {}, {}, 0
    for cname, c in m["cells"].items():
        t = c["type"]
        if re.search(r"latch|tribuf|TBUF|\$mem|\$sr", t):
            errs.append("REQ-DFT-001: cell type %s" % t)
        for pin, bits in c["connections"].items():
            if c["port_directions"][pin] == "input":
                for i, b in enumerate(bits):
                    use.setdefault(b, []).append((cname, pin, i))
        if "dff" in t:
            n_ff += len(c["connections"]["Q"])
            p, con = c["parameters"], c["connections"]
            if con["CLK"] != port["i_clk_core"] or int(p["CLK_POLARITY"], 2) != 1:
                errs.append("REQ-CLK-001: clock of %s" % cname)
            if con.get("ARST") != port["i_rst_n_core"] or int(p["ARST_POLARITY"], 2) != 0 or "1" in p["ARST_VALUE"]:
                errs.append("REQ-RESET-001: reset of %s" % cname)
            for i, b in enumerate(con["Q"]):
                q[b] = (cname, i)
    for o in (k for k in port if k.startswith("o_")):
        for i, b in enumerate(port[o]):
            if b not in ("0", "1") and b not in q:
                errs.append("REQ-IF-003: %s[%d] is not a flip-flop output" % (o, i))
    ffs = {c for c, _ in q.values()}
    bit, chain = port[ASYNC_IN][0], 0
    while len(use.get(bit, [])) == 1 and use[bit][0][0] in ffs and use[bit][0][1] == "D":
        c, _, i = use[bit][0]
        bit, chain = m["cells"][c]["connections"]["Q"][i], chain + 1
    if chain != 2:
        errs.append("REQ-CLK-002: the asynchronous input has a chain of %d flip-flops, not 2" % chain)
    depth = re.findall(r"length=(\d+)", out)
    return name, errs, "%d flip-flops, longest path %s two-input gate levels" % (n_ff, depth[-1] if depth else "?")


res = parallel(job, CONFIGS)
for name, errs, info in res:
    print("%s %-12s %s" % ("FAIL" if errs else "PASS", name, info))
    for e in errs[:8]:
        print("     " + e)
bad = sum(bool(r[1]) for r in res)
print("STRUCTURE CHECK %s: %d of %d configurations" % ("FAIL" if bad else "PASS", len(res) - bad, len(res)))
sys.exit(bad != 0)
