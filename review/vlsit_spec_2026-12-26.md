# Specification review of `m_apb_tlul_bridge` (009_APB2TLUL_Bridge) - 2026-12-26

## 1. Summary

| Item | Value |
|---|---|
| Design | `m_apb_tlul_bridge`, repository commit `654f01e` |
| Specification | `spec/APB2TLUL_Bridge_Design_Specification.md`, version 0.1, Draft |
| Reviewer | Claude Opus 5.6 (AI) |
| Date | 2026-12-26 |
| Review items | 14 |
| Items with issues | 9 |
| Potential bugs | 3 |
| Findings | 7 |
| Critical | 0 |
| High | 1 |
| Medium | 4 |
| Low | 2 |
| Waivable | 0 |
| Fixable | 7 |
| Engineer confirmed | 0 |
| Pending confirmation | 10 |

The severity rows count the findings `F-NN` only; the potential bugs carry their own severity in section 3.

**EN.** The specification is precise at cycle level: ports, state tables, equations and waveforms agree with each other, and all 31 requirements trace to a test. The verdict is **Conditional** (score 3.21 of 5). Three points must be decided first: a response with a foreign d_source makes the later reads return old data without an error (PB-01, confirmed by simulation); the named OpenTitan-type target may reject every request because a_user is always 0 (F-01); a partial reset during a transfer has no defined safe result (PB-03).

**VI.** Spec mô tả chính xác tới từng chu kỳ: port, bảng FSM, công thức và waveform khớp nhau, cả 31 requirement đều có test. Kết luận: **Conditional** (điểm 3.21/5). Cần quyết định trước ba điểm: response có d_source lạ làm các lần đọc sau trả dữ liệu cũ mà không báo lỗi (PB-01, đã xác nhận bằng mô phỏng); thiết bị kiểu OpenTitan có thể từ chối mọi request vì a_user luôn bằng 0 (F-01); reset một phần giữa transfer chưa có hành vi an toàn (PB-03).

Scorecard: [scorecard_spec.md](reference/spec_rtl_review_2026-12-26/scorecard_spec.md).

## 2. Review items

| Item | Title | Result | Related |
|---|---|---|---|
| RI-01 | Write and read mapping | pass | none |
| RI-02 | Channel A back-pressure and single outstanding request | pass | none |
| RI-03 | Response check and orphan responses | issue | PB-01, F-06 |
| RI-04 | Source identifier and fabric | issue | PB-02 |
| RI-05 | Local error for strobe and alignment | pass | none |
| RI-06 | Back-to-back transfers and latency | issue | F-03 |
| RI-07 | Reset, abort and hang | issue | PB-03 |
| RI-08 | Parameters | issue | F-04 |
| RI-09 | Fit to the target product | issue | F-01 |
| RI-10 | Protection attributes | issue | F-02 |
| RI-11 | Timing, area and SDC | issue | F-05 |
| RI-12 | Verification plan and traceability | issue | F-07 |
| RI-13 | Waveforms against the cycle table | pass | none |
| RI-14 | Ports, clock domain and DFT | pass | none |

### RI-01 Write and read mapping

- Scope: section 5.3, 6.3, 10.2; REQ-FUNC-001, REQ-FUNC-002, REQ-FUNC-003, REQ-FUNC-006
- Behaviour: In idle, PSEL = 1 with PENABLE = 0 captures the request at the end of the Setup cycle. A write with a full strobe gives PutFullData, a read gives Get, both with size 2 and full mask. In the first Access cycle channel A is valid. Read data returns only on an error-free read; writes and errors return 0. PSTRB on reads is ignored. Every step has a defined result.
- Expected: APB signals are valid from Setup and stable until PREADY (REF-001 3.1, 4.1), so one capture is enough.
- Result: `pass`
- Related: none

### RI-02 Channel A back-pressure and single outstanding request

