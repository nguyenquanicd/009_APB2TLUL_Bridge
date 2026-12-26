# apb2tlul_bridge - Bug Report - spec_review

| Item | Value |
|---|---|
| Document | `bug_report/vlsit_apb2tlul_bridge_spec_review.md` |
| IP | apb2tlul_bridge |
| Top module and RTL baseline | `m_apb_tlul_bridge`, commit `654f01e` |
| Version | 1 |
| Date | 2026-12-26 |
| Author | Claude Opus 5.6 (AI) |
| Evidence documents | `review/vlsit_spec_2026-12-26.md`, `review/vlsit_impl_2026-12-26.md` |

**How to read this report.** It holds the bugs found by the step `spec_review`. Each bug has one table and appears in no other step report. The overall report in the `spec/` folder lists the bugs of all steps with their history. The author fills the analysis rows, writes `Pending` in `Engineer Confirmation` and leaves `Engineer`, `Date` and `Resolution` empty; only the engineer who decides fills them.

Allowed `Engineer Confirmation` values: `Pending` (author), `Fix RTL`, `Fix SDC`, `Fix setup`, `Update document`, `Waive`, `Need more info`.

Allowed `Classification` values: `RTL defect`, `Specification defect`, `Specification ambiguity`, `Constraint defect`, `Testbench defect`, `Tool or flow issue`, `Not a defect`.

Allowed `Status` values: `Open`, `Fixed - awaiting regression`, `Closed`.

## 1. Index

| Bug ID | Title | Severity | Classification | Proposed action | Engineer Confirmation | Status |
|---|---|---|---|---|---|---|
| BUG-001 | A response with a foreign d_source ends the transfer and shifts every later response | High | Specification defect | Update document | Fix RTL | Closed |
| BUG-002 | A legal PARA_SRC_ID fails behind an M:1 socket because upper source bits are lost | Medium | Specification defect | Update document | Update document | Closed |
| BUG-003 | No defined behaviour when only the requester, or only the bridge, is reset during a transfer | Medium | Specification ambiguity | Update document | Update document | Closed |
| BUG-004 | The target product and the constant-zero a_user contradict each other | High | Specification defect | Need more info | Fix RTL | Closed |
| BUG-005 | Protection is assigned to the fabric but the fabric gets no attribute to decide on | Medium | Specification defect | Update document | Fix RTL | Closed |
| BUG-006 | The application table promises a throughput the design does not have | Medium | Specification defect | Update document | Update document | Closed |
| BUG-007 | PARA_SRC_ID is truncated without a message; REQ-PARAM-001 is not implemented | Medium | Specification defect | Update document | Fix setup | Closed |
| BUG-008 | The timing contract has no number and names an SDC file that does not exist | Medium | Specification defect | Update document | Update document | Closed |
| BUG-009 | Two differences from REF-002 are not listed as deviations | Low | Specification defect | Update document | Update document | Closed |
| BUG-010 | Configuration table, references and decision states are out of date | Low | Specification defect | Update document | Update document | Closed |

## 2. Summary

| Item | Count |
|---|---|
| Bugs | 10 |
| Critical | 0 |
| High | 2 |
| Medium | 6 |
| Low | 2 |
| Pending confirmation | 0 |
| Engineer confirmed | 10 |
| Closed | 10 |

## 3. Bugs

### BUG-001 A response with a foreign d_source ends the transfer and shifts every later response

