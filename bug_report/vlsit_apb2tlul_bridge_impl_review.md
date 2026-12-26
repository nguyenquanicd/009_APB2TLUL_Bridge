# apb2tlul_bridge - Bug Report - impl_review

| Item | Value |
|---|---|
| Document | `bug_report/vlsit_apb2tlul_bridge_impl_review.md` |
| IP | apb2tlul_bridge |
| Top module and RTL baseline | `m_apb_tlul_bridge`, commit `654f01e` |
| Version | 1 |
| Date | 2026-12-26 |
| Author | Claude Opus 5.6 (AI) |
| Evidence documents | `review/vlsit_spec_2026-12-26.md`, `review/vlsit_impl_2026-12-26.md` |

**How to read this report.** It holds the bugs found by the step `impl_review`. Each bug has one table and appears in no other step report. The overall report in the `spec/` folder lists the bugs of all steps with their history. The author fills the analysis rows, writes `Pending` in `Engineer Confirmation` and leaves `Engineer`, `Date` and `Resolution` empty; only the engineer who decides fills them.

Allowed `Engineer Confirmation` values: `Pending` (author), `Fix RTL`, `Fix SDC`, `Fix setup`, `Update document`, `Waive`, `Need more info`.

Allowed `Classification` values: `RTL defect`, `Specification defect`, `Specification ambiguity`, `Constraint defect`, `Testbench defect`, `Tool or flow issue`, `Not a defect`.

Allowed `Status` values: `Open`, `Fixed - awaiting regression`, `Closed`.

## 1. Index

| Bug ID | Title | Severity | Classification | Proposed action | Engineer Confirmation | Status |
|---|---|---|---|---|---|---|
| BUG-011 | The delivered simulation flow does not run | High | Tool or flow issue | Fix setup | Fix setup | Closed |
| BUG-012 | A large part of the verification plan does not exist | High | Testbench defect | Fix setup | Fix setup | Closed |
| BUG-013 | The fault stimulus is too narrow to detect several plausible RTL errors | Medium | Testbench defect | Fix setup | Fix setup | Closed |
| BUG-014 | The claimed results have no evidence in the repository | Medium | Tool or flow issue | Update document | Update document | Closed |
| BUG-015 | Five unused inputs give lint warnings and have no recorded handling | Low | RTL defect | Fix RTL | Fix RTL | Closed |

## 2. Summary

| Item | Count |
|---|---|
| Bugs | 5 |
| Critical | 0 |
| High | 2 |
| Medium | 2 |
| Low | 1 |
| Pending confirmation | 0 |
| Engineer confirmed | 5 |
| Closed | 5 |

## 3. Bugs

### BUG-011 The delivered simulation flow does not run

| Field | Value |
|---|---|
| ID | BUG-011 |
| Title | The delivered simulation flow does not run |
| Source ID | vlsit_impl_2026-12-26.md#F-01 |
| Found on | 2026-12-26 |
| Level | review |
| Found by | specification and RTL review |
| Testcase | not applicable |
| Seed | not applicable |
| Log | review/reference/spec_rtl_review_2026-12-26/make_verify_equiv.txt:1 |
| Reproduction | Run make verify in the repository root |
| Symptom | FACT: the target verify compiles the testbench without the assertion module. The same source set stops in Icarus with "Unknown module type: apb_tlul_protocol_assertions" (reference/spec_rtl_review_2026-12-26/make_verify_equiv.txt). README.md tells the user to run make all, which the Makefile does not define. verificationMakefile uses paths such as verification/tb_apb_tlul_bridge.sv that no longer exist, and both Makefiles point to script folders of another computer. With the right file list the regression passes, so the defect is only in the flow. |
| Expected | Add the assertion file to TB_SRCS, add the targets all and sim-narrow, set the script folder by a variable without a personal default, remove verificationMakefile, and restore the file names tb_apb_tlul_bridge.sv and apb_tlul_protocol_assertions.sv. |
| Root-cause analysis | Makefile:22 names only the testbench; verificationMakefile:92 uses old paths |
| Evidence | Makefile:22, Makefile:37-40; verification/env/verificationMakefile:85-96; README.md:89 |
| Classification | Tool or flow issue |
| Confidence | FACT |
| Severity | High: A clean clone can then reproduce the result with one command, which is the basis for every later sign-off. |
| Proposed action | Fix setup: Add the assertion file to TB_SRCS, add the targets all and sim-narrow, set the script folder by a variable without a personal default, remove verificationMakefile, and restore the file names tb_apb_tlul_bridge.sv and apb_tlul_protocol_assertions.sv. |
| Conclusion | make verify thiếu file assertion nên không elaborate được. make all trong README không tồn tại. verificationMakefile trỏ tới các đường dẫn cũ. Khi biên dịch đủ file thì regression pass. |
| Engineer Confirmation | Fix setup |
| Engineer | VLSI Technology |
| Date | 2026-12-26 |
| Resolution | Makefile rewritten: verify compiles the assertion file and runs both configurations; targets all, check, sim, sim-narrow and clean added; script folder found without a personal path or set with SKILL; TMP and TEMP point to build/; the lint script gets a file list without comment lines, which it does not accept. verification/env/verificationMakefile now forwards to the root Makefile. README.md updated. Checked in clean clones with GNU make of MSYS2: make all and make -j4 all pass, make verify passes with seed 7 and 2000 transfers and with a CRLF Makefile, a broken RTL makes make sim fail. The two verification file names were not changed. On Linux only the command list (make -n) was checked. Branch fix/BUG-001 |
| Status | Closed |