- Scope: section 5.4, 6.3; REQ-FUNC-004, REQ-FUNC-005, REQ-IF-005, REQ-IF-006
- Behaviour: a_valid is set at the Setup edge and stays high with stable fields until a_ready is sampled high, for one or many cycles. The next Setup is accepted only after PREADY, so a second request cannot start. d_ready is 0 in reset and 1 from the first edge after release; a request cannot be waiting for a response in that first cycle.
- Expected: REF-005 pendingReqPerSrc and the stable-until-accepted rule of the TL-UL timing diagrams.
- Result: `pass`
- Related: none

### RI-03 Response check and orphan responses

- Scope: section 6.3, 10.1, 10.2, 12; REQ-FUNC-007, REQ-ERR-003, REQ-ERR-004, REQ-ERR-005
- Behaviour: A response counts in the wait state, or in the request state together with a_ready. In idle and before acceptance it is discarded. During the wait state any d_valid is taken, including one with a foreign d_source, which ends the transfer with PSLVERR. The specification does not say what happens to the real response that is still owed.
- Expected: A response that is not the answer of the current request must not end it (REQ-FUNC-007, REF-002).
- Result: `issue`
- Related: PB-01, F-06

### RI-04 Source identifier and fabric

- Scope: section 6.2, 8; PARA_SRC_W, PARA_SRC_ID
- Behaviour: a_source is the constant PARA_SRC_ID and d_source must be equal to it over all PARA_SRC_W bits. The legal range is every value that fits the width. Behind an M:1 socket REF-002 shifts the identifier left and returns zeros in the top bits, so a large value does not come back. The specification does not mention this limit.
- Expected: Hosts use only the low identifier bits (REF-002, host elements).
- Result: `issue`
- Related: PB-02

### RI-05 Local error for strobe and alignment

- Scope: section 6.3, 10.2, 12; REQ-ERR-001, REQ-ERR-002, REQ-PERF-003
- Behaviour: At the Setup edge a write with any strobe other than 4'b1111, including 0, or any access with PADDR[1:0] not 0, loads PREADY = 1, PSLVERR = 1 and PRDATA = 0, without a TL-UL request. The Access phase lasts one cycle and the next Setup follows directly. Both errors together give the same result, so no priority is needed.
- Expected: REF-001 3.4 allows PSLVERR on any transfer, and chapter 2 leaves unaligned addresses UNPREDICTABLE.
- Result: `pass`
- Related: none

### RI-06 Back-to-back transfers and latency

- Scope: section 1.4, 5.3, 10.3, 10.4, 13; REQ-FUNC-008, REQ-PERF-001, REQ-PERF-002, REQ-PERF-004
- Behaviour: Setup is detected by level, and the state machine is idle again in the cycle after PREADY, so PSEL may stay high. The interval is 4 cycles with a prompt device, 3 with a same-cycle response and 2 after a local error; Figure 6-4 agrees. The application table of section 1.4 gives 2 cycles per data transfer, which contradicts this.
- Expected: One set of numbers in all sections.
- Result: `issue`
- Related: F-03

### RI-07 Reset, abort and hang

- Scope: section 7.3, 12; REQ-RESET-001, REQ-RESET-002, ERR-006, DEC-003, DEP-002
- Behaviour: Reset clears every flip-flop asynchronously and abandons the transfer. A missing response makes the requester wait without limit by decision DEC-003. Recovery needs a reset of requester, bridge and device together. The behaviour for a reset of only one of them, or for PSEL falling before PREADY, is not defined.
- Expected: A defined and checkable recovery, because the bridge has no timeout.
- Result: `issue`
- Related: PB-03

### RI-08 Parameters

- Scope: section 8; REQ-PARAM-001
- Behaviour: Six parameters have a default and a range. The data width is fixed. An illegal value must be reported at elaboration of the verification source set and must not be clamped. The RTL file set alone has no obligation to report it, so the limit is invisible to a SoC that uses only the RTL.
- Expected: A check that reaches the integrator.
- Result: `issue`
- Related: F-04

### RI-09 Fit to the target product

- Scope: section 1, 2.3, 20; FEAT-001 to FEAT-006, DEC-004, OI-001, TBD-001
- Behaviour: The target is a microcontroller SoC with an OpenTitan-style fabric. The bridge sends a_user = 0 and ignores d_user, so it neither generates nor checks integrity. OI-001 says every access may then fail. The items have been open since the first version and no integration profile states which devices are supported.
- Expected: The named target must work with the default delivery.
- Result: `issue`
- Related: F-01