| Field | Value |
|---|---|
| ID | BUG-001 |
| Title | A response with a foreign d_source ends the transfer and shifts every later response |
| Source ID | vlsit_spec_2026-12-26.md#PB-01, vlsit_impl_2026-12-26.md#PB-01 |
| Found on | 2026-12-26 |
| Level | review |
| Found by | specification and RTL review |
| Testcase | not applicable |
| Seed | not applicable |
| Log | review/reference/spec_rtl_review_2026-12-26/extra_tests.txt:522 |
| Reproduction | Read A is accepted and waits in ENUM_ST_WAIT. One response with d_source different from PARA_SRC_ID arrives before the real response of A. The requester then starts read B, and the real response of A arrives after B is accepted. |
| Symptom | The foreign response satisfies w_resp_valid, so A ends with PSLVERR = 1 and both state machines return to idle while the device still owes the response of A. After B is accepted, the late response of A has the right source and opcode, so B completes with the data of A, PRDATA = data(A) and PSLVERR = 0. The response of B is then owed in the same way, so the error can repeat on later transfers. |
| Expected | REQ-FUNC-007 says a response that does not belong to the request is discarded, and REF-002 "Explicit Error Cases" says a host discards orphaned responses. Section 12 also claims that "the next transfer is independent" after ERR-005, which is not true here. |
| Root-cause analysis | spec/APB2TLUL_Bridge_Design_Specification.md:144 (REQ-ERR-005), implemented in rtl/m_tlul_if.sv:102 and rtl/m_tlul_if.sv:110 |
| Evidence | section 3 REQ-ERR-005 against REQ-FUNC-007; section 10.2 w_resp_valid; section 12 ERR-005; DEC-008 |
| Classification | Specification defect |
| Confidence | FACT (confirmed by simulation on 2026-12-26, test 1; the trigger needs a fabric or device fault, which ASM-002 excludes) |
| Severity | High: Silent wrong read data, or a write reported as good before the device answered it. The software sees one error and then trusts wrong values. |
| Proposed action | Update document: Decide in DEC-008: change REQ-ERR-005 so that a response with a foreign d_source is discarded and the bridge keeps waiting; keep PSLVERR for d_error and for a wrong d_opcode with the right source. Correct section 10.2, 12, TEST-008 and COV-002. |
| Conclusion | Response có d_source lạ làm transfer A kết thúc với PSLVERR trong khi thiết bị vẫn còn nợ response thật của A. Response đó đến trễ sẽ bị nhận nhầm là của transfer B: sai dữ liệu nhưng PSLVERR = 0. |
| Engineer Confirmation | Fix RTL |
| Engineer | VLSI Technology |
| Date | 2026-12-26 |
| Resolution | DEC-008 and REQ-ERR-005 changed: a response with a foreign d_source is discarded and the bridge keeps waiting. Changed: rtl/m_tlul_if.sv (source comparison moved from w_resp_err to w_resp_hit), the testbench, the assertion file, the specification and verification/docs/verificationREADME.md. Proof: runs R01 (before the fix, FAIL) and R02 (after the fix, PASS), R03 to R08, see bug_fix/BUG-001/results.txt. Commit 5c6eb61 on branch fix/BUG-001, not pushed. Open: synthesis, timing and CDC were not run |
| Status | Closed |

### BUG-002 A legal PARA_SRC_ID fails behind an M:1 socket because upper source bits are lost

