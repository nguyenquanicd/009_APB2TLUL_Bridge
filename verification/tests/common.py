"""Shared helpers of the check scripts. Run the scripts from the IP root (the Makefile does)."""
import os
import re
import shutil
import subprocess
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

TOP = "m_apb_tlul_bridge"
TB = "tb_apb_tlul_bridge"
ENV = Path("verification/env")
TB_SRCS = [Path("verification/tests/verificationapb_tlul_protocol_assertions.sv"),
           ENV / "apb_tlul_param_chk.sv", ENV / "apb_tlul_coverage.sv",
           ENV / "verificationtb_apb_tlul_bridge.sv"]
CONFIGS = {
    "base": {},
    "narrow": dict(PARA_ADDR_W=16, PARA_SRC_W=1, PARA_SRC_ID=1, PARA_PPROT_CHK=1),
    "wide": dict(PARA_SRC_ID=90, PARA_A_USER_W=16, PARA_D_SINK_W=4, PARA_D_USER_W=32, PARA_PPROT_CHK=2),
    "intg": dict(PARA_INTG_EN=1, PARA_A_USER_W=23, PARA_D_USER_W=14),
    "intg_narrow": dict(PARA_INTG_EN=1, PARA_A_USER_W=18, PARA_ADDR_W=16),
}
WORKERS = int(os.environ.get("JOBS", "4"))


def rtl_files(folder="rtl"):
    lines = Path("rtl/filelist.f").read_text(encoding="utf-8").splitlines()
    return [Path(folder) / l.strip() for l in lines if re.match(r"[^#].*\.sv\s*$", l)]


def run(cmd):
    build = Path("build").resolve()
    build.mkdir(exist_ok=True)
    # One temporary folder per run: parallel runs of Yosys and ABC otherwise use the same names.
    tmp = tempfile.mkdtemp(prefix="tmp_", dir=str(build))
    env = dict(os.environ, TMP=tmp, TEMP=tmp, TMPDIR=tmp)
    try:
        p = subprocess.run([str(c) for c in cmd], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, env=env)
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    return p.returncode, p.stdout.decode("utf-8", "replace")


def parallel(func, items):
    with ThreadPoolExecutor(WORKERS) as pool:
        return list(pool.map(func, items))
