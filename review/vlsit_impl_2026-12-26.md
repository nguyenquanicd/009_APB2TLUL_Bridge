# Implementation review of `m_apb_tlul_bridge` (009_APB2TLUL_Bridge) - 2026-12-26

## 1. Summary

| Item | Value |
|---|---|
| Design | `m_apb_tlul_bridge`, repository commit `654f01e` |
| Specification | `spec/APB2TLUL_Bridge_Design_Specification.md`, version 0.1, Draft |
| Reviewer | Claude Opus 5.6 (AI) |
| Date | 2026-12-26 |
| Review items | 11 |
| Items with issues | 7 |
| Potential bugs | 3 |
| Findings | 6 |
| Critical | 0 |
| High | 2 |
| Medium | 2 |
| Low | 2 |
| Waivable | 0 |
| Fixable | 5 |
| Engineer confirmed | 0 |
| Pending confirmation | 9 |

The severity rows count the findings `F-NN` only; the potential bugs carry their own severity in section 3.

**EN.** The RTL implements the specified behaviour: every port, parameter, state transition, equation and cycle count that was checked agrees, and the existing regression passes in both configurations. The verdict is **Conditional** (score 3.41 of 5). Six additional tests were run after approval: they confirm PB-01, PB-02 and PB-03, and a formal proof of the section 5.4 invariants passes for a legal requester. The main functional risk (PB-01) comes from the specification. The main work is in verification: the delivered make flow does not compile (F-01), and coverage and several planned tests do not exist (F-02).

**VI.** RTL làm đúng spec: mọi port, tham số, chuyển trạng thái, công thức và số chu kỳ đã kiểm đều khớp, regression có sẵn pass ở cả hai cấu hình. Kết luận: **Conditional** (điểm 3.41/5). Đã chạy 6 test bổ sung sau khi được duyệt: xác nhận PB-01, PB-02, PB-03; các bất biến mục 5.4 được chứng minh formal với requester hợp lệ. Rủi ro chức năng chính (PB-01) xuất phát từ spec. Phần cần làm nhiều nhất là verification: luồng make không biên dịch được (F-01), chưa có coverage và thiếu nhiều test trong kế hoạch (F-02).

### Consistency matrix

25 of 31 requirements match with evidence, 4 are correct by reading but not verified, 1 mismatch, 1 not implemented. Source: [matrix.csv](reference/spec_rtl_review_2026-12-26/matrix.csv). Tests T0 to T8 and the checks APB, TL and CROSS are the names used in the testbench.