| Field | Value |
|---|---|
| ID | BUG-002 |
| Title | A legal PARA_SRC_ID fails behind an M:1 socket because upper source bits are lost |
| Source ID | vlsit_spec_2026-12-26.md#PB-02 |
| Found on | 2026-12-26 |
| Level | review |
| Found by | specification and RTL review |
| Testcase | not applicable |
| Seed | not applicable |
| Log | review/reference/spec_rtl_review_2026-12-26/extra_tests.txt:558 |
| Reproduction | PARA_SRC_W = 8, PARA_SRC_ID = 128 or higher, and the bridge is one host of a 2:1 or wider TL-UL socket. With a 5:1 socket every value of 32 or higher is affected. |
| Symptom | REF-002 says the socket shifts a_source left, adds its sub-source bits, and shifts zeros into the top of d_source on the way back. The upper bits of PARA_SRC_ID are lost, d_source never equals PARA_SRC_ID, and REQ-ERR-005 turns every access into PSLVERR = 1. Update 2026-12-26, after the fix of BUG-001: the response is now discarded, so the access hangs instead of returning PSLVERR = 1 (simulated, bug_fix/BUG-001/results.txt). |
| Expected | REF-002 "Source ID requirements for host elements": hosts may only use the low bits of the identifier and cannot assume that all bits return. The specification should state that limit in section 8. |
| Root-cause analysis | spec/APB2TLUL_Bridge_Design_Specification.md:352 |
| Evidence | section 8 PARA_SRC_ID range 0 to 2^PARA_SRC_W - 1 with PARA_SRC_W = 8; REQ-ERR-005; REF-002 "Source ID growth" |
| Classification | Specification defect |
| Confidence | FACT (confirmed by simulation on 2026-12-26, test 3, with a 2:1 socket model that follows the rule quoted in REF-002; no real socket RTL was used) |
| Severity | Medium: Every access through the bridge fails for a parameter value that the specification calls legal. The default value 0 is not affected. |
| Proposed action | Update document: In section 8, add the dependency: PARA_SRC_ID shall fit in PARA_SRC_W minus the source bits that the fabric adds; recommend 0, because one outstanding request needs no identifier. |
| Conclusion | Socket M:1 dịch trái a_source và trả d_source với các bit cao bằng 0. PARA_SRC_ID dùng bit cao, dù "hợp lệ" theo mục 8, sẽ làm mọi truy cập trả PSLVERR. Giá trị mặc định 0 không bị ảnh hưởng. |
| Engineer Confirmation | Update document |
| Engineer | VLSI Technology |
| Date | 2026-12-26 |
| Resolution | Specification section 8 limits PARA_SRC_ID to PARA_SRC_W minus the source bits that the fabric adds and recommends 0; DEC-015 and DEP-003 added. No RTL change. The integrator checks the limit, the bridge cannot detect it. Branch fix/BUG-001 |
| Status | Closed |

### BUG-003 No defined behaviour when only the requester, or only the bridge, is reset during a transfer

| Field | Value |
|---|---|
| ID | BUG-003 |
| Title | No defined behaviour when only the requester, or only the bridge, is reset during a transfer |
| Source ID | vlsit_spec_2026-12-26.md#PB-03, vlsit_impl_2026-12-26.md#PB-02 |
| Found on | 2026-12-26 |
| Level | review |
| Found by | specification and RTL review |
| Testcase | not applicable |
| Seed | not applicable |
| Log | review/reference/spec_rtl_review_2026-12-26/extra_tests.txt:534 |
| Reproduction | A watchdog or a debug port resets the APB requester alone while the bridge waits for a response, or the bridge and requester are reset while the TL-UL device keeps an accepted request. |
| Symptom | Requester reset alone: the bridge stays in ENUM_ST_BUSY, a new Setup phase is not detected, and the late response completes the new transfer with old data and PSLVERR = 0; a new write is dropped but reported as good. Bridge reset alone: a requester still in its Access phase is never answered. Device not reset: its old response can answer the first new request. |
| Expected | The specification relies on DEP-002 (all three are reset together) but gives no check, no safe result and no recovery sequence. ERR-006 names the SoC watchdog as the only recovery, and that watchdog is the likely source of a partial reset. |
| Root-cause analysis | spec/APB2TLUL_Bridge_Design_Specification.md:724 (DEP-002), rtl/m_apb_if.sv:102 |
| Evidence | section 7.3; DEP-002; ASM-001; section 12 ERR-006; OI-002 |
| Classification | Specification ambiguity |
| Confidence | FACT (the lost write, PREADY with PSEL low, and the unanswered Access phase after a reset of the bridge alone were confirmed by simulation on 2026-12-26, test 2; the wrong read data and the device that is not reset follow from the state tables only; the trigger breaks DEP-002) |
| Severity | Medium: Silent loss of a write, wrong read data or a bus hang after a recovery reset, in exactly the situation the watchdog has to repair. |
| Proposed action | Update document: Make DEP-002 a mandatory integration requirement with the exact reset sequence, and add an assertion on PSEL falling before PREADY to the delivered checker. As an option for the designer: define an abort and drain behaviour in the RTL. |
| Conclusion | Nếu chỉ reset requester khi bridge đang BUSY, Setup mới không được nhận và response cũ hoàn tất transfer mới với PSLVERR = 0. Write mới bị mất mà vẫn báo thành công. Spec chỉ dựa vào DEP-002, không có cách phát hiện. |
| Engineer Confirmation | Update document |
| Engineer | VLSI Technology |
| Date | 2026-12-26 |
| Resolution | The designer confirmed that the SoC always resets the Requester, the bridge and the TL-UL side together. Section 7.3 makes this mandatory, with the reset sequence and the effect of each partial reset; DEP-002 and ERR-006 updated, DEC-016, SVA-011 and SVA-012 added. PSEL falling before PREADY was already reported by APB-02 and APB-03 of the checker; APB-15 was added for a reset of the bridge alone, which was not reported. An old response that arrives after a new request is not detectable at the ports. No RTL change. See bug_fix/BUG-003/results.txt. Branch fix/BUG-001 |
| Status | Closed |