### RI-10 Protection attributes

- Scope: section 1.2, 18; DEC-007
- Behaviour: PPROT is an input that no logic reads, and no other output carries privilege, security or fetch information. Section 18 excludes access control and points to the fabric, which receives one constant source identifier for all accesses. The result for a non-secure access is the same as for a secure one.
- Expected: The block that has to enforce protection must receive the attribute.
- Result: `issue`
- Related: F-02

### RI-11 Timing, area and SDC

- Scope: section 13, 17; REQ-IF-003
- Behaviour: Outputs come from flip-flops. APB inputs pass the Setup detection and the legality check into about 63 payload enables in one cycle, and the TL-UL response passes the opcode and source comparison into the 32 read data flops. No frequency or input delay is given for either path, and the named SDC file is missing.
- Expected: A budget with numbers for the path the specification calls critical.
- Result: `issue`
- Related: F-05

### RI-12 Verification plan and traceability

- Scope: section 4, 15, 19; REQ-VER-001
- Behaviour: All 31 requirements trace to at least one test or property, and all 19 tests, 10 properties and 5 coverage items are defined once. The narrow configuration has two different test lists, and FEAT-006 is missing in both configuration tables. References to the standards point outside the repository.
- Expected: One consistent plan that a new reader can follow.
- Result: `issue`
- Related: F-07

### RI-13 Waveforms against the cycle table

- Scope: Figures 6-1 to 6-4, 10-1 to 10-3, 12-1, 12-2; section 10.3
- Behaviour: The sources of eight waveforms were read signal by signal: read, back-pressure, back-to-back, same-cycle response, reset, orphan, response error and local error. State changes, a_valid, PREADY and PRDATA agree with the state tables, and the intervals agree with section 10.4. The write figure was not dumped separately.
- Expected: Figures and tables describe the same cycles.
- Result: `pass`
- Related: none

### RI-14 Ports, clock domain and DFT

- Scope: section 6.2, 7, 14, 16; REQ-IF-001, REQ-IF-002, REQ-IF-004, REQ-IF-007, REQ-CLK-001, REQ-RTL-001, REQ-DFT-001
- Behaviour: The port table has 32 ports with width, reset value and sampling. One clock and one reset serve all logic, with release synchronised by the SoC. There is no memory, latch, clock gate or derived clock, and section 16 states each DFT exclusion. The unused inputs are named.
- Expected: A complete port contract and an explicit DFT position.
- Result: `pass`
- Related: none

## 3. Potential bugs

### PB-01 A response with a foreign d_source ends the transfer and shifts every later response

- Location: section 3 REQ-ERR-005 against REQ-FUNC-007; section 10.2 w_resp_valid; section 12 ERR-005; DEC-008
- Trigger: Read A is accepted and waits in ENUM_ST_WAIT. One response with d_source different from PARA_SRC_ID arrives before the real response of A. The requester then starts read B, and the real response of A arrives after B is accepted.
- Behaviour: The foreign response satisfies w_resp_valid, so A ends with PSLVERR = 1 and both state machines return to idle while the device still owes the response of A. After B is accepted, the late response of A has the right source and opcode, so B completes with the data of A, PRDATA = data(A) and PSLVERR = 0. The response of B is then owed in the same way, so the error can repeat on later transfers.
- Expected: REQ-FUNC-007 says a response that does not belong to the request is discarded, and REF-002 "Explicit Error Cases" says a host discards orphaned responses. Section 12 also claims that "the next transfer is independent" after ERR-005, which is not true here.
- Impact: Silent wrong read data, or a write reported as good before the device answered it. The software sees one error and then trusts wrong values.
- Severity: `High`
- Confidence: FACT (confirmed by simulation on 2026-12-26, test 1; the trigger needs a fabric or device fault, which ASM-002 excludes)
- Confirm: Done, test 1: after one foreign response in read 0x100, reads 0x200, 0x300 and 0x400 each returned the data of the read before with PSLVERR = 0. The error did not stop by itself. Keep the sequence as a regression test.
- Verdict: `fix`
- Fix: Decide in DEC-008: change REQ-ERR-005 so that a response with a foreign d_source is discarded and the bridge keeps waiting; keep PSLVERR for d_error and for a wrong d_opcode with the right source. Correct section 10.2, 12, TEST-008 and COV-002.
- Why: The transfer then ends only on its own response, so no response is left owed when the next request starts. The cost is that a device that corrupts its own source makes the bridge wait forever, which is the ERR-006 case already accepted in DEC-003.
- Tiếng Việt: Response có d_source lạ làm transfer A kết thúc với PSLVERR trong khi thiết bị vẫn còn nợ response thật của A. Response đó đến trễ sẽ bị nhận nhầm là của transfer B: sai dữ liệu nhưng PSLVERR = 0.