| Requirement | Module | RTL location | Test or property | Status | Comment |
|---|---|---|---|---|---|
| REQ-FUNC-001 | m_apb_if;m_tlul_if | rtl/m_apb_if.sv:69;rtl/m_tlul_if.sv:98 | T1;CROSS-03;TL-16 | match |  |
| REQ-FUNC-002 | m_apb_if;m_tlul_if | rtl/m_tlul_if.sv:119-128 | T1;CROSS-03;TL-18 | match |  |
| REQ-FUNC-003 | m_apb_if;m_tlul_if | rtl/m_tlul_if.sv:119;rtl/m_apb_if.sv:73 | T2;CROSS-03 | match |  |
| REQ-FUNC-004 | m_apb_if;m_tlul_if | rtl/m_tlul_if.sv:98 | TL-09 | match |  |
| REQ-FUNC-005 | m_tlul_if | rtl/m_tlul_if.sv:161-171 | T1;TL-08 | match | a_ready delay 0 to 3 only (F-02) |
| REQ-FUNC-006 | m_apb_if;m_tlul_if | rtl/m_tlul_if.sv:115;rtl/m_apb_if.sv:114-127 | CROSS-01 | match |  |
| REQ-FUNC-007 | m_tlul_if | rtl/m_tlul_if.sv:102-104 | T5 | match | foreign response in WAIT is not an orphan by section 10.1 (PB-01) |
| REQ-FUNC-008 | m_apb_if | rtl/m_apb_if.sv:69 | T6 | match |  |
| REQ-IF-001 | m_apb_tlul_bridge | rtl/m_apb_tlul_bridge.sv:42-52 | static cross-check | match |  |
| REQ-IF-002 | m_apb_tlul_bridge | rtl/m_apb_tlul_bridge.sv:54-76 | static cross-check | match |  |
| REQ-IF-003 | m_apb_if;m_tlul_if | rtl/m_apb_if.sv:86-88;rtl/m_tlul_if.sv:118-129 | none (TEST-017 missing) | not verified | correct by reading; F-02 |
| REQ-IF-004 | m_apb_if | rtl/m_apb_if.sv:114-127 | APB-08;APB-09;APB-13 | match | proved for a legal requester (additional test 6); fails when PSEL falls in BUSY (PB-02, confirmed) |
| REQ-IF-005 | m_tlul_if | rtl/m_tlul_if.sv:125-129 | TL-02;TL-17;TL-18 | match |  |
| REQ-IF-006 | m_tlul_if | rtl/m_tlul_if.sv:184-192 | TL-15;TL-19 | match |  |
| REQ-IF-007 | m_apb_tlul_bridge | rtl/m_apb_tlul_bridge.sv:92-147 | none (TEST-017 missing) | not verified | correct by reading; F-02 |
| REQ-ERR-001 | m_apb_if | rtl/m_apb_if.sv:73-77 | T2;CROSS-02 | match |  |
| REQ-ERR-002 | m_apb_if | rtl/m_apb_if.sv:73-77 | T3;CROSS-02 | match |  |
| REQ-ERR-003 | m_tlul_if | rtl/m_tlul_if.sv:109 | T4;CROSS-01 | match |  |
| REQ-ERR-004 | m_tlul_if | rtl/m_tlul_if.sv:108-109 | T4;CROSS-01 | match | delivered tests use two opcode values only (F-03); additional test 5 passes for all 7 wrong values |
| REQ-ERR-005 | m_tlul_if | rtl/m_tlul_if.sv:110 | T4;CROSS-01 | match | the requirement itself is unsafe (PB-01, confirmed); delivered tests flip one bit only (F-03); additional test 5 passes for all 255 wrong values |
| REQ-CLK-001 | m_apb_tlul_bridge | rtl/m_apb_tlul_bridge.sv:39 | none (no CDC run) | not verified | one clock by reading; F-02 |
| REQ-RESET-001 | m_apb_if;m_tlul_if | rtl/m_apb_if.sv:131-150;rtl/m_tlul_if.sv:175-206 | T0;T7;TL-19 | match |  |
| REQ-RESET-002 | m_apb_if;m_tlul_if | rtl/m_apb_if.sv:131-136;rtl/m_tlul_if.sv:175-180 | T7 | match | one state only (F-02) |
| REQ-PARAM-001 | m_tlul_if | rtl/m_tlul_if.sv:110 | additional test 4 | not implemented | 8 of 9 illegal values accepted silently (PB-03) |
| REQ-PERF-001 | m_apb_if;m_tlul_if | rtl/m_apb_if.sv:93-109 | T1 | match |  |
| REQ-PERF-002 | m_apb_if;m_tlul_if | rtl/m_tlul_if.sv:142-149 | T1 | match |  |
| REQ-PERF-003 | m_apb_if | rtl/m_apb_if.sv:99-100 | T2;T3;CROSS-02 | match |  |
| REQ-PERF-004 | m_apb_if | rtl/m_apb_if.sv:106 | T6 | match |  |
| REQ-RTL-001 | all | rtl/m_apb_if.sv:1;rtl/m_tlul_if.sv:1;rtl/m_apb_tlul_bridge.sv:1 | rule check, slang, Verilator (this review) | match | warnings in F-05 |
| REQ-VER-001 | verification source set | rtl/m_apb_tlul_bridge.sv:12 | 36 procedural checks | mismatch | tlul_assert of REF-005 is not bound (F-02) |
| REQ-DFT-001 | all | rtl/m_apb_if.sv:131-150;rtl/m_tlul_if.sv:175-206 | none (TEST-018 missing) | not verified | no latch, loop or clock gate by reading; F-02 |

### Checks repeated for this review

| Check | Tool | Result |
|---|---|---|
| Simulation, default and narrow, seed 1 with 400 and seed 7 with 2000 random transfers | Icarus Verilog | 4 of 4 pass, 0 assertion failures |
| Source set of `make verify` | Icarus Verilog | fails at elaboration (F-01) |
| Lint | slang | 0 errors, 0 warnings |
| Lint | Verilator 5.055 -Wall | 5 UNUSEDSIGNAL (F-05) |
| Rule check | vlsit_rtl_check.py | 0 errors, 9 warnings (F-05) |
| Ports and parameters against the specification | vlsit_crosscheck.py | 32 ports, 6 parameters, 0 mismatches |

### Additional tests, approved and run on 2026-12-26

| No. | Test | Result | Meaning |
|---|---|---|---|
| 1 | Foreign-source response in WAIT, then three more reads | FAIL as predicted | PB-01 confirmed: 3 of 3 later reads return the data of the read before, PSLVERR = 0. A copy with the proposed fix passes |
| 2 | PSEL drop in BUSY, then a new write; Access phase at reset release | FAIL as predicted | PB-02 confirmed: the write is reported good and never sent; PREADY high with PSEL low; no answer without Setup |
| 3 | 2:1 socket model, PARA_SRC_W = 8 | FAIL as predicted for 128 and 255, pass for 0 and 127 | Specification PB-02 confirmed |
| 4 | Nine illegal parameter values | 8 of 9 accepted without a message | PB-03 confirmed |
| 5 | All 255 wrong sources and 7 wrong opcodes, read and write; orphans with the right source | pass | The RTL compares every bit. Two mutants are detected here and missed by the delivered regression (F-03) |
| 6 | Formal: invariants of section 5.4, completion cause, no lost response, channel A stability | proved (abc pdr, unbounded); 20-cycle BMC pass | Three cover points reached; a deliberately false assertion fails, so the setup can detect errors |

