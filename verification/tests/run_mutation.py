"""Mutation run: every faulty copy of the RTL below must make the testbench fail.

Each entry: name, file, original text, faulty text, configuration. The unchanged RTL must pass first.
Entries of group "structure" change no result in simulation; check_structure.py must reject them.
"""
import shutil
import sys
import tempfile
from pathlib import Path
from common import CONFIGS, TB, TB_SRCS, parallel, rtl_files, run

A, T, B, G, S = "m_apb_if.sv", "m_tlul_if.sv", "m_apb_tlul_bridge.sv", "m_tlul_intg_gen.sv", "VLSIT_CELL_SYNC_2FF_RN.sv"
MUT = [
    ("strobe_any", A, "(i_apb_pstrb == 4'b1111)", "(i_apb_pstrb != 4'b0000)", "base"),
    ("strobe_on_read", A, "(~i_apb_pwrite | (i", "(1'b0 | (i", "base"),
    ("addr_bit1_only", A, "(i_apb_paddr[1:0] == 2'b00)", "(i_apb_paddr[1] == 1'b0)", "base"),
    ("local_err_silent", A, "      w_pslverr_nxt = 1'b1;", "      w_pslverr_nxt = 1'b0;", "base"),
    ("local_err_prdata", A, "      w_prdata_nxt  = '0;", "      w_prdata_nxt  = reg_prdata;", "base"),
    ("prdata_no_hold", A, "    w_prdata_nxt  = reg_prdata;", "    w_prdata_nxt  = i_resp_rdata;", "base"),
    ("resp_err_lost", A, "w_pslverr_nxt = i_resp_err;", "w_pslverr_nxt = 1'b0;", "base"),
    ("done_sticks", A, "ENUM_ST_DONE: w_fsm_apb_nxt_state = ENUM_ST_IDLE;", "ENUM_ST_DONE: if (!i_apb_psel) w_fsm_apb_nxt_state = ENUM_ST_IDLE;", "base"),
    ("filter_ignored", A, "= i_pprot_filter_en & (", "= 1'b0 & (", "base"),
    ("filter_always", A, "= i_pprot_filter_en & (", "= 1'b1 & (", "base"),
    ("filter_priv_inv", A, "~i_apb_pprot[0]", "i_apb_pprot[0]", "narrow"),
    ("filter_sec_inv", A, "& i_apb_pprot[1])", "& ~i_apb_pprot[1])", "wide"),
    ("filter_chk0_fixed", A, "(PARA_PPROT_CHK[0] &", "(1'b1 &", "wide"),
    ("filter_chk1_fixed", A, "(PARA_PPROT_CHK[1] &", "(1'b1 &", "narrow"),
    ("op_1bit", T, "(i_tlul_d_opcode != w_exp_opcode)", "(i_tlul_d_opcode[0] != w_exp_opcode[0])", "base"),
    ("op_ignored", T, "| (i_tlul_d_opcode != w_exp_opcode)", "", "base"),
    ("d_error_ignored", T, "= i_tlul_d_error | (", "= (", "base"),
    ("both_errors", T, "= i_tlul_d_error | (", "= i_tlul_d_error ^ (", "base"),
    ("src_ignored", T, "(i_tlul_d_source == PARA_SRC_ID[PARA_SRC_W-1:0])", "1'b1", "base"),
    ("src_no_bit7", T, "(i_tlul_d_source == PARA_SRC_ID[PARA_SRC_W-1:0])", "(((i_tlul_d_source ^ PARA_SRC_ID[PARA_SRC_W-1:0]) & 8'h7F) == 8'h00)", "base"),
    ("orphan_before_acc", T, "((reg_fsm_tlul_current_state == ENUM_ST_REQ) & i_tlul_a_ready)", "(reg_fsm_tlul_current_state == ENUM_ST_REQ)", "base"),
    ("same_cycle_lost", T, "((reg_fsm_tlul_current_state == ENUM_ST_REQ) & i_tlul_a_ready)", "1'b0", "base"),
    ("rdata_on_error", T, "(reg_a_rd & ~w_resp_err) ?", "reg_a_rd ?", "base"),
    ("a_source_zero", T, "assign o_tlul_a_source = PARA_SRC_ID[PARA_SRC_W-1:0];", "assign o_tlul_a_source = '0;", "wide"),
    ("a_valid_drops", T, " | ((reg_fsm_tlul_current_state == ENUM_ST_REQ) & ~i_tlul_a_ready)", "", "base"),
    ("a_valid_stays", T, "ENUM_ST_REQ) & ~i_tlul_a_ready)", "ENUM_ST_REQ))", "base"),
    ("d_ready_low", T, "reg_d_ready <= 1'b1;", "reg_d_ready <= ~reg_a_valid;", "base"),
    ("a_user_one", T, "    assign o_tlul_a_user = '0;", "    assign o_tlul_a_user = PARA_A_USER_W'(32'd1);", "base"),
    ("a_user_top_bit", T, "    assign o_tlul_a_user = '0;", "    assign o_tlul_a_user = ~('1 >> (PARA_A_USER_W > 1));", "wide"),
    ("use_d_size", B, ".i_tlul_d_error   (i_tlul_d_error)", ".i_tlul_d_error   (i_tlul_d_error | (i_tlul_d_size != 2'd2))", "base"),
    ("use_d_user", B, ".i_tlul_d_error   (i_tlul_d_error)", ".i_tlul_d_error   (i_tlul_d_error | i_tlul_d_user[PARA_D_USER_W-1])", "intg"),
    ("use_pprot2", B, ".i_apb_pprot   (i_apb_pprot[1:0])", ".i_apb_pprot   (i_apb_pprot[1:0] ^ {2{i_apb_pprot[2]}})", "base"),
    ("sync_bypassed", B, '.i_pprot_filter_en (w_pprot_filter_en),', '.i_pprot_filter_en (i_ctrl_pprot_filter_en),', "base"),
    ("sync_1ff", S, "assign Q = reg_chain[LPARA_CELL_STAGE-1];", "assign Q = reg_chain[0];", "base"),
    ("intg_instr_true", T, "LPARA_INSTR_DATA = 32'd9", "LPARA_INSTR_DATA = 32'd6", "intg"),
    ("intg_instr_code", T, ".i_instr_type (LPARA_INSTR_DATA[3:0])", ".i_instr_type (4'h6)", "intg"),
    ("intg_swapped", T, "[3:0], reg_cmd_intg, reg_data_intg}", "[3:0], reg_data_intg, reg_cmd_intg}", "intg"),
    ("intg_late", T, "end else if (w_load) begin\n        reg_cmd_intg", "end else if (reg_a_valid) begin\n        reg_cmd_intg", "intg"),
    ("intg_opcode", G, "~i_req_wr, 2'b00", "i_req_wr, 2'b00", "intg"),
    ("intg_no_invert", G, "w_cmd_par ^ LPARA_CHECK_INV[6:0]", "w_cmd_par", "intg"),
    ("intg_data_mask", G, "32'h9850_5586", "32'h9850_5584", "intg"),
    ("intg_cmd_mask", G, "LPARA_CMD_LO_3 = 32'h8E38_8E22", "LPARA_CMD_LO_3 = 32'h8E38_8E23", "intg"),
]
STRUCT = [("struct_comb_output", A, "assign o_apb_pslverr = reg_pslverr;", "assign o_apb_pslverr = reg_pslverr & i_apb_psel;"),
          ("struct_sync_1ff", S, "assign Q = reg_chain[LPARA_CELL_STAGE-1];", "assign Q = reg_chain[0];"),
          ("struct_async_fanout", B, "assign w_unused = {i_apb_pprot[2],", "assign o_dbg = i_ctrl_pprot_filter_en & w_req_launch;\n  assign w_unused = {i_apb_pprot[2],")]