### PB-02 A legal PARA_SRC_ID fails behind an M:1 socket because upper source bits are lost

- Location: section 8 PARA_SRC_ID range 0 to 2^PARA_SRC_W - 1 with PARA_SRC_W = 8; REQ-ERR-005; REF-002 "Source ID growth"
- Trigger: PARA_SRC_W = 8, PARA_SRC_ID = 128 or higher, and the bridge is one host of a 2:1 or wider TL-UL socket. With a 5:1 socket every value of 32 or higher is affected.
- Behaviour: REF-002 says the socket shifts a_source left, adds its sub-source bits, and shifts zeros into the top of d_source on the way back. The upper bits of PARA_SRC_ID are lost, d_source never equals PARA_SRC_ID, and REQ-ERR-005 turns every access into PSLVERR = 1.
- Expected: REF-002 "Source ID requirements for host elements": hosts may only use the low bits of the identifier and cannot assume that all bits return. The specification should state that limit in section 8.
- Impact: Every access through the bridge fails for a parameter value that the specification calls legal. The default value 0 is not affected.
- Severity: `Medium`
- Confidence: FACT (confirmed by simulation on 2026-12-26, test 3, with a 2:1 socket model that follows the rule quoted in REF-002; no real socket RTL was used)
- Confirm: Done, test 3, PARA_SRC_W = 8: with PARA_SRC_ID = 128 and 255, 10 of 10 legal accesses returned PSLVERR = 1; with 0 and 127, and with 128 without the socket, 10 of 10 were good.
- Verdict: `fix`
- Fix: In section 8, add the dependency: PARA_SRC_ID shall fit in PARA_SRC_W minus the source bits that the fabric adds; recommend 0, because one outstanding request needs no identifier.
- Why: With only low bits used, the identifier survives the shift out and back, so the comparison of REQ-ERR-005 holds.
- Tiếng Việt: Socket M:1 dịch trái a_source và trả d_source với các bit cao bằng 0. PARA_SRC_ID dùng bit cao, dù "hợp lệ" theo mục 8, sẽ làm mọi truy cập trả PSLVERR. Giá trị mặc định 0 không bị ảnh hưởng.

### PB-03 No defined behaviour when only the requester, or only the bridge, is reset during a transfer

- Location: section 7.3; DEP-002; ASM-001; section 12 ERR-006; OI-002
- Trigger: A watchdog or a debug port resets the APB requester alone while the bridge waits for a response, or the bridge and requester are reset while the TL-UL device keeps an accepted request.
- Behaviour: Requester reset alone: the bridge stays in ENUM_ST_BUSY, a new Setup phase is not detected, and the late response completes the new transfer with old data and PSLVERR = 0; a new write is dropped but reported as good. Bridge reset alone: a requester still in its Access phase is never answered. Device not reset: its old response can answer the first new request.
- Expected: The specification relies on DEP-002 (all three are reset together) but gives no check, no safe result and no recovery sequence. ERR-006 names the SoC watchdog as the only recovery, and that watchdog is the likely source of a partial reset.
- Impact: Silent loss of a write, wrong read data or a bus hang after a recovery reset, in exactly the situation the watchdog has to repair.
- Severity: `Medium`
- Confidence: FACT (the lost write, PREADY with PSEL low, and the unanswered Access phase after a reset of the bridge alone were confirmed by simulation on 2026-12-26, test 2; the wrong read data and the device that is not reset follow from the state tables only; the trigger breaks DEP-002)
- Confirm: Done, test 2 (see implementation review PB-02). Integration assertion still to be added: PSEL does not fall before PREADY.
- Verdict: `fix`
- Fix: Make DEP-002 a mandatory integration requirement with the exact reset sequence, and add an assertion on PSEL falling before PREADY to the delivered checker. As an option for the designer: define an abort and drain behaviour in the RTL.
- Why: The integrator then has a rule that can be checked, and a wrong reset connection is found in simulation instead of on silicon.
- Tiếng Việt: Nếu chỉ reset requester khi bridge đang BUSY, Setup mới không được nhận và response cũ hoàn tất transfer mới với PSLVERR = 0. Write mới bị mất mà vẫn báo thành công. Spec chỉ dựa vào DEP-002, không có cách phát hiện.