Tool output: [extra_tests.txt](reference/spec_rtl_review_2026-12-26/extra_tests.txt).

Scorecard: [scorecard_impl.md](reference/spec_rtl_review_2026-12-26/scorecard_impl.md).

## 2. Review items

| Item | Title | Result | Related |
|---|---|---|---|
| RI-01 | APB state machine and Setup detection | issue | PB-02 |
| RI-02 | Legality check and local error | pass | none |
| RI-03 | Completion registers and read data | pass | none |
| RI-04 | TL-UL state machine and channel A | issue | F-06 |
| RI-05 | Response acceptance and check | issue | PB-01 |
| RI-06 | Reset | pass | F-02 |
| RI-07 | Parameters | issue | PB-03 |
| RI-08 | Ports, constants, hierarchy and output registers | issue | F-05 |
| RI-09 | Unused state encodings, latches, loops and clocking | pass | none |
| RI-10 | Verification environment | issue | F-01, F-02, F-03 |
| RI-11 | Delivered evidence | issue | F-04 |

### RI-01 APB state machine and Setup detection

- Scope: section 10.1, 5.3; REQ-FUNC-001, REQ-FUNC-008, REQ-IF-004, REQ-PERF-004
- RTL: `rtl/m_apb_if.sv:69-77`, `rtl/m_apb_if.sv:93-109`, `rtl/m_apb_if.sv:131-136`
- Behaviour: Reset puts the register in ENUM_ST_IDLE. w_setup needs idle, PSEL = 1 and PENABLE = 0, so it is a level check. A legal Setup goes to BUSY, an illegal one to DONE. BUSY leaves only on i_resp_valid. DONE always returns to IDLE after one cycle, so a Setup in the cycle after PREADY is taken with PSEL still high. In BUSY neither PSEL nor PENABLE is read, so an abort is not seen.
- Expected: The state table of section 10.1; it matches. The abort case is open in the specification.
- Result: `issue`
- Related: PB-02

### RI-02 Legality check and local error

- Scope: section 10.2; REQ-ERR-001, REQ-ERR-002, REQ-PERF-003
- RTL: `rtl/m_apb_if.sv:73-77`, `rtl/m_apb_if.sv:114-127`
- Behaviour: w_legal needs PADDR[1:0] = 0 and, for a write, PSTRB = 4'b1111. w_req_launch and w_local_err are exclusive, because both use w_setup with the opposite sense of w_legal. A local error loads PREADY = 1, PSLVERR = 1 and PRDATA = 0 at the Setup edge, and channel A does not load because i_req_launch is 0. PSTRB = 0 on a write is an error; on a read any strobe passes.
- Expected: PREADY with PSLVERR in the first Access cycle and no TL-UL request; it matches.
- Result: `pass`
- Related: none

### RI-03 Completion registers and read data

- Scope: section 6.2, 10.2; REQ-FUNC-006, REQ-PERF-001, REQ-PERF-002
- RTL: `rtl/m_apb_if.sv:86-88`, `rtl/m_apb_if.sv:114-127`, `rtl/m_apb_if.sv:140-150`, `rtl/m_tlul_if.sv:115`
- Behaviour: PREADY and PSLVERR default to 0 each cycle, so they last one cycle. In BUSY with a response, PSLVERR takes i_resp_err and PRDATA takes i_resp_rdata, which m_tlul_if already forces to 0 for writes and errors. PRDATA holds its value otherwise. A response in the acceptance cycle gives PREADY in the second Access cycle, a response one cycle later in the third.
- Expected: DEC-009 and section 10.3; it matches, and the regression passed for delays 0 to 3. The formal run proves one-cycle PREADY and no PREADY without a response or a local error.
- Result: `pass`
- Related: none

### RI-04 TL-UL state machine and channel A

- Scope: section 10.1; REQ-FUNC-002, REQ-FUNC-003, REQ-FUNC-004, REQ-FUNC-005
- RTL: `rtl/m_tlul_if.sv:98`, `rtl/m_tlul_if.sv:118-122`, `rtl/m_tlul_if.sv:135-171`, `rtl/m_tlul_if.sv:196-206`
- Behaviour: w_load needs the launch and ENUM_ST_IDLE. The payload loads once and holds. reg_a_valid is the registered copy of "next state is REQ", so it rises with the state and falls in the cycle after a_ready. While a_ready is low nothing changes, for any number of cycles. REQ goes to IDLE when the response comes with the acceptance, otherwise to WAIT. Because APB BUSY covers REQ and WAIT, no launch is lost in normal operation.
- Expected: Channel A stable until accepted and one outstanding request; it matches. Reads also load PWDATA.
- Result: `issue`
- Related: F-06