### BUG-012 A large part of the verification plan does not exist

| Field | Value |
|---|---|
| ID | BUG-012 |
| Title | A large part of the verification plan does not exist |
| Source ID | vlsit_impl_2026-12-26.md#F-02 |
| Found on | 2026-12-26 |
| Level | review |
| Found by | specification and RTL review |
| Testcase | not applicable |
| Seed | not applicable |
| Log | not run |
| Reproduction | Read the locations named in Evidence |
| Symptom | FACT: there is no functional coverage at all (COV-001 to COV-005), although section 15.1 makes all bins an acceptance criterion. TEST-014 (parameters), TEST-016 CDC, TEST-017 (structure) and TEST-018 (scan rules) have no test or result. The sticky error-kind counters of DEC-009 are missing, and the OpenTitan tlul_assert of SVA-004 is replaced by own procedural checks. The delay ranges are 0 to 3 instead of 0 to 8 for a_ready and 0 to 6 for d_valid. Reset is applied in one state only instead of A1, A2 and A3 (TEST-012). |
| Expected | Implement the missing tests and coverage, or change section 15 to the plan that is really executed; extend cfg() to 0 to 8 and 0 to 6 cycles and loop the reset test over the three Access cycles. |
| Root-cause analysis | verification/env/verificationtb_apb_tlul_bridge.sv:356 to :510 has no code for the missing items |
| Evidence | spec section 15.2, 15.3 against verification/env/verificationtb_apb_tlul_bridge.sv:356-510 |
| Classification | Testbench defect |
| Confidence | FACT |
| Severity | High: Without this the statement "all requirements verified" has no evidence for 6 of the 31 requirements. |
| Proposed action | Fix setup: Implement the missing tests and coverage, or change section 15 to the plan that is really executed; extend cfg() to 0 to 8 and 0 to 6 cycles and loop the reset test over the three Access cycles. |
| Conclusion | Không có functional coverage nào dù mục 15.1 coi đó là tiêu chí nghiệm thu. TEST-014, TEST-017, TEST-018 và phần CDC của TEST-016 chưa làm. Dải delay chỉ 0-3 thay vì 0-8 và 0-6. Reset chỉ thử ở một trạng thái. |
| Engineer Confirmation | Fix setup |
| Engineer | VLSI Technology |
| Date | 2026-12-26 |
| Resolution | Coverage COV-001 to COV-006 (91 bins, a run fails on an unhit bin, includes the error counters of DEC-009); a_ready delay 0 to 8 and response delay 0 to 7 cycles; reset in A1, A2 and A3; TEST-014 (make param); TEST-016 CDC part, TEST-017 and TEST-018 as netlist checks (make struct). Section 15 now says that own clocked checks replace tlul_assert. Not done: a sign-off CDC or RDC tool. Results: verification/docs/test_results.md. Branch fix/BUG-001 |
| Status | Closed |

### BUG-013 The fault stimulus is too narrow to detect several plausible RTL errors