### BUG-004 The target product and the constant-zero a_user contradict each other

| Field | Value |
|---|---|
| ID | BUG-004 |
| Title | The target product and the constant-zero a_user contradict each other |
| Source ID | vlsit_spec_2026-12-26.md#F-01 |
| Found on | 2026-12-26 |
| Level | review |
| Found by | specification and RTL review |
| Testcase | not applicable |
| Seed | not applicable |
| Log | not run |
| Reproduction | Read the locations named in Evidence |
| Symptom | FACT: sections 1.1, 1.2 and 1.4 name an OpenTitan-type fabric as the target, REF-002 says hosts and devices "must understand" a_user and that command and data integrity are checked by downstream consumers, and OI-001 admits that every access may return PSLVERR. OI-001 and TBD-001 are still open. INFERENCE: against devices with integrity checking enabled the bridge does not work at all, and an all-zero instr_type field may also be rejected. |
| Expected | Close OI-001 and TBD-001 with the real tl_a_user_t. Then either limit the scope in section 1 to fabrics without integrity, or require an external integrity generator at the TL-UL port, or add the generation as a feature. |
| Root-cause analysis | spec/APB2TLUL_Bridge_Design_Specification.md:727 (OI-001) and spec/APB2TLUL_Bridge_Design_Specification.md:50 |
| Evidence | section 1.1, 1.2, 1.4, DEC-004, OI-001, TBD-001, PARA_A_USER_W |
| Classification | Specification defect |
| Confidence | FACT and INFERENCE as marked in Symptom |
| Severity | High: The integrator then knows before integration which fabrics are supported, and the main use case is no longer an open risk. |
| Proposed action | Need more info: Close OI-001 and TBD-001 with the real tl_a_user_t. Then either limit the scope in section 1 to fabrics without integrity, or require an external integrity generator at the TL-UL port, or add the generation as a feature. |
| Conclusion | Spec nhắm tới SoC kiểu OpenTitan nhưng a_user luôn bằng 0. Thiết bị có kiểm tra integrity có thể trả lỗi cho mọi truy cập. OI-001 và TBD-001 vẫn mở nên chưa thể coi IP dùng được cho mục tiêu đã nêu. |
| Engineer Confirmation | Fix RTL |
| Engineer | VLSI Technology |
| Date | 2026-12-26 |
| Resolution | Engineer decision: generate the integrity in the RTL. New parameter PARA_INTG_EN (default 0) and module m_tlul_intg_gen: a_user carries instr_type, cmd_intg and data_intg in the OpenTitan layout, loaded into 14 flip-flops with channel A, no added cycle. DEC-017, REQ-FUNC-009, section 9.1; OI-001 and TBD-001 closed. Checked in two configurations against an independent model from the OpenTitan matrices (TL-20), and by 8 faulty copies. Limits: the response integrity in d_user is not checked and instr_type is always a data access. Results: verification/docs/test_results.md. Branch fix/BUG-001 |
| Status | Closed |