### RI-05 Response acceptance and check

- Scope: section 10.2; REQ-FUNC-007, REQ-ERR-003, REQ-ERR-004, REQ-ERR-005
- RTL: `rtl/m_tlul_if.sv:102-115`
- Behaviour: w_resp_hit is d_valid with d_ready in WAIT, or in REQ with a_ready. In IDLE, or in REQ without a_ready, d_valid has no effect. The error term joins d_error, a full 3-bit opcode comparison and a full-width source comparison. All three end the transfer, and the source is not part of w_resp_hit, so a foreign response in WAIT is consumed.
- Expected: The equations of section 10.2; the code matches them, and the specified behaviour itself is unsafe.
- Result: `issue`
- Related: PB-01

### RI-06 Reset

- Scope: section 7.3; REQ-RESET-001, REQ-RESET-002
- RTL: `rtl/m_apb_if.sv:131-150`, `rtl/m_tlul_if.sv:175-206`
- Behaviour: All 103 flip-flops are in five always_ff blocks with an asynchronous active-low reset to 0. During reset a_valid, d_ready, PREADY, PSLVERR, PRDATA, opcode, address and data are 0. d_ready is 1 after the first edge following release, before any request can be accepted. A transfer in progress is lost without a completion. The release is not synchronised in the IP, as DEP-002 states.
- Expected: Section 7.3; it matches. The regression covers a reset in one state of the transfer.
- Result: `pass`
- Related: F-02

### RI-07 Parameters

- Scope: section 8; REQ-PARAM-001
- RTL: `rtl/m_apb_tlul_bridge.sv:16-36`, `rtl/m_tlul_if.sv:110`, `rtl/m_tlul_if.sv:128`
- Behaviour: The static comparison shows 6 of 6 parameters with equal defaults. Widths follow the parameters without a fixed index: address is PARA_ADDR_W-2 bits plus two zeros, so 16 and 32 both work. The source constant is a part-select of a 32-bit value and drops upper bits without a message. No range check exists in the RTL or in the verification files.
- Expected: An illegal value is reported at elaboration.
- Result: `issue`
- Related: PB-03

### RI-08 Ports, constants, hierarchy and output registers

- Scope: section 6.2, 14.2; REQ-IF-001, REQ-IF-002, REQ-IF-003, REQ-IF-005, REQ-IF-006, REQ-IF-007, REQ-RTL-001
- RTL: `rtl/m_apb_tlul_bridge.sv:37-147`, `rtl/m_apb_if.sv:86-88`, `rtl/m_tlul_if.sv:117-129`
- Behaviour: The static comparison gives 32 of 32 ports with equal direction and width. The top has only wires and two instances. m_apb_if has no TL-UL port and m_tlul_if has no APB port. Every changing output is a direct copy of a register; param, size, mask, source and user are constants. Five inputs of the top drive nothing, as DEC-006 and DEC-007 say.
- Expected: Section 6.2 and DEC-005; it matches.
- Result: `issue`
- Related: F-05

### RI-09 Unused state encodings, latches, loops and clocking

- Scope: section 10.1, 16; REQ-CLK-001, REQ-DFT-001
- RTL: `rtl/m_apb_if.sv:93-109`, `rtl/m_tlul_if.sv:135-156`
- Behaviour: Both state machines have a default branch that returns 2'b11 to IDLE. Each always_comb assigns its outputs first, so there is no latch. All flip-flops use i_clk_core directly and no gate is on clock or reset. If an upset returned only one machine to IDLE, a launch could be lost and APB would wait; this needs a hardware fault, and section 18 assigns no safety goal.
- Expected: No latch, loop, gated clock or second domain; confirmed by reading, slang and the rule check.
- Result: `pass`
- Related: none

### RI-10 Verification environment

- Scope: section 15; REQ-VER-001, TEST-001 to TEST-019
- RTL: `rtl/m_apb_tlul_bridge.sv:12-149` under test; response path `rtl/m_tlul_if.sv:102-115`
- Behaviour: The testbench drives this RTL with a requester, a device model with 64 words and 36 procedural checks. Both configurations passed again with seed 1 and 400 transfers and with seed 7 and 2000 transfers. The stimulus injects only one wrong bit in source and opcode, never sends a foreign response while one is owed, and has no coverage. The delivered make target does not compile.
- Expected: The plan of section 15 with a flow that runs from a clean clone.
- Result: `issue`
- Related: F-01, F-02, F-03

### RI-11 Delivered evidence