## 4. Findings

**Findings register.** The reviewer writes `Pending`; the engineer replaces it with one of `Update specification`, `Fix RTL`, `Waive`, `Need more info` and fills Engineer, Date and Resolution.

| ID | Severity | Title | Evidence | Proposed verdict | Engineer Confirmation | Engineer | Date | Resolution |
|---|---|---|---|---|---|---|---|---|
| PB-01 | High | A response with a foreign d_source ends the transfer and shifts every later response | section 3 REQ-ERR-005 against REQ-FUNC-007; section 10.2 w_resp_valid; section 12 ERR-005; DEC-008 | fix | Pending |  |  |  |
| PB-02 | Medium | A legal PARA_SRC_ID fails behind an M:1 socket because upper source bits are lost | section 8 PARA_SRC_ID range 0 to 2^PARA_SRC_W - 1 with PARA_SRC_W = 8; REQ-ERR-005; REF-002 "Source ID growth" | fix | Pending |  |  |  |
| PB-03 | Medium | No defined behaviour when only the requester, or only the bridge, is reset during a transfer | section 7.3; DEP-002; ASM-001; section 12 ERR-006; OI-002 | fix | Pending |  |  |  |
| F-01 | High | The target product and the constant-zero a_user contradict each other | section 1.1, 1.2, 1.4, DEC-004, OI-001, TBD-001, PARA_A_USER_W | fix | Pending |  |  |  |
| F-02 | Medium | Protection is assigned to the fabric but the fabric gets no attribute to decide on | section 1.2 and section 18 against DEC-007 and DEC-004 | fix | Pending |  |  |  |
| F-03 | Medium | The application table promises a throughput the design does not have | section 1.4 FEAT-003 and FEAT-006 against REQ-PERF-004 and section 10.4 | fix | Pending |  |  |  |
| F-04 | Medium | An illegal parameter value is silent for anyone who uses only the RTL | section 8 last paragraph; REQ-PARAM-001 | fix | Pending |  |  |  |
| F-05 | Medium | The timing contract has no number and names an SDC file that does not exist | section 17.1, 17.1.1, 17.1.2; OI-004; TBD-002; section 13 PPA-001 to PPA-003 | fix | Pending |  |  |  |
| F-06 | Low | Two differences from REF-002 are not listed as deviations | section 2.3 and section 6.3 against REF-002 "Explicit Error Cases" and REF-005 respSzEqReqSz | fix | Pending |  |  |  |
| F-07 | Low | Configuration table, references and decision states are out of date | section 4, section 8, section 15.2, REF-001, REF-002, REF-005, DEC-006, OI-003, spec/README.md | fix | Pending |  |  |  |

### F-01 The target product and the constant-zero a_user contradict each other