### BUG-005 Protection is assigned to the fabric but the fabric gets no attribute to decide on

| Field | Value |
|---|---|
| ID | BUG-005 |
| Title | Protection is assigned to the fabric but the fabric gets no attribute to decide on |
| Source ID | vlsit_spec_2026-12-26.md#F-02 |
| Found on | 2026-12-26 |
| Level | review |
| Found by | specification and RTL review |
| Testcase | not applicable |
| Seed | not applicable |
| Log | not run |
| Reproduction | Read the locations named in Evidence |
| Symptom | FACT: section 1.2 says protection is enforced by the TL-UL fabric, while DEC-007 drops PPROT and DEC-004 drives a_user to zero. Privileged, non-secure and instruction accesses look the same after the bridge, so the fabric can only treat the bridge as one host. The PPROT decision is recorded as "announced, not contested", not as confirmed. |
| Expected | State in section 18 that all accesses through the bridge share one privilege level, and require the integrator to filter PPROT before the bridge when that matters. Get an explicit confirmation of DEC-007. |
| Root-cause analysis | spec/APB2TLUL_Bridge_Design_Specification.md:65 and spec/APB2TLUL_Bridge_Design_Specification.md:715 |
| Evidence | section 1.2 and section 18 against DEC-007 and DEC-004 |
| Classification | Specification defect |
| Confidence | FACT |
| Severity | Medium: The security responsibility is then placed on a block that has the information to use it. |
| Proposed action | Update document: State in section 18 that all accesses through the bridge share one privilege level, and require the integrator to filter PPROT before the bridge when that matters. Get an explicit confirmation of DEC-007. |
| Conclusion | Spec nói fabric chịu trách nhiệm bảo vệ, nhưng PPROT bị bỏ và a_user bằng 0 nên fabric không phân biệt được truy cập đặc quyền hay không bảo mật. |
| Engineer Confirmation | Fix RTL |
| Engineer | VLSI Technology |
| Date | 2026-12-26 |
| Resolution | Engineer decision: one new asynchronous input from an outside control register selects ignore or filter PPROT, through a 2-FF synchronizer. i_ctrl_pprot_filter_en, m_ctrl_sync, PARA_PPROT_CHK (default: reject unprivileged and non-secure). DEC-018, REQ-ERR-006, REQ-CLK-002, sections 7.2 and 18. Checked by TEST-020, APB-16, the netlist check of the synchronizer and 9 faulty copies. The filter is off for the first two clock edges after reset. Existing integrations must connect the new input. Results: verification/docs/test_results.md. Branch fix/BUG-001 |
| Status | Closed |

### BUG-006 The application table promises a throughput the design does not have