- Scope: section 14.3, 15.4, 17; REQ-RTL-001, REQ-CLK-001
- RTL: `rtl/m_apb_tlul_bridge.sv:1-149`, `rtl/m_apb_if.sv:1-152`, `rtl/m_tlul_if.sv:1-208`
- Behaviour: The artefact scan finds no lint, CDC, SDC, synthesis or simulation result. The checks were therefore repeated for this review on the present RTL: slang 0 warnings, Verilator 5 unused inputs, rule check 0 errors, simulations pass. CDC, scan and synthesis tools were not run. For the CDC question the code has a single clock, so no crossing can exist inside the IP.
- Expected: Results stored with tool version and RTL hash.
- Result: `issue`
- Related: F-04

## 3. Potential bugs

### PB-01 The RTL accepts a foreign-source response as the end of the transfer; a later read can return old data

- Location: rtl/m_tlul_if.sv:102-110 and rtl/m_apb_if.sv:122-126
- Trigger: reg_fsm_tlul_current_state = ENUM_ST_WAIT for read A; a cycle with i_tlul_d_valid = 1 and i_tlul_d_source different from PARA_SRC_ID; then read B; then the real response of A after B is accepted.
- Behaviour: w_resp_hit does not look at i_tlul_d_source, so the foreign response moves both state machines to idle with w_resp_err = 1. For B, the late response of A satisfies w_resp_hit with the right source and opcode, w_resp_err = 0, and reg_prdata loads the data of A. PREADY = 1 with PSLVERR = 0.
- Expected: REQ-FUNC-007: a response that belongs to no accepted request has no effect. The code follows REQ-ERR-005 exactly, so the defect is in the specification and the RTL implements it.
- Impact: Silent wrong read data, or a write acknowledged by the response of another transfer.
- Severity: `High`
- Confidence: FACT (shown by the code and confirmed by simulation on 2026-12-26, test 1)
- Confirm: Done, test 1: the present RTL fails, reads 0x200, 0x300 and 0x400 return the data of the read before with PSLVERR = 0. A copy of the RTL with the proposed change passes the same test. The full regression was not run on that copy; test T4 and check CROSS-01 follow REQ-ERR-005 and must change with it.
- Verdict: `fix`
- Fix: After the decision on DEC-008, put the source comparison into w_resp_hit and remove it from w_resp_err. One comparator moves; no flip-flop is added.
- Why: A foreign response can no longer end the transfer, so no response is owed when the next request is accepted.
- Tiếng Việt: w_resp_hit không xét d_source, nên response lạ kết thúc transfer A. Response thật của A đến trễ sẽ hoàn tất transfer B với dữ liệu của A và PSLVERR = 0. RTL làm đúng REQ-ERR-005, lỗi nằm ở spec.

```systemverilog
// m_tlul_if.sv: a response with another source is not ours, so it is discarded (REQ-FUNC-007)
assign w_src_hit  = (i_tlul_d_source == PARA_SRC_ID[PARA_SRC_W-1:0]);
assign w_resp_hit = i_tlul_d_valid & reg_d_ready & w_src_hit &
                    (((reg_fsm_tlul_current_state == ENUM_ST_REQ) & i_tlul_a_ready) |
                     (reg_fsm_tlul_current_state == ENUM_ST_WAIT));
assign w_resp_err = i_tlul_d_error | (i_tlul_d_opcode != w_exp_opcode);
```

### PB-02 PSEL falling in ENUM_ST_BUSY is not detected and the late response completes the next transfer

- Location: rtl/m_apb_if.sv:69, rtl/m_apb_if.sv:102-105 and rtl/m_apb_if.sv:122-126
- Trigger: The requester is reset or aborts while the bridge is in ENUM_ST_BUSY. It then starts a new transfer before the old response arrives.
- Behaviour: w_setup needs ENUM_ST_IDLE, so the new Setup cycle is lost. The old response sets reg_pready = 1, and the requester, now in its Access phase, takes the old data with PSLVERR = 0; a new write is never sent. If PSEL is low when the response arrives, PREADY is high outside an Access cycle, against REQ-IF-004. A requester already in Access when the bridge leaves reset is never answered.
- Expected: REQ-IF-004 for PREADY, and no completion for a transfer that was not executed. DEP-002 and ASM-001 exclude the trigger, so it is outside the present contract.
- Impact: A lost write reported as good, wrong read data, or a hang after a partial reset.
- Severity: `Medium`
- Confidence: FACT (the lost write, PREADY with PSEL low and the unanswered Access phase were confirmed by simulation on 2026-12-26, test 2; the wrong read data is shown by the code only)
- Confirm: Done, test 2: the write to 0x200 completed with PSLVERR = 0 while the TL-UL request count stayed at 1, so it was never sent. PREADY was also high once with PSEL low, and an Access phase present at the release of the bridge reset had no answer in 60 cycles.
- Verdict: `fix`
- Fix: Keep the RTL and make DEP-002 mandatory with an assertion in the delivered checker, or let the designer approve an abort and drain state that answers a new Setup with PSLVERR until the old response is taken.
- Why: The first option finds the wrong reset connection in simulation; the second makes the bridge safe without the assumption.
- Tiếng Việt: Khi BUSY, RTL không kiểm tra PSEL. Setup mới bị bỏ lỡ và response cũ hoàn tất transfer mới với PSLVERR = 0. Điều kiện kích hoạt vi phạm DEP-002, nên cần quyết định: siết yêu cầu tích hợp hay thêm logic abort.