| Field | Value |
|---|---|
| ID | BUG-013 |
| Title | The fault stimulus is too narrow to detect several plausible RTL errors |
| Source ID | vlsit_impl_2026-12-26.md#F-03 |
| Found on | 2026-12-26 |
| Level | review |
| Found by | specification and RTL review |
| Testcase | not applicable |
| Seed | not applicable |
| Log | review/reference/spec_rtl_review_2026-12-26/extra_tests.txt:93 |
| Reproduction | Read the locations named in Evidence |
| Symptom | FACT: a wrong d_source differs only in bit 0, and a wrong d_opcode is only 3'b000 or 3'b001. An RTL that compares one bit of each field passes the regression: two mutants, one per field, were run with the default configuration, seed 1 and 400 transfers on 2026-12-26, and both ended with TB PASS. The additional test 5, which sends all 255 wrong sources and all 7 wrong opcodes for reads and for writes, detects both mutants and passes on the present RTL. Every orphan has a wrong source and d_error = 1, never the right source. No foreign response is sent while a real one is owed, which is the case of PB-01. PSEL never falls before PREADY. PARA_A_USER_W, PARA_D_SINK_W and PARA_D_USER_W are never different from 1, and d_user, d_sink, d_param and PPROT are tied to 0. |
| Expected | Randomize the wrong source and opcode over all other values, send orphans with the right source, add the sequences of PB-01 and PB-02, toggle the unused inputs, and simulate wider user and sink ports. |
| Root-cause analysis | verification/env/verificationtb_apb_tlul_bridge.sv:134 and :135 |
| Evidence | verification/env/verificationtb_apb_tlul_bridge.sv:134-136, :422-442, :53 |
| Classification | Testbench defect |
| Confidence | FACT |
| Severity | Medium: Each comparison bit and each state condition of the response path is then needed for the tests to pass. |
| Proposed action | Fix setup: Randomize the wrong source and opcode over all other values, send orphans with the right source, add the sequences of PB-01 and PB-02, toggle the unused inputs, and simulate wider user and sink ports. |
| Conclusion | Lỗi d_source chỉ lật bit 0, d_opcode sai chỉ có 000 và 001, nên RTL chỉ so sánh 1 bit vẫn pass (đã chạy thử 2 mutant, regression đều báo PASS; test bổ sung 5 bắt được cả hai). Orphan luôn có source sai. Không có ca response lạ khi response thật còn nợ (PB-01). |
| Engineer Confirmation | Fix setup |
| Engineer | VLSI Technology |
| Date | 2026-12-26 |
| Resolution | The testbench sends all 7 wrong opcodes and every foreign d_source for reads and writes, orphans with the right source (directed and random), and random values on PPROT, d_param, d_size, d_sink and d_user; new configuration CFG-WIDE (make sim-wide) with wide user and sink ports. The sequence of PB-01 came with BUG-001. Of 11 faulty RTL copies the old testbench detects 1 and the new one all 11, see bug_fix/BUG-013/results.txt. Left out: PSEL falling before PREADY, which needs the decision of BUG-003. Coverage collection stays in BUG-012. Branch fix/BUG-001 |
| Status | Closed |

### BUG-014 The claimed results have no evidence in the repository