| Field | Value |
|---|---|
| ID | BUG-006 |
| Title | The application table promises a throughput the design does not have |
| Source ID | vlsit_spec_2026-12-26.md#F-03 |
| Found on | 2026-12-26 |
| Level | review |
| Found by | specification and RTL review |
| Testcase | not applicable |
| Seed | not applicable |
| Log | not run |
| Reproduction | Read the locations named in Evidence |
| Symptom | FACT: FEAT-003 gives "2 cycles per APB transfer instead of 3" and FEAT-006 gives "1 transfer every 2 cycles at best". REQ-PERF-004 gives 4 cycles with a prompt device and 3 with a same-cycle response; 2 cycles apply only to a local error, which moves no data. The derived claims "50 percent longer" and "33 percent lower" have no matching calculation. |
| Expected | Replace the values with 4 cycles (3 with a same-cycle response) and compute the gain of early launch as 4 instead of 5 cycles, which is 25 percent longer without it. |
| Root-cause analysis | spec/APB2TLUL_Bridge_Design_Specification.md:85 and spec/APB2TLUL_Bridge_Design_Specification.md:88 against spec/APB2TLUL_Bridge_Design_Specification.md:152 |
| Evidence | section 1.4 FEAT-003 and FEAT-006 against REQ-PERF-004 and section 10.4 |
| Classification | Specification defect |
| Confidence | FACT |
| Severity | Medium: The numbers then agree with the hard requirement and the DMA bandwidth is not overestimated by a factor of two. |
| Proposed action | Update document: Replace the values with 4 cycles (3 with a same-cycle response) and compute the gain of early launch as 4 instead of 5 cycles, which is 25 percent longer without it. |
| Conclusion | Bảng ứng dụng ghi 2 chu kỳ mỗi transfer, nhưng REQ-PERF-004 là 4 chu kỳ (thiết bị nhanh) hoặc 3 (trả lời cùng chu kỳ). 2 chu kỳ chỉ đúng với lỗi cục bộ, không có dữ liệu nào được truyền. |
| Engineer Confirmation | Update document |
| Engineer | VLSI Technology |
| Date | 2026-12-26 |
| Resolution | Section 1.4: 4 cycles with a prompt device, 3 with a same-cycle response; 4 instead of 5 cycles, 25 percent longer without early launch; one idle cycle lowers the throughput by 20 percent. Results: verification/docs/test_results.md. Branch fix/BUG-001 |
| Status | Closed |

### BUG-007 PARA_SRC_ID is truncated without a message; REQ-PARAM-001 is not implemented

| Field | Value |
|---|---|
| ID | BUG-007 |
| Title | PARA_SRC_ID is truncated without a message; REQ-PARAM-001 is not implemented |
| Source ID | vlsit_spec_2026-12-26.md#F-04, vlsit_impl_2026-12-26.md#PB-03 |
| Found on | 2026-12-26 |
| Level | review |
| Found by | specification and RTL review |
| Testcase | not applicable |
| Seed | not applicable |
| Log | review/reference/spec_rtl_review_2026-12-26/extra_tests.txt:381 |
| Reproduction | Instantiate the bridge with a value outside section 8, for example PARA_SRC_ID = 256 with PARA_SRC_W = 8. |
| Symptom | PARA_SRC_ID[PARA_SRC_W-1:0] keeps the low bits only, so a_source becomes 0 and may equal the identifier of another host. The testbench truncates its own SRC constant in the same way, so the comparison still passes. No file of the repository checks any parameter range. |
| Expected | REQ-PARAM-001: an illegal value is reported at elaboration of the verification source set and is not silently clamped (section 8). |
| Root-cause analysis | spec/APB2TLUL_Bridge_Design_Specification.md:148 and spec/APB2TLUL_Bridge_Design_Specification.md:364; rtl/m_tlul_if.sv:110; no check in any verification file |
| Evidence | rtl/m_tlul_if.sv:110 and rtl/m_tlul_if.sv:128; verification/env/verificationtb_apb_tlul_bridge.sv:32 |
| Classification | Specification defect |
| Confidence | FACT (confirmed by elaboration and simulation on 2026-12-26, test 4) |
| Severity | Medium: A wrong source identifier in the SoC without any warning from lint, simulation or synthesis. |
| Proposed action | Update document: Add a checker module in verification/env, bound to the top, with one elaboration error per rule of section 8, and run TEST-014 on it. |
| Conclusion | PARA_SRC_ID bị cắt bit mà không có cảnh báo. Testbench cũng cắt giống RTL nên không phát hiện. Không file nào kiểm tra miền tham số, tức REQ-PARAM-001 chưa được hiện thực. |
| Engineer Confirmation | Fix setup |
| Engineer | VLSI Technology |
| Date | 2026-12-26 |
| Resolution | verification/env/apb_tlul_param_chk.sv reports every rule of section 8 at elaboration; the testbench instantiates it and apb_tlul_bind.sv binds it. make param: 7 legal and 12 illegal sets with Icarus Verilog and slang, 38 of 38 cases right. The RTL itself still truncates PARA_SRC_ID when the check is not attached. Results: verification/docs/test_results.md. Branch fix/BUG-001 |
| Status | Closed |