### PB-03 PARA_SRC_ID is truncated without a message; REQ-PARAM-001 is not implemented

- Location: rtl/m_tlul_if.sv:110 and rtl/m_tlul_if.sv:128; verification/env/verificationtb_apb_tlul_bridge.sv:32
- Trigger: Instantiate the bridge with a value outside section 8, for example PARA_SRC_ID = 256 with PARA_SRC_W = 8.
- Behaviour: PARA_SRC_ID[PARA_SRC_W-1:0] keeps the low bits only, so a_source becomes 0 and may equal the identifier of another host. The testbench truncates its own SRC constant in the same way, so the comparison still passes. No file of the repository checks any parameter range.
- Expected: REQ-PARAM-001: an illegal value is reported at elaboration of the verification source set and is not silently clamped (section 8).
- Impact: A wrong source identifier in the SoC without any warning from lint, simulation or synthesis.
- Severity: `Medium`
- Confidence: FACT (confirmed by elaboration and simulation on 2026-12-26, test 4)
- Confirm: Done, test 4: nine illegal values were tried. Eight pass slang without a message: PARA_ADDR_W = 12 and 40, PARA_SRC_W = 9, PARA_SRC_ID = 256, PARA_A_USER_W = 0 and 33, PARA_D_SINK_W = 5, PARA_D_USER_W = 33. Only PARA_SRC_W = 0 stops, on a reversed part-select and not on a check. The delivered testbench even reports TB PASS with the first four values.
- Verdict: `fix`
- Fix: Add a checker module in verification/env, bound to the top, with one elaboration error per rule of section 8, and run TEST-014 on it.
- Why: An illegal value then stops the elaboration of the verification source set, as the requirement asks.
- Tiếng Việt: PARA_SRC_ID bị cắt bit mà không có cảnh báo. Testbench cũng cắt giống RTL nên không phát hiện. Không file nào kiểm tra miền tham số, tức REQ-PARAM-001 chưa được hiện thực.

```systemverilog
// checker module, verification source set only
if ((PARA_SRC_W < 32'd1) || (PARA_SRC_W > 32'd8))   $error("PARA_SRC_W is outside 1 to 8");
if ((PARA_SRC_ID >> PARA_SRC_W) != 32'd0)            $error("PARA_SRC_ID does not fit PARA_SRC_W");
```

## 4. Findings

**Findings register.** The reviewer writes `Pending`; the engineer replaces it with one of `Fix RTL`, `Update document`, `Waive`, `Need more info` and fills Engineer, Date and Resolution.

| ID | Severity | Title | Evidence | Proposed verdict | Engineer Confirmation | Engineer | Date | Resolution |
|---|---|---|---|---|---|---|---|---|
| PB-01 | High | The RTL accepts a foreign-source response as the end of the transfer; a later read can return old data | rtl/m_tlul_if.sv:102-110 and rtl/m_apb_if.sv:122-126 | fix | Pending |  |  |  |
| PB-02 | Medium | PSEL falling in ENUM_ST_BUSY is not detected and the late response completes the next transfer | rtl/m_apb_if.sv:69, rtl/m_apb_if.sv:102-105 and rtl/m_apb_if.sv:122-126 | fix | Pending |  |  |  |
| PB-03 | Medium | PARA_SRC_ID is truncated without a message; REQ-PARAM-001 is not implemented | rtl/m_tlul_if.sv:110 and rtl/m_tlul_if.sv:128; verification/env/verificationtb_apb_tlul_bridge.sv:32 | fix | Pending |  |  |  |
| F-01 | High | The delivered simulation flow does not run | Makefile:22, Makefile:37-40; verification/env/verificationMakefile:85-96; README.md:89 | fix | Pending |  |  |  |
| F-02 | High | A large part of the verification plan does not exist | spec section 15.2, 15.3 against verification/env/verificationtb_apb_tlul_bridge.sv:356-510 | fix | Pending |  |  |  |
| F-03 | Medium | The fault stimulus is too narrow to detect several plausible RTL errors | verification/env/verificationtb_apb_tlul_bridge.sv:134-136, :422-442, :53 | fix | Pending |  |  |  |
| F-04 | Medium | The claimed results have no evidence in the repository | verification/docs/tests__sanityREADME.md:7-13; verification/docs/verificationREADME.md:58; spec/rtl_change_review.md:68-77; .gitignore:8 | fix | Pending |  |  |  |
| F-05 | Low | Five unused inputs give lint warnings and have no recorded handling | rtl/m_apb_tlul_bridge.sv:47, :70, :71, :73, :75; rtl/m_tlul_if.sv:184-192 | fix | Pending |  |  |  |
| F-06 | Low | Read requests carry PWDATA on a_data | rtl/m_tlul_if.sv:166-170; spec section 6.2 o_tlul_a_data | none | Pending |  |  |  |