- Severity: `High`
- Evidence: section 1.1, 1.2, 1.4, DEC-004, OI-001, TBD-001, PARA_A_USER_W
- Assessment: FACT: sections 1.1, 1.2 and 1.4 name an OpenTitan-type fabric as the target, REF-002 says hosts and devices "must understand" a_user and that command and data integrity are checked by downstream consumers, and OI-001 admits that every access may return PSLVERR. OI-001 and TBD-001 are still open. INFERENCE: against devices with integrity checking enabled the bridge does not work at all, and an all-zero instr_type field may also be rejected.
- Verdict: `fix`
- Fix: Close OI-001 and TBD-001 with the real tl_a_user_t. Then either limit the scope in section 1 to fabrics without integrity, or require an external integrity generator at the TL-UL port, or add the generation as a feature.
- Why: The integrator then knows before integration which fabrics are supported, and the main use case is no longer an open risk.
- Tiếng Việt: Spec nhắm tới SoC kiểu OpenTitan nhưng a_user luôn bằng 0. Thiết bị có kiểm tra integrity có thể trả lỗi cho mọi truy cập. OI-001 và TBD-001 vẫn mở nên chưa thể coi IP dùng được cho mục tiêu đã nêu.

### F-02 Protection is assigned to the fabric but the fabric gets no attribute to decide on

- Severity: `Medium`
- Evidence: section 1.2 and section 18 against DEC-007 and DEC-004
- Assessment: FACT: section 1.2 says protection is enforced by the TL-UL fabric, while DEC-007 drops PPROT and DEC-004 drives a_user to zero. Privileged, non-secure and instruction accesses look the same after the bridge, so the fabric can only treat the bridge as one host. The PPROT decision is recorded as "announced, not contested", not as confirmed.
- Verdict: `fix`
- Fix: State in section 18 that all accesses through the bridge share one privilege level, and require the integrator to filter PPROT before the bridge when that matters. Get an explicit confirmation of DEC-007.
- Why: The security responsibility is then placed on a block that has the information to use it.
- Tiếng Việt: Spec nói fabric chịu trách nhiệm bảo vệ, nhưng PPROT bị bỏ và a_user bằng 0 nên fabric không phân biệt được truy cập đặc quyền hay không bảo mật.

### F-03 The application table promises a throughput the design does not have

- Severity: `Medium`
- Evidence: section 1.4 FEAT-003 and FEAT-006 against REQ-PERF-004 and section 10.4
- Assessment: FACT: FEAT-003 gives "2 cycles per APB transfer instead of 3" and FEAT-006 gives "1 transfer every 2 cycles at best". REQ-PERF-004 gives 4 cycles with a prompt device and 3 with a same-cycle response; 2 cycles apply only to a local error, which moves no data. The derived claims "50 percent longer" and "33 percent lower" have no matching calculation.
- Verdict: `fix`
- Fix: Replace the values with 4 cycles (3 with a same-cycle response) and compute the gain of early launch as 4 instead of 5 cycles, which is 25 percent longer without it.
- Why: The numbers then agree with the hard requirement and the DMA bandwidth is not overestimated by a factor of two.
- Tiếng Việt: Bảng ứng dụng ghi 2 chu kỳ mỗi transfer, nhưng REQ-PERF-004 là 4 chu kỳ (thiết bị nhanh) hoặc 3 (trả lời cùng chu kỳ). 2 chu kỳ chỉ đúng với lỗi cục bộ, không có dữ liệu nào được truyền.

### F-04 An illegal parameter value is silent for anyone who uses only the RTL

- Severity: `Medium`
- Evidence: section 8 last paragraph; REQ-PARAM-001
- Assessment: FACT: the text requires that an illegal value "shall not be silently clamped", yet it places the check in the verification source set only. A SoC that compiles the three RTL files gets no message: PARA_SRC_ID = 256 with PARA_SRC_W = 8 becomes 0.
- Verdict: `fix`
- Fix: Require the parameter check to be delivered as a bindable checker module with its own file list entry, and name it in section 14 and section 15.
- Why: The integrator can then bind the same check in the SoC elaboration, and the synthesizable files stay unchanged.
- Tiếng Việt: Spec cấm âm thầm cắt giá trị tham số nhưng chỉ yêu cầu kiểm tra trong bộ verification. SoC chỉ biên dịch RTL sẽ không thấy cảnh báo nào.

### F-05 The timing contract has no number and names an SDC file that does not exist