### BUG-008 The timing contract has no number and names an SDC file that does not exist

| Field | Value |
|---|---|
| ID | BUG-008 |
| Title | The timing contract has no number and names an SDC file that does not exist |
| Source ID | vlsit_spec_2026-12-26.md#F-05 |
| Found on | 2026-12-26 |
| Level | review |
| Found by | specification and RTL review |
| Testcase | not applicable |
| Seed | not applicable |
| Log | not run |
| Reproduction | Read the locations named in Evidence |
| Symptom | FACT: section 17.1.1 says m_apb_tlul_bridge.sdc is delivered with the RTL; the repository has no SDC file. Frequency, input delay, area and power are all TBD, while section 17.1.2 marks the APB input path into the channel A flops as critical. FACT: section 13 counts 105 flip-flops with 11 control bits; the register list of section 5.1 gives 103 with 9 control bits. |
| Expected | Deliver a template SDC with an example period and input delays, state a reference budget for the APB input path, and correct the count to 103 (30 address, 32 write data, 32 read data, 9 control). |
| Root-cause analysis | spec/APB2TLUL_Bridge_Design_Specification.md:622 and spec/APB2TLUL_Bridge_Design_Specification.md:508 |
| Evidence | section 17.1, 17.1.1, 17.1.2; OI-004; TBD-002; section 13 PPA-001 to PPA-003 |
| Classification | Specification defect |
| Confidence | FACT |
| Severity | Medium: A reader can then judge whether early launch is feasible in the target SoC, which is the main architecture choice of this IP. |
| Proposed action | Update document: Deliver a template SDC with an example period and input delays, state a reference budget for the APB input path, and correct the count to 103 (30 address, 32 write data, 32 read data, 9 control). |
| Conclusion | Spec nói có giao file SDC nhưng repo không có. Tần số, input delay, diện tích, công suất đều TBD. Số flip-flop ghi 105, đếm theo danh sách thanh ghi là 103. |
| Engineer Confirmation | Update document |
| Engineer | VLSI Technology |
| Date | 2026-12-26 |
| Resolution | Template sdc/m_apb_tlul_bridge.sdc with example values (5 ns, 50 percent external delay), reference budget and logic depth in section 17.1, count corrected to 105 flip-flops (103 plus the 2 synchronizer flip-flops), 119 with PARA_INTG_EN = 1, counted by Yosys. Not done: no timing tool or cell library was run, so the real frequency stays open as OI-004 and TBD-002. Results: verification/docs/test_results.md. Branch fix/BUG-001 |
| Status | Closed |

### BUG-009 Two differences from REF-002 are not listed as deviations

| Field | Value |
|---|---|
| ID | BUG-009 |
| Title | Two differences from REF-002 are not listed as deviations |
| Source ID | vlsit_spec_2026-12-26.md#F-06 |
| Found on | 2026-12-26 |
| Level | review |
| Found by | specification and RTL review |
| Testcase | not applicable |
| Seed | not applicable |
| Log | not run |
| Reproduction | Read the locations named in Evidence |
| Symptom | FACT: REF-002 says a host discards a response with the wrong opcode; the bridge ends the transfer with PSLVERR. Section 6.3 states that the bridge acts "as the OpenTitan hosts do" and mentions only orphan responses. FACT: d_size is not checked although REF-005 lists that rule; DEC-006 records it but section 2.3 does not call it a deviation. The choice itself is reasonable, because discarding a wrong opcode would hang a bridge without a timeout. |
| Expected | Add both differences with their reason to the Deviations column of section 2.3 and correct the sentence in section 6.3. |
| Root-cause analysis | spec/APB2TLUL_Bridge_Design_Specification.md:119 and spec/APB2TLUL_Bridge_Design_Specification.md:276 |
| Evidence | section 2.3 and section 6.3 against REF-002 "Explicit Error Cases" and REF-005 respSzEqReqSz |
| Classification | Specification defect |
| Confidence | FACT |
| Severity | Low: The compliance table is what an integrator reads first, so it must list every known difference. |
| Proposed action | Update document: Add both differences with their reason to the Deviations column of section 2.3 and correct the sentence in section 6.3. |
| Conclusion | REF-002 yêu cầu host bỏ qua response sai opcode, còn bridge trả PSLVERR. Lựa chọn này hợp lý nhưng chưa được ghi là deviation ở mục 2.3; việc không kiểm tra d_size cũng vậy. |
| Engineer Confirmation | Update document |
| Engineer | VLSI Technology |
| Date | 2026-12-26 |
| Resolution | Section 2.3 lists the deviations with their reasons (wrong opcode ends with PSLVERR, d_size and d_param not checked, d_user integrity not checked); section 6.3 corrected. Results: verification/docs/test_results.md. Branch fix/BUG-001 |
| Status | Closed |