### F-01 The delivered simulation flow does not run

- Severity: `High`
- Evidence: Makefile:22, Makefile:37-40; verification/env/verificationMakefile:85-96; README.md:89
- Assessment: FACT: the target verify compiles the testbench without the assertion module. The same source set stops in Icarus with "Unknown module type: apb_tlul_protocol_assertions" (reference/spec_rtl_review_2026-12-26/make_verify_equiv.txt). README.md tells the user to run make all, which the Makefile does not define. verificationMakefile uses paths such as verification/tb_apb_tlul_bridge.sv that no longer exist, and both Makefiles point to script folders of another computer. With the right file list the regression passes, so the defect is only in the flow.
- Verdict: `fix`
- Fix: Add the assertion file to TB_SRCS, add the targets all and sim-narrow, set the script folder by a variable without a personal default, remove verificationMakefile, and restore the file names tb_apb_tlul_bridge.sv and apb_tlul_protocol_assertions.sv.
- Why: A clean clone can then reproduce the result with one command, which is the basis for every later sign-off.
- Tiếng Việt: make verify thiếu file assertion nên không elaborate được. make all trong README không tồn tại. verificationMakefile trỏ tới các đường dẫn cũ. Khi biên dịch đủ file thì regression pass.

### F-02 A large part of the verification plan does not exist

- Severity: `High`
- Evidence: spec section 15.2, 15.3 against verification/env/verificationtb_apb_tlul_bridge.sv:356-510
- Assessment: FACT: there is no functional coverage at all (COV-001 to COV-005), although section 15.1 makes all bins an acceptance criterion. TEST-014 (parameters), TEST-016 CDC, TEST-017 (structure) and TEST-018 (scan rules) have no test or result. The sticky error-kind counters of DEC-009 are missing, and the OpenTitan tlul_assert of SVA-004 is replaced by own procedural checks. The delay ranges are 0 to 3 instead of 0 to 8 for a_ready and 0 to 6 for d_valid. Reset is applied in one state only instead of A1, A2 and A3 (TEST-012).
- Verdict: `fix`
- Fix: Implement the missing tests and coverage, or change section 15 to the plan that is really executed; extend cfg() to 0 to 8 and 0 to 6 cycles and loop the reset test over the three Access cycles.
- Why: Without this the statement "all requirements verified" has no evidence for 6 of the 31 requirements.
- Tiếng Việt: Không có functional coverage nào dù mục 15.1 coi đó là tiêu chí nghiệm thu. TEST-014, TEST-017, TEST-018 và phần CDC của TEST-016 chưa làm. Dải delay chỉ 0-3 thay vì 0-8 và 0-6. Reset chỉ thử ở một trạng thái.

### F-03 The fault stimulus is too narrow to detect several plausible RTL errors

- Severity: `Medium`
- Evidence: verification/env/verificationtb_apb_tlul_bridge.sv:134-136, :422-442, :53
- Assessment: FACT: a wrong d_source differs only in bit 0, and a wrong d_opcode is only 3'b000 or 3'b001. An RTL that compares one bit of each field passes the regression: two mutants, one per field, were run with the default configuration, seed 1 and 400 transfers on 2026-12-26, and both ended with TB PASS. The additional test 5, which sends all 255 wrong sources and all 7 wrong opcodes for reads and for writes, detects both mutants and passes on the present RTL. Every orphan has a wrong source and d_error = 1, never the right source. No foreign response is sent while a real one is owed, which is the case of PB-01. PSEL never falls before PREADY. PARA_A_USER_W, PARA_D_SINK_W and PARA_D_USER_W are never different from 1, and d_user, d_sink, d_param and PPROT are tied to 0.
- Verdict: `fix`
- Fix: Randomize the wrong source and opcode over all other values, send orphans with the right source, add the sequences of PB-01 and PB-02, toggle the unused inputs, and simulate wider user and sink ports.
- Why: Each comparison bit and each state condition of the response path is then needed for the tests to pass.
- Tiếng Việt: Lỗi d_source chỉ lật bit 0, d_opcode sai chỉ có 000 và 001, nên RTL chỉ so sánh 1 bit vẫn pass (đã chạy thử 2 mutant, regression đều báo PASS; test bổ sung 5 bắt được cả hai). Orphan luôn có source sai. Không có ca response lạ khi response thật còn nợ (PB-01).