ROOT = Path("build/mut")


def make(name, fname, old, new):
    # A new folder in every run: Windows can still hold a deleted one of the last run.
    d = Path(tempfile.mkdtemp(prefix=name + "_", dir=str(ROOT)))
    shutil.copytree("rtl", d, dirs_exist_ok=True)
    t = (d / fname).read_text(encoding="utf-8")
    assert t.count(old) == 1, (name, t.count(old))
    t = t.replace(old, new)
    if name == "struct_async_fanout":
        t = t.replace("  output logic                     o_tlul_d_ready\n", "  output logic                     o_tlul_d_ready,\n  output logic                     o_dbg\n")
    (d / fname).write_text(t, encoding="utf-8")
    return d


def sim(folder, cfg, tag):
    vvp = "build/mut_%s.vvp" % tag
    rc, out = run(["iverilog", "-g2012", "-s", TB, "-o", vvp] +
                  ["-P%s.%s=%d" % (TB, k, v) for k, v in CONFIGS[cfg].items()] + rtl_files(folder) + TB_SRCS)
    if rc:
        return "COMPILE ERROR " + out[-300:]
    rc, out = run(["vvp", vvp, "+SEED=1", "+N=400"])
    Path(vvp).unlink()
    return "PASS" if rc == 0 and "TB PASS" in out else "FAIL" if "TB FAIL" in out else "NO VERDICT " + out[-300:]


def job(m):
    if len(m) == 1:
        return m[0], "original RTL", sim("rtl", m[0], "ref_" + m[0]), "PASS"
    if len(m) == 5:
        return m[0], m[4], sim(make(*m[:4]), m[4], m[0]), "FAIL"
    rc, out = run([sys.executable, "verification/tests/check_structure.py", make(*m)])
    return m[0], "structure", "FAIL" if rc and "yosys:" not in out and "Traceback" not in out else "PASS " + out[-300:], "FAIL"


shutil.rmtree(ROOT, ignore_errors=True)
ROOT.mkdir(parents=True, exist_ok=True)
res = parallel(job, [(c,) for c in CONFIGS] + MUT + STRUCT)
bad = 0
for name, cfg, got, want in res:
    ok = got == want
    bad += not ok
    word = ("detected" if want == "FAIL" else "passes") if ok else "WRONG: " + got
    print("%-20s %-12s %s" % (name, cfg, word))
n = len(MUT) + len(STRUCT)
print("MUTATION RUN %s: %d faulty copies, %d unexpected result(s)" % ("FAIL" if bad else "PASS", n, bad))
sys.exit(bad != 0)