- Severity: `Medium`
- Evidence: section 17.1, 17.1.1, 17.1.2; OI-004; TBD-002; section 13 PPA-001 to PPA-003
- Assessment: FACT: section 17.1.1 says m_apb_tlul_bridge.sdc is delivered with the RTL; the repository has no SDC file. Frequency, input delay, area and power are all TBD, while section 17.1.2 marks the APB input path into the channel A flops as critical. FACT: section 13 counts 105 flip-flops with 11 control bits; the register list of section 5.1 gives 103 with 9 control bits.
- Verdict: `fix`
- Fix: Deliver a template SDC with an example period and input delays, state a reference budget for the APB input path, and correct the count to 103 (30 address, 32 write data, 32 read data, 9 control).
- Why: A reader can then judge whether early launch is feasible in the target SoC, which is the main architecture choice of this IP.
- Tiếng Việt: Spec nói có giao file SDC nhưng repo không có. Tần số, input delay, diện tích, công suất đều TBD. Số flip-flop ghi 105, đếm theo danh sách thanh ghi là 103.

### F-06 Two differences from REF-002 are not listed as deviations

- Severity: `Low`
- Evidence: section 2.3 and section 6.3 against REF-002 "Explicit Error Cases" and REF-005 respSzEqReqSz
- Assessment: FACT: REF-002 says a host discards a response with the wrong opcode; the bridge ends the transfer with PSLVERR. Section 6.3 states that the bridge acts "as the OpenTitan hosts do" and mentions only orphan responses. FACT: d_size is not checked although REF-005 lists that rule; DEC-006 records it but section 2.3 does not call it a deviation. The choice itself is reasonable, because discarding a wrong opcode would hang a bridge without a timeout.
- Verdict: `fix`
- Fix: Add both differences with their reason to the Deviations column of section 2.3 and correct the sentence in section 6.3.
- Why: The compliance table is what an integrator reads first, so it must list every known difference.
- Tiếng Việt: REF-002 yêu cầu host bỏ qua response sai opcode, còn bridge trả PSLVERR. Lựa chọn này hợp lý nhưng chưa được ghi là deviation ở mục 2.3; việc không kiểm tra d_size cũng vậy.

### F-07 Configuration table, references and decision states are out of date

- Severity: `Low`
- Evidence: section 4, section 8, section 15.2, REF-001, REF-002, REF-005, DEC-006, OI-003, spec/README.md
- Assessment: FACT: sections 4 and 8 list FEAT-001 to FEAT-005 and leave out FEAT-006, which is "always present". Section 4 sends CFG-NARROW to TEST-002, but section 15.2 runs TEST-002 only in CFG-BASE and lists TEST-003 and TEST-019 for CFG-NARROW. The protocol references point to a folder outside the repository, so a public reader cannot open them. DEC-006 still ends with "confirm". spec/README.md says there are no waveform JSON sources, while nine exist.
- Verdict: `fix`
- Fix: Correct the two configuration tables and the test lists, replace the local paths by the public URLs with their commits, close DEC-006 and update spec/README.md.
- Why: The document then agrees with itself and every reference can be opened by its readers.
- Tiếng Việt: Bảng cấu hình thiếu FEAT-006, danh sách test của CFG-NARROW không khớp mục 15.2, link tài liệu chuẩn trỏ ra ngoài repo, DEC-006 còn chờ xác nhận, spec/README.md ghi sai số nguồn waveform.

## 5. Actions

| Action | Owner | Blocks sign-off |
|---|---|---|
| Decide DEC-008 for a foreign d_source (PB-01) | specification | yes |
| Close OI-001 and TBD-001, fix the scope (F-01) | specification / SoC | yes |
| Limit PARA_SRC_ID and define the reset sequence (PB-02, PB-03) | specification / SoC | yes |
| Correct section 1.4, 2.3, 4, 8, 13, 17 and 18 (F-02 to F-07) | specification | no |

## 6. Limits

- The market comparison was not done: no web search for commercial bridges was run, so no market score is given.
- The long 22-chapter form `REVIEW_<IP>.md` was not written; this dated report, the scorecard and the matrix replace it.
- Claims about real OpenTitan devices beyond REF-002 are marked INFERENCE; the source code of those devices was not read.
- Clause texts of REF-001 (APB) were not re-read in this review; the APB statements rely on the citations of the specification.