### F-04 The claimed results have no evidence in the repository

- Severity: `Medium`
- Evidence: verification/docs/tests__sanityREADME.md:7-13; verification/docs/verificationREADME.md:58; spec/rtl_change_review.md:68-77; .gitignore:8
- Assessment: FACT: the documents claim lint logs, two simulation logs, a rule report and 15 detected mutations. The artefact scan finds no log; .gitignore excludes *.log, and the folders verification/tests/sanity and rule_fix_20261026 do not exist. There is no lint, CDC, SDC or synthesis result, and no mutation list. README.md describes folders that are missing, such as cdc, rdc, sdc and syn.
- Verdict: `fix`
- Fix: Store the results as text or Markdown files with tool version, command and RTL hash, add the mutation list, and correct README.md and the documents under verification/docs to the present structure.
- Why: A claim can then be checked against the RTL version it belongs to.
- Tiếng Việt: Tài liệu nói có log lint, log mô phỏng và 15 mutation đã bắt được, nhưng repo không có log nào vì .gitignore loại *.log. README mô tả các thư mục không tồn tại.

### F-05 Five unused inputs give lint warnings and have no recorded handling

- Severity: `Low`
- Evidence: rtl/m_apb_tlul_bridge.sv:47, :70, :71, :73, :75; rtl/m_tlul_if.sv:184-192
- Assessment: FACT: Verilator 5.055 with -Wall gives five UNUSEDSIGNAL warnings; slang gives none. Section 14.3 asks for a waiver, but the lint folder is empty. The rule check gives 0 errors and 9 warnings: eight are protocol names (NAM-08) and one says that reg_d_ready is set but never cleared (R-100), which is what DEC-010 specifies.
- Verdict: `fix`
- Fix: Join the five inputs in one named unused net in the top, so that lint is clean without a waiver, and record the reason for the NAM-08 and R-100 warnings in the lint folder.
- Why: A clean lint run makes a new warning visible, and the unused net adds no logic after synthesis.
- Tiếng Việt: Verilator báo 5 input không dùng, spec yêu cầu waiver nhưng thư mục lint trống. 9 cảnh báo rule check đều có lý do: 8 tên theo giao thức, 1 do DEC-010 quy định.

### F-06 Read requests carry PWDATA on a_data

- Severity: `Low`
- Evidence: rtl/m_tlul_if.sv:166-170; spec section 6.2 o_tlul_a_data
- Assessment: FACT: reg_a_data loads i_req_wdata for reads too, so a Get shows whatever the requester holds on PWDATA, often the previous write value, and up to 32 flip-flops switch without need. The port table says the device does not use a_data on a Get, so the behaviour is specified and protocol-legal. It is an option for lower power and less data exposure, not a defect.
- Verdict: `none`
- Tiếng Việt: Khi đọc, a_data vẫn nạp PWDATA nên lộ giá trị write trước đó và tốn chuyển mạch. Spec đã mô tả và giao thức cho phép, nên đây chỉ là gợi ý cải tiến.

## 5. Actions

| Action | Owner | Blocks sign-off |
|---|---|---|
| Move the source check into w_resp_hit after the decision on DEC-008 (PB-01) | RTL | yes |
| Repair the Makefile and file names (F-01) | verification | yes |
| Implement the missing tests, coverage and parameter check (F-02, F-03, PB-03) | verification | yes |
| Store evidence and correct README (F-04) | documentation | yes |
| Clean the unused-input warnings (F-05) | RTL | no |

## 6. Limits

- The market comparison was not done: no web search for commercial bridges was run, so no market score is given.
- The long 22-chapter form `REVIEW_<IP>.md` was not written; this dated report, the scorecard and the matrix replace it.
- Claims about real OpenTitan devices beyond REF-002 are marked INFERENCE; the source code of those devices was not read.
- The six additional tests were approved by the user and run on 2026-12-26; section 1 has the results. Their sources stay outside the repository in the review session folder, so they are not part of the delivered verification set.
- Test 2 did not simulate the case of old read data after a PSEL drop, nor a TL-UL device that keeps an old request over a reset. Test 3 uses a socket model written from REF-002, not a real socket RTL.
- The formal proof covers one configuration (PARA_ADDR_W = 16, PARA_SRC_W = 2, PARA_SRC_ID = 1), a legal APB requester and a reset only at the start. Two debug outputs for the state registers were added to a copy of the RTL; the logic is unchanged.
- CDC, scan, synthesis and timing tools were not run. The area figure of 103 flip-flops is a proxy counted from the RTL.
- Audit sample: the gate script picked the findings listed in audit_impl.json and audit_spec.json. They were re-read against the source by the same reviewer; an independent second reviewer has not judged them, so no false-positive rate is claimed.