### BUG-010 Configuration table, references and decision states are out of date

| Field | Value |
|---|---|
| ID | BUG-010 |
| Title | Configuration table, references and decision states are out of date |
| Source ID | vlsit_spec_2026-12-26.md#F-07 |
| Found on | 2026-12-26 |
| Level | review |
| Found by | specification and RTL review |
| Testcase | not applicable |
| Seed | not applicable |
| Log | not run |
| Reproduction | Read the locations named in Evidence |
| Symptom | FACT: sections 4 and 8 list FEAT-001 to FEAT-005 and leave out FEAT-006, which is "always present". Section 4 sends CFG-NARROW to TEST-002, but section 15.2 runs TEST-002 only in CFG-BASE and lists TEST-003 and TEST-019 for CFG-NARROW. The protocol references point to a folder outside the repository, so a public reader cannot open them. DEC-006 still ends with "confirm". spec/README.md says there are no waveform JSON sources, while nine exist. |
| Expected | Correct the two configuration tables and the test lists, replace the local paths by the public URLs with their commits, close DEC-006 and update spec/README.md. |
| Root-cause analysis | spec/APB2TLUL_Bridge_Design_Specification.md:163, spec/APB2TLUL_Bridge_Design_Specification.md:96 and spec/README.md:20 |
| Evidence | section 4, section 8, section 15.2, REF-001, REF-002, REF-005, DEC-006, OI-003, spec/README.md |
| Classification | Specification defect |
| Confidence | FACT |
| Severity | Low: The document then agrees with itself and every reference can be opened by its readers. |
| Proposed action | Update document: Correct the two configuration tables and the test lists, replace the local paths by the public URLs with their commits, close DEC-006 and update spec/README.md. |
| Conclusion | Bảng cấu hình thiếu FEAT-006, danh sách test của CFG-NARROW không khớp mục 15.2, link tài liệu chuẩn trỏ ra ngoài repo, DEC-006 còn chờ xác nhận, spec/README.md ghi sai số nguồn waveform. |
| Engineer Confirmation | Update document |
| Engineer | VLSI Technology |
| Date | 2026-12-26 |
| Resolution | Sections 4 and 8 and the test lists corrected, FEAT-006 to FEAT-008 included; references are public URLs with commits; DEC-006 closed; spec/README.md updated. Results: verification/docs/test_results.md. Branch fix/BUG-001 |
| Status | Closed |

## 4. Closing rules

- `Fix RTL`: the bug closes when the Resolution names the commit and the run IDs of the test failing before and passing after the fix.
- `Fix SDC`, `Fix setup`: the bug closes when the Resolution names the commit and the run or report that is clean after the change.
- `Update document`: the bug closes when the Resolution names the document and its new revision.
- `Waive`: the bug closes when the Resolution names the waiver ID with its reason, risk and the condition that would reopen it.
- `Need more info`: the bug stays open; the Resolution states the question and to whom it was asked.