| Field | Value |
|---|---|
| ID | BUG-014 |
| Title | The claimed results have no evidence in the repository |
| Source ID | vlsit_impl_2026-12-26.md#F-04 |
| Found on | 2026-12-26 |
| Level | review |
| Found by | specification and RTL review |
| Testcase | not applicable |
| Seed | not applicable |
| Log | not run |
| Reproduction | Read the locations named in Evidence |
| Symptom | FACT: the documents claim lint logs, two simulation logs, a rule report and 15 detected mutations. The artefact scan finds no log; .gitignore excludes *.log, and the folders verification/tests/sanity and rule_fix_20261026 do not exist. There is no lint, CDC, SDC or synthesis result, and no mutation list. README.md describes folders that are missing, such as cdc, rdc, sdc and syn. |
| Expected | Store the results as text or Markdown files with tool version, command and RTL hash, add the mutation list, and correct README.md and the documents under verification/docs to the present structure. |
| Root-cause analysis | .gitignore:8 excludes the logs; README.md:89 describes the old flow |
| Evidence | verification/docs/tests__sanityREADME.md:7-13; verification/docs/verificationREADME.md:58; spec/rtl_change_review.md:68-77; .gitignore:8 |
| Classification | Tool or flow issue |
| Confidence | FACT |
| Severity | Medium: A claim can then be checked against the RTL version it belongs to. |
| Proposed action | Update document: Store the results as text or Markdown files with tool version, command and RTL hash, add the mutation list, and correct README.md and the documents under verification/docs to the present structure. |
| Conclusion | Tài liệu nói có log lint, log mô phỏng và 15 mutation đã bắt được, nhưng repo không có log nào vì .gitignore loại *.log. README mô tả các thư mục không tồn tại. |
| Engineer Confirmation | Update document |
| Engineer | VLSI Technology |
| Date | 2026-12-26 |
| Resolution | make results writes the tracked verification/docs/test_results.md with commands, tool versions, SHA-256 of every source file and all results; the 42 faulty copies are in verification/tests/run_mutation.py. README.md, spec/README.md and verification/docs corrected to the real structure. The earlier claim of 15 detected mutations is removed, because its list was never stored. Results: verification/docs/test_results.md. Branch fix/BUG-001 |
| Status | Closed |

### BUG-015 Five unused inputs give lint warnings and have no recorded handling

| Field | Value |
|---|---|
| ID | BUG-015 |
| Title | Five unused inputs give lint warnings and have no recorded handling |
| Source ID | vlsit_impl_2026-12-26.md#F-05 |
| Found on | 2026-12-26 |
| Level | review |
| Found by | specification and RTL review |
| Testcase | not applicable |
| Seed | not applicable |
| Log | not run |
| Reproduction | Read the locations named in Evidence |
| Symptom | FACT: Verilator 5.055 with -Wall gives five UNUSEDSIGNAL warnings; slang gives none. Section 14.3 asks for a waiver, but the lint folder is empty. The rule check gives 0 errors and 9 warnings: eight are protocol names (NAM-08) and one says that reg_d_ready is set but never cleared (R-100), which is what DEC-010 specifies. |
| Expected | Join the five inputs in one named unused net in the top, so that lint is clean without a waiver, and record the reason for the NAM-08 and R-100 warnings in the lint folder. |
| Root-cause analysis | rtl/m_apb_tlul_bridge.sv:47 and rtl/m_apb_tlul_bridge.sv:70 |
| Evidence | rtl/m_apb_tlul_bridge.sv:47, :70, :71, :73, :75; rtl/m_tlul_if.sv:184-192 |
| Classification | RTL defect |
| Confidence | FACT |
| Severity | Low: A clean lint run makes a new warning visible, and the unused net adds no logic after synthesis. |
| Proposed action | Fix RTL: Join the five inputs in one named unused net in the top, so that lint is clean without a waiver, and record the reason for the NAM-08 and R-100 warnings in the lint folder. |
| Conclusion | Verilator báo 5 input không dùng, spec yêu cầu waiver nhưng thư mục lint trống. 9 cảnh báo rule check đều có lý do: 8 tên theo giao thức, 1 do DEC-010 quy định. |
| Engineer Confirmation | Fix RTL |
| Engineer | VLSI Technology |
| Date | 2026-12-26 |
| Resolution | The top joins i_apb_pprot[2], d_param, d_size, d_sink and d_user in the net w_unused; Verilator (-Wall) and slang (-Wextra) report 0 warnings without a waiver, for PARA_INTG_EN = 0 and 1. The reasons of the NAM-08, R-068 and R-100 warnings of the rule check are in lint/README.md. Results: verification/docs/test_results.md. Branch fix/BUG-001 |
| Status | Closed |

## 4. Closing rules

- `Fix RTL`: the bug closes when the Resolution names the commit and the run IDs of the test failing before and passing after the fix.
- `Fix SDC`, `Fix setup`: the bug closes when the Resolution names the commit and the run or report that is clean after the change.
- `Update document`: the bug closes when the Resolution names the document and its new revision.
- `Waive`: the bug closes when the Resolution names the waiver ID with its reason, risk and the condition that would reopen it.
- `Need more info`: the bug stays open; the Resolution states the question and to whom it was asked.
