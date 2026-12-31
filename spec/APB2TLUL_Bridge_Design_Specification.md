---
document_type: asic_ip_design_specification
document_id: "VLSIT-APB-TLUL-BRIDGE-SPEC"
title: "APB4 to TL-UL Bridge Design Specification"
ip_name: "m_apb_tlul_bridge"
version: "0.2"
status: "Draft"
language: "SystemVerilog IEEE 1800-2017"
rtl_rules: "VLSIT_RTL_Design_Rule.md"
csr_spec: "Not required (no software-visible registers)"
---

# APB4 to TL-UL Bridge Design Specification

> **Purpose:** Normative design contract for architecture, RTL, verification, DFT, and physical integration of this IP.
>
> Requirement terms: **shall** = mandatory and testable; **should** = recommended; **may** = optional. Every mandatory requirement has a stable REQ-<AREA>-<NNN> identifier and a verification method. Decisions agreed with the designer on 2026-10-18 are recorded in section 20.
>
> **Important limitation, read first:** the bridge accepts **only full-strobe writes (PSTRB = 4'b1111) and word-aligned addresses (PADDR[1:0] = 2'b00)**. A write with any other PSTRB value, and any access with a misaligned address, completes with PSLVERR = 1 and **no** TL-UL request is issued (DEC-001, REQ-ERR-001, REQ-ERR-002). Software that needs byte or half-word writes must use a different bridge.

## Document map

1. [Purpose, scope, and product context](#1-purpose-scope-and-product-context)
2. [Normative references and precedence](#2-normative-references-and-precedence)
3. [Requirements and traceability](#3-requirements-and-traceability)
4. [Features and configurations](#4-features-and-configurations)
5. [Architecture](#5-architecture)
6. [External interfaces and ports](#6-external-interfaces-and-ports)
7. [Clock, reset, and power](#7-clock-reset-and-power)
8. [Parameters and elaboration configurations](#8-parameters-and-elaboration-configurations)
9. [Data representation and arithmetic](#9-data-representation-and-arithmetic)
10. [Detailed functional behavior](#10-detailed-functional-behavior)
11. [Register and programming model](#11-register-and-programming-model)
12. [Error handling and recovery](#12-error-handling-and-recovery)
13. [Performance, power, and area](#13-performance-power-and-area)
14. [RTL implementation contract](#14-rtl-implementation-contract)
15. [Verification specification](#15-verification-specification)
16. [DFT and testability](#16-dft-and-testability)
17. [Physical design and timing integration](#17-physical-design-and-timing-integration)
18. [Security, safety, and reliability](#18-security-safety-and-reliability)
19. [Requirement-to-verification traceability](#19-requirement-to-verification-traceability)
20. [Assumptions, dependencies, and decisions](#20-assumptions-dependencies-and-decisions)
21. [Glossary](#21-glossary)
22. [References used to shape this template](#22-references-used-to-shape-this-template)

## 1. Purpose, scope, and product context

### 1.1 Purpose and scope

The bridge lets one APB4 Requester (for example a peripheral subsystem or a debug port) access a TL-UL fabric or device of the OpenTitan type. It is an APB4 Completer on one side and a TL-UL host (manager) on the other. Each APB transfer becomes one TL-UL request, and the TL-UL response becomes the APB completion.

The design goals are low latency and clean timing: the TL-UL request is launched from flip-flops in the first APB access cycle (see "early launch" in section 5.3), every output that changes toward either bus comes directly from a flip-flop, there is one clock domain with one synchronized control input, and the APB-facing logic and the TL-UL-facing logic are in separate modules.

**Included:** APB4 Completer port; TL-UL host port (32-bit data, OpenTitan profile); one outstanding request; full-strobe writes (PutFullData) and word reads (Get); back-to-back transfers with PSEL held high; error mapping to PSLVERR; an optional PPROT filter that an external register switches on; optional generation of the OpenTitan bus integrity in a_user; one clock domain and one reset.

**Excluded:** partial writes (any PSTRB other than 4'b1111); byte or half-word accesses; TL-UL bursts and multiple outstanding requests; the TL-UL-to-APB direction; checking of the TL-UL response integrity (d_user); a response timeout (the SoC watchdog handles a device that never responds, DEC-003); address decoding; protection by address; clock-domain crossing of the buses; software-visible registers.

### 1.2 Deployment assumptions

| Item | Specification |
|---|---|
| Target SoC / product class | Microcontroller-class SoC with an OpenTitan-style TL-UL interconnect and an APB4 peripheral subsystem |
| Technology / library assumptions | Synchronous digital standard-cell flow; no memories and no ICGs; one library cell, the 2-FF synchronizer VLSIT_CELL_SYNC_2FF_RN |
| Operating modes and workload | Low-rate control accesses with low latency; no streaming traffic |
| Security / privilege context | The PPROT filter of the bridge is the only place that sees PPROT; the TL-UL side sees every access of the bridge as one host with one privilege level (section 18) |
| External dependencies | A protocol-compliant APB Requester; a TL-UL device or crossbar that returns exactly one response per request; a reset controller (DEP-001, DEP-002) |

### 1.3 Feature summary

| Feature ID | Feature | Required / optional | Configuration condition | Requirements |
|---|---|---|---|---|
| FEAT-001 | APB4 full-strobe write to TL-UL PutFullData | Required | Always present | REQ-FUNC-002 |
| FEAT-002 | APB4 read to TL-UL Get | Required | Always present | REQ-FUNC-003 |
| FEAT-003 | Early launch of the TL-UL request from flip-flops | Required | Always present | REQ-FUNC-001, REQ-PERF-001 |
| FEAT-004 | Local error response for unsupported strobe or misaligned address | Required | Always present | REQ-ERR-001, REQ-ERR-002 |
| FEAT-005 | TL-UL response checking and error mapping | Required | Always present | REQ-ERR-003 to REQ-ERR-005 |
| FEAT-006 | Back-to-back APB transfers with PSEL held high | Required | Always present | REQ-FUNC-008, REQ-PERF-004 |
| FEAT-007 | PPROT filter, switched on by an asynchronous control input | Required | Always present; PARA_PPROT_CHK selects the checks | REQ-ERR-006, REQ-CLK-002 |
| FEAT-008 | Generation of the OpenTitan command and data integrity in a_user | Optional | PARA_INTG_EN = 1 | REQ-FUNC-009 |

### 1.4 Real-world applications of the features

| Feature ID | Real-world application (named system, example product) | What the application needs from the feature | Typical values | Consequence if missing or wrong | Requirements | Source |
|---|---|---|---|---|---|---|
| FEAT-001 | A legacy APB master such as a DMA or a debug module that writes registers of TL-UL peripherals (UART, GPIO, timer) of an OpenTitan-style SoC | A full 32-bit APB write becomes one TL-UL PutFullData request | 32-bit write, 1 request per write | A configuration write is lost and the peripheral stays in the reset mode | REQ-FUNC-002 | User confirmed 2026-11-02 (ASM-006) |
| FEAT-002 | Polling of a TL-UL status register by the same APB master | An APB read becomes a TL-UL Get and the data returns on PRDATA | 32-bit read, latency below 8 cycles | The master reads a stale status and times the next step wrongly | REQ-FUNC-003 | User confirmed 2026-11-02 (ASM-006) |
| FEAT-003 | A register initialization sequence of 200 writes at start-up | The TL-UL request leaves from flip-flops in the cycle after the APB setup, so the access takes fewer cycles | 4 cycles per APB transfer with a prompt device instead of 5 | The start-up takes 25 percent longer | REQ-FUNC-001, REQ-PERF-001 | User confirmed 2026-11-02 (ASM-006) |
| FEAT-004 | A secure element where a partial write to a register must be refused and not half executed | A write with a partial strobe or a misaligned address is answered with an error without a TL-UL request | Strobe other than 4'b1111 or address bits [1:0] not 0 give PSLVERR | A partial write changes bytes the software did not intend to change | REQ-ERR-001, REQ-ERR-002 | User confirmed 2026-11-02 (ASM-006) |
| FEAT-005 | A fault-tolerant controller that has to see an error answer of a peripheral | The TL-UL response is checked and an error is mapped to PSLVERR | 1 PSLVERR per error response, 1 check per response | A failed access is reported to the software as good | REQ-ERR-003 to REQ-ERR-005 | User confirmed 2026-11-02 (ASM-006) |
| FEAT-006 | A DMA that writes a long list of registers, one transfer after another with PSEL held | Transfers follow each other without an idle cycle | 1 transfer every 4 cycles with a prompt device, every 3 cycles with a same-cycle response; 0 idle cycles between transfers | One idle cycle per transfer lowers the throughput with a prompt device by 20 percent | REQ-FUNC-008, REQ-PERF-004 | User confirmed 2026-11-02 (ASM-006) |
| FEAT-007 | An APB port that a debug module and a CPU in user mode share, in front of system registers | Unprivileged or non-secure accesses are refused before they reach the TL-UL fabric, and the check can be switched off for bring-up | 1 control bit in an external register; effective 2 clock edges after it changes | User code changes a system register, because the TL-UL side cannot see PPROT | REQ-ERR-006 | Requested by the user 2026-12-26 (DEC-018) |
| FEAT-008 | An OpenTitan-type SoC whose devices check the bus integrity | Every request carries the right cmd_intg and data_intg | 7 + 7 check bits, 23-bit a_user | Every access is answered with d_error | REQ-FUNC-009 | Requested by the user 2026-12-26 (DEC-017) |

## 2. Normative references and precedence

### 2.1 Normative references

| Ref ID | Document and revision | Applicable clauses | Authority / notes |
|---|---|---|---|
| REF-001 | Arm AMBA APB Protocol Specification, IHI 0024 Issue D (ID041221), APB4 signal set ([IHI 0024 Issue D](https://developer.arm.com/documentation/ihi0024/d/); licensed by Arm, not redistributed) | Chapter 2 signals; 3.1 write transfers; 3.2 write strobes; 3.3 read transfers; 3.4 error response; 4.1 operating states; Appendix A signal validity | Protocol authority for APB4. Issue D covers APB2 to APB5; only the Issue C (APB4) signals PPROT and PSTRB are used |
| REF-002 | OpenTitan TL-UL bus specification, lowRISC/opentitan commit ee5f4a1 ([README.md](https://github.com/lowRISC/opentitan/blob/ee5f4a1/hw/ip/tlul/README.md)) | Signals; usage of source, opcode, size and mask; explicit error cases; timing diagrams | Protocol authority for the TL-UL profile |
| REF-003 | VLSIT RTL Design Rules v2, VLSIT_RTL_Design_Rule.md | All applicable rules | Mandatory RTL coding, hierarchy, reset, CDC and naming baseline |
| REF-004 | IEEE 1800-2017 SystemVerilog | Synthesizable subset | Subject to REF-003 and the selected frontend |
| REF-005 | OpenTitan TL-UL protocol checker, lowRISC/opentitan commit f6298b3 ([TlulProtocolChecker.md](https://github.com/lowRISC/opentitan/blob/f6298b3/hw/ip/tlul/doc/TlulProtocolChecker.md)) | Channel A and channel D checks | Source of the protocol assertions of section 15 |
| REF-006 | SiFive TileLink Specification 1.7.1 | Sections 4.6, 5.4, 6.2 | Base protocol of REF-002; not downloaded, see OI-003 |
| REF-007 | OpenTitan TL-UL package and integrity encoders, lowRISC/opentitan commit 33741b2 ([tlul_pkg.sv](https://github.com/lowRISC/opentitan/blob/33741b2936d0e9f2f9b5394cabd9daf6dc861fe0/hw/ip/tlul/rtl/tlul_pkg.sv), `tlul_cmd_intg_gen.sv` in the same folder, and `prim_secded_inv_39_32_enc.sv` and `prim_secded_inv_64_57_enc.sv` in `hw/ip/prim/rtl`) | tl_a_user_t, tl_h2d_cmd_intg_t, the two parity matrices | Authority for the a_user layout and the integrity codes (REQ-FUNC-009) |

### 2.2 Source-of-truth and conflict handling

1. The selected external protocol revision defines protocol behavior for the declared interface profile.
2. Approved product requirements and decisions (section 20) define product-specific behavior.
3. This specification defines the IP contract and shall stay consistent with REF-001, REF-002 and REF-003.
4. REF-003 is the mandatory RTL coding baseline. A conflict is resolved by revising the requirement, not by a local RTL exception.
5. The IP has no registers, so no CSR workbook exists (section 11).
6. The protocol revisions, roles and signal subsets are recorded in section 2.3 and section 6. No signal outside the selected profile is included.
7. Conflicts are resolved by an explicit product decision recorded in section 20.
8. Naming rule (rule R-026): the default naming rule of the skill `vlsit-rtl-generator`, `VLSIT_RTL_Design_Rule.md` v2, sections 2 and 9 (REF-003). The clock and reset domain is named `core` (DEC-012).

### 2.3 Compliance declaration

| Standard | Revision / profile | Role implemented | Options | Deviations |
|---|---|---|---|---|
| AMBA APB | APB4 (REF-001 Issue D; PPROT, PSTRB, PSLVERR; no PWAKEUP, no user or parity signals) | Completer (subordinate) | Wait states through PREADY | PPROT[1:0] is used only by the optional filter; PPROT[2] is ignored (DEC-018). PSTRB other than 4'b1111 on a write is rejected with PSLVERR (DEC-001). Misaligned PADDR is rejected with PSLVERR (REF-001 chapter 2 leaves it UNPREDICTABLE) |
| TileLink Uncached Lightweight (OpenTitan profile) | REF-002, 32-bit data, a_size = 2 only, no bursts | Host (manager) | a_user is zero, or carries the OpenTitan integrity when PARA_INTG_EN = 1 (DEC-017) | (1) A response with the right d_source and a wrong d_opcode ends the transfer with PSLVERR, while REF-002 says that a host discards it: the bridge has no timeout, so discarding it would hang the APB bus (DEC-008). (2) d_size is not compared with a_size and d_param is not checked, although REF-005 lists both rules (DEC-006). (3) The response integrity in d_user is not checked (DEC-017). (4) d_sink is unused (DEC-006) |

## 3. Requirements and traceability

| ID | Requirement using shall/should/may | Source | Applies to | Verification method |
|---|---|---|---|---|
| REQ-FUNC-001 | When the APB side is idle and i_apb_psel = 1 and i_apb_penable = 0 (Setup phase), the bridge shall capture the request at the rising edge that ends that cycle and, when the request is legal, shall present it on the TL-UL channel A from flip-flops in the next cycle (the first Access cycle). | REF-001 4.1, Appendix A; DEC-002 | All | Simulation: TEST-002, TEST-006; assertion SVA-008 |
| REQ-FUNC-002 | The bridge shall convert an APB write with PSTRB = 4'b1111 and PADDR[1:0] = 2'b00 into one TL-UL PutFullData (a_opcode = 3'b000) with a_size = 2, a_mask = 4'b1111, a_address = PADDR and a_data = PWDATA. | REF-002 usage of opcode, size and mask | All | Simulation: TEST-002; assertion SVA-004 |
| REQ-FUNC-003 | The bridge shall convert an APB read with PADDR[1:0] = 2'b00 into one TL-UL Get (a_opcode = 3'b100) with a_size = 2, a_mask = 4'b1111 and a_address = PADDR. PSTRB is ignored on reads. | REF-002; REF-001 3.2 | All | Simulation: TEST-006; assertion SVA-004 |
| REQ-FUNC-004 | The bridge shall have at most one TL-UL request outstanding and shall start no new request before the APB completion of the previous transfer. | DEC-002; REF-005 pendingReqPerSrc | All | Assertion SVA-003; simulation TEST-013 |
| REQ-FUNC-005 | The bridge shall keep o_tlul_a_valid high and channel A stable from the cycle after capture until i_tlul_a_ready is sampled high. | REF-002 timing diagrams; REF-005 | All | Assertion SVA-002; simulation TEST-009 |
| REQ-FUNC-006 | The bridge shall return the TL-UL d_data on o_apb_prdata for a read that completes without error and shall drive o_apb_prdata to 0 for a write completion and for every error completion. | REF-001 3.3, 3.4; DEC-009 | All | Simulation: TEST-002, TEST-006, TEST-007 |
| REQ-FUNC-007 | The bridge shall discard a TL-UL response that arrives when no request has been accepted (orphan response) without any effect on the APB side. | REF-002 explicit error cases (orphaned responses discarded on the host side) | All | Simulation: TEST-010; assertion SVA-009 |
| REQ-FUNC-008 | The bridge shall detect the Setup phase of a transfer from the levels i_apb_psel = 1 and i_apb_penable = 0 (not from an edge of i_apb_psel), and shall accept a new transfer whose Setup phase is in the cycle immediately after the PREADY cycle of the previous transfer, both when i_apb_psel stays 1 and only i_apb_penable changes level, and when i_apb_psel returns to 0 for one or more cycles in between. Every combination of read, write and error transfers shall be supported back to back. | REF-001 3.1, 4.1 and Figure 4-1 (the bus moves directly from ACCESS to SETUP when another transfer follows) | All | Simulation: TEST-019; assertion SVA-010 |
| REQ-FUNC-009 | When PARA_INTG_EN = 1, the bridge shall drive o_tlul_a_user = {zeros, instr_type, cmd_intg, data_intg} on every request, with instr_type = 4'h9 (MuBi4False, data access) in bits [17:14], cmd_intg in bits [13:7] and data_intg in bits [6:0], calculated as in section 9.1. The integrity shall add no cycle to a transfer. | REF-007; DEC-017 | PARA_INTG_EN = 1 | Simulation: TEST-021; assertion SVA-013 |
| REQ-IF-001 | The bridge shall expose exactly the APB4 Completer signals listed in section 6.2 and no other APB signal. The only port outside the two buses, the clock and the reset is i_ctrl_pprot_filter_en. | REF-001 chapter 2; REF-003 PRT-01, PRT-03 | All | Lint and port-list review: TEST-016 |
| REQ-IF-002 | The bridge shall expose exactly the TL-UL host signals listed in section 6.2 (the full OpenTitan signal set; d_param, d_size, d_sink and d_user are unused, DEC-006) and no other. | REF-002 signals; DEC-006 | All | Lint and port-list review: TEST-016 |
| REQ-IF-003 | Every output port that changes value during operation shall be driven directly by the Q pin of a flip-flop, with no combinational logic between the flip-flop and the port. Outputs that never change after reset are constant tie-offs (DEC-005). | Product requirement; DEC-005 | All | Structural check of the RTL and the synthesized netlist: TEST-017 |
| REQ-IF-004 | The bridge shall assert o_apb_pready for exactly one cycle per transfer, and only in an Access cycle (i_apb_psel = 1 and i_apb_penable = 1). o_apb_pslverr shall be 1 only while o_apb_pready is 1. | REF-001 3.1, 3.4 | All | Assertion SVA-001; APB protocol checker |
| REQ-IF-005 | The bridge shall drive o_tlul_a_param = 3'b000, o_tlul_a_size = 2'b10, o_tlul_a_mask = 4'b1111, and o_tlul_a_source = PARA_SRC_ID on every request. When PARA_INTG_EN = 0 it shall drive o_tlul_a_user = '0 (all bits zero). | REF-002; DEC-017 | All | Assertion SVA-005 |
| REQ-IF-006 | The bridge shall drive o_tlul_d_ready low in reset and high from the first clock edge after reset release, and shall keep it high. | DEC-010 | All | Simulation: TEST-001; assertion SVA-006 |
| REQ-IF-007 | The APB-facing logic and the TL-UL-facing logic shall be in two separate modules that are connected only through the internal interface of section 5.1. | Product requirement | All | Design review and hierarchy check: TEST-017 |
| REQ-ERR-001 | When a write has PSTRB other than 4'b1111, the bridge shall issue no TL-UL request and shall complete the transfer with PREADY = 1 and PSLVERR = 1 in the first Access cycle. | DEC-001; REF-001 3.4 | All | Simulation: TEST-004 |
| REQ-ERR-002 | When PADDR[1:0] is not 2'b00 (read or write), the bridge shall issue no TL-UL request and shall complete the transfer with PREADY = 1 and PSLVERR = 1 in the first Access cycle. | REF-001 chapter 2 (unaligned address UNPREDICTABLE); DEC-001 | All | Simulation: TEST-005 |
| REQ-ERR-003 | When the TL-UL response with d_source equal to PARA_SRC_ID has d_error = 1, the bridge shall complete the APB transfer with PSLVERR = 1. | REF-002 explicit error cases | All | Simulation: TEST-007 |
| REQ-ERR-004 | When the TL-UL response with d_source equal to PARA_SRC_ID has a d_opcode other than AccessAckData (3'b001) for a read, or other than AccessAck (3'b000) for a write, the bridge shall complete the APB transfer with PSLVERR = 1. | REF-005 respOpcode; DEC-008 | All | Simulation: TEST-008 |
| REQ-ERR-005 | When a TL-UL response has d_source different from PARA_SRC_ID, the bridge shall discard it without any effect on the APB side, whatever its d_error and d_opcode are, and shall keep waiting for the response of the outstanding request. | REF-002 explicit error cases (orphaned responses discarded on the host side); REF-005 respMustHaveReq; DEC-008 | All | Simulation: TEST-008 |
| REQ-ERR-006 | When the synchronized level of i_ctrl_pprot_filter_en is 1 in the Setup phase, the bridge shall reject an access with PPROT[0] = 0 (unprivileged) if PARA_PPROT_CHK[0] = 1, and an access with PPROT[1] = 1 (non-secure) if PARA_PPROT_CHK[1] = 1: it shall issue no TL-UL request and shall complete the transfer with PREADY = 1 and PSLVERR = 1 in the first Access cycle. When the level is 0, PPROT shall have no effect. PPROT[2] shall never have an effect. | DEC-018; REF-001 3.4 | All | Simulation: TEST-020; assertion SVA-014 |
| REQ-CLK-001 | The bridge shall operate in one clock domain, i_clk_core, for both interfaces. The only signal that crosses into it shall be i_ctrl_pprot_filter_en (REQ-CLK-002). | Section 7 | All | CDC check: TEST-016 |
| REQ-CLK-002 | The bridge shall treat i_ctrl_pprot_filter_en as asynchronous and shall use it only after a 2-FF synchronizer that is reset to 0 (filter off). A stable change shall take effect after two rising edges of i_clk_core. | DEC-018; REF-003 CLK-02 | All | CDC check: TEST-016; simulation: TEST-020 |
| REQ-RESET-001 | The bridge shall use the active-low reset i_rst_n_core with asynchronous assertion and shall drive o_tlul_a_valid, o_tlul_d_ready, o_apb_pready, o_apb_prdata, o_apb_pslverr, o_tlul_a_opcode, o_tlul_a_address and o_tlul_a_data to 0 while the reset is asserted. | REF-003 RST-01; DEC-010, DEC-013 | All | Reset test: TEST-001 |
| REQ-RESET-002 | The bridge shall abandon any transfer in progress when the reset is asserted and shall send no APB completion for it after reset release. | Section 7.3 | All | Simulation: TEST-012 |
| REQ-PARAM-001 | The bridge shall accept only the parameter values listed in section 8; an illegal value shall be reported at elaboration of the verification source set. | Section 8 | All | Elaboration check: TEST-014 |
| REQ-PERF-001 | When the TL-UL device accepts the request in the first cycle and returns the response in the following cycle, the APB Access phase shall last 3 cycles (2 wait states). | Section 10.3; DEC-002 | All | Simulation: TEST-002, TEST-006 |
| REQ-PERF-002 | When the device returns the response in the cycle in which it accepts the request, the APB Access phase shall last 2 cycles (1 wait state). | Section 10.3; REF-005 (response in the acceptance cycle allowed) | All | Simulation: TEST-011 |
| REQ-PERF-003 | A local error completion (REQ-ERR-001, REQ-ERR-002, REQ-ERR-006) shall last 1 Access cycle (no wait state), and a new Setup phase shall be accepted in the cycle after PREADY. | Section 10.3, 10.4 | All | Simulation: TEST-004, TEST-005, TEST-013 |
| REQ-PERF-004 | With i_apb_psel held high, back-to-back transfers shall run at the same minimum Setup-to-Setup interval as with a gap: 4 cycles with a prompt device, 3 cycles with a same-cycle response and 2 cycles after a local error, with no idle cycle added by the bridge. | Section 10.4; REQ-FUNC-008 | All | Simulation: TEST-019 |
| REQ-RTL-001 | The RTL shall comply with REF-003 and shall use the hierarchy of section 14.2. | REF-003 | All | Lint and review: TEST-016 |
| REQ-VER-001 | An APB protocol checker and the TL-UL protocol checker of REF-005 shall be bound to the ports in every simulation. | REF-001, REF-005 | All | Simulation log review: TEST-015 |
| REQ-DFT-001 | The RTL shall be scan-insertable: no latch, no combinational loop, no internal tri-state, no clock gating and no gated or derived clock. | REF-003 section 11 | All | Structural check: TEST-018 |

Suggested ID areas: FUNC, IF, ERR, CLK, RESET, PARAM, PERF, RTL, VER, DFT.

## 4. Features and configurations

| Configuration ID | Enabled features | Disabled features | Interfaces / widths | Intended use | Verification target |
|---|---|---|---|---|---|
| CFG-BASE | FEAT-001 to FEAT-007 | FEAT-008 | APB4 32-bit data, TL-UL 32-bit data, PARA_ADDR_W = 32, PARA_SRC_W = 8 | Default delivery | All tests |
| CFG-NARROW | FEAT-001 to FEAT-007 | FEAT-008 | PARA_ADDR_W = 16, PARA_SRC_W = 1, PARA_SRC_ID = 1, PARA_PPROT_CHK = 1 | Small address space, non-zero source ID, filter for unprivileged accesses only | All tests |
| CFG-WIDE | FEAT-001 to FEAT-007 | FEAT-008 | PARA_SRC_ID = 90, PARA_A_USER_W = 16, PARA_D_SINK_W = 4, PARA_D_USER_W = 32, PARA_PPROT_CHK = 2 | Wide user and sink ports, filter for non-secure accesses only | All tests |
| CFG-INTG | FEAT-001 to FEAT-008 | None | PARA_INTG_EN = 1, PARA_A_USER_W = 23, PARA_D_USER_W = 14 | OpenTitan fabric whose devices check the integrity | All tests |

The data width is fixed at 32 bits; there is no data-width parameter (DEC-011). Values of PARA_ADDR_W outside 16 to 32 are illegal (section 8).

## 5. Architecture

### 5.1 Overview and block responsibilities

The bridge has two modules below a structural top. The APB-facing module `m_apb_if` owns everything that depends on APB signals. The TL-UL-facing module `m_tlul_if` owns everything that depends on TL-UL signals. They exchange one request bundle and one response bundle through internal wires, so neither module reads a port of the other bus. Two small modules complete the design: `m_ctrl_sync` holds the synchronizer cell of the filter control, and `m_tlul_intg_gen`, inside `m_tlul_if` and only when PARA_INTG_EN = 1, calculates the integrity check bits.

| Block | Responsibility | Inputs / outputs | Clock/reset domain | State or storage |
|---|---|---|---|---|
| Setup detect and legality check (in `m_apb_if`) | Detects Setup phase, checks PSTRB, PADDR[1:0] and, with the filter on, PPROT[1:0]; raises launch or local error | APB request to w_req_launch, w_req_wr, w_req_addr, w_req_wdata, local error | CLK-CORE / RST-CORE | None (combinational) |
| APB FSM and response flops (in `m_apb_if`) | Sequences IDLE, BUSY, DONE; drives o_apb_pready, o_apb_prdata, o_apb_pslverr | w_resp_valid, w_resp_err, w_resp_rdata to APB completion | CLK-CORE / RST-CORE | reg_fsm_apb_current_state, reg_pready, reg_pslverr, reg_prdata |
| A-channel flops and TL-UL FSM (in `m_tlul_if`) | Loads the request at the Setup edge, holds it until accepted, tracks the outstanding request | w_req_* to TL-UL channel A | CLK-CORE / RST-CORE | reg_fsm_tlul_current_state, reg_a_valid, reg_a_rd, reg_a_addr, reg_a_data, reg_d_ready |
| D-channel checker (in `m_tlul_if`) | Detects a valid response, checks d_error, d_opcode, d_source, forms read data | TL-UL channel D to w_resp_* | CLK-CORE / RST-CORE | None (combinational) |
| Control synchronizer (`m_ctrl_sync`) | Synchronizes i_ctrl_pprot_filter_en | i_ctrl_pprot_filter_en to w_pprot_filter_en | CLK-CORE / RST-CORE | Two flip-flops of the library cell |
| Integrity generator (`m_tlul_intg_gen`, PARA_INTG_EN = 1) | Calculates cmd_intg and data_intg from the request of the Setup cycle | w_req_* to the integrity flops of `m_tlul_if` | CLK-CORE / RST-CORE | None (combinational); reg_cmd_intg and reg_data_intg are in `m_tlul_if` |

Internal interface between the modules (all wires, no register crosses the boundary):

| Wire | Direction | Width | Meaning |
|---|---|---|---|
| w_req_launch | m_apb_if to m_tlul_if | 1 | Setup phase of a legal request: load channel A at the coming edge |
| w_req_wr | m_apb_if to m_tlul_if | 1 | 1 = write (PutFullData), 0 = read (Get) |
| w_req_addr | m_apb_if to m_tlul_if | PARA_ADDR_W-2 | PADDR[PARA_ADDR_W-1:2] |
| w_req_wdata | m_apb_if to m_tlul_if | 32 | PWDATA |
| w_resp_valid | m_tlul_if to m_apb_if | 1 | A response with d_source = PARA_SRC_ID for the outstanding request is accepted this cycle |
| w_resp_err | m_tlul_if to m_apb_if | 1 | The response has an error (d_error or wrong opcode) |
| w_resp_rdata | m_tlul_if to m_apb_if | 32 | Read data, already forced to 0 for writes and for errors |
| w_pprot_filter_en | m_ctrl_sync to m_apb_if | 1 | Synchronized filter level |

### 5.2 Block diagram

![Block diagram of m_apb_tlul_bridge](figures/block_diagram.svg)

*Figure 5-1. Top level with its three instances. Source: `figures/block_diagram.json` and `figures/block_diagram.drawio`; the tab BLOCK_INFORMATION of the draw.io file lists the blocks and every signal of each interface.*

![Block diagram of m_apb_if](figures/block_diagram_apb_if.svg)

*Figure 5-2. Inside of `m_apb_if`. A dashed outline is logic written directly in the module. Source: `figures/block_diagram_apb_if.json` and `figures/block_diagram_apb_if.drawio`.*

![Block diagram of m_tlul_if](figures/block_diagram_tlul_if.svg)

*Figure 5-3. Inside of `m_tlul_if`. `u_intg_gen` exists only when PARA_INTG_EN = 1. The bundle REQ also goes to the FSM and to the channel A registers. Source: `figures/block_diagram_tlul_if.json` and `figures/block_diagram_tlul_if.drawio`.*

### 5.3 Transaction and dataflow

**Early launch.** The APB manager already drives PADDR, PWRITE, PWDATA and PSTRB in the Setup phase, and keeps them unchanged until the transfer completes (REF-001 3.1, 4.1, Appendix A). The bridge therefore captures the request at the end of the Setup cycle straight into the TL-UL channel A flip-flops. Channel A is valid in the first Access cycle, so the request reaches the TL-UL device one cycle after the Setup cycle, with no intermediate buffer stage.

1. **Setup (S):** i_apb_psel = 1, i_apb_penable = 0. The APB side is idle. At the end of S, a legal request is loaded into the A-channel flops and reg_a_valid is set; an illegal request instead loads the response flops with PSLVERR = 1 and PREADY = 1.
2. **Access 1 (A1):** o_tlul_a_valid = 1 with the converted request, o_tlul_d_ready = 1. When i_tlul_a_ready = 1 the request is accepted at the end of A1.
3. **Access 2 (A2):** the device returns the response (i_tlul_d_valid = 1). At the end of A2 the response is checked and loaded into reg_prdata, reg_pslverr and reg_pready.
4. **Access 3 (A3):** o_apb_pready = 1 with o_apb_prdata and o_apb_pslverr, all from flops. The transfer ends at the end of A3.
5. **Next transfer:** the next Setup phase may follow in the cycle after A3.

If the device answers in the cycle in which it accepts the request (A1), the response is loaded at the end of A1 and PREADY is 1 in A2. If the device holds a_ready low, o_tlul_a_valid and channel A stay unchanged and the Access phase is extended; the same happens when the response is late.

**Back-to-back transfers.** An APB Requester that has another transfer for the same Completer keeps i_apb_psel at 1 after the last Access cycle and only drives i_apb_penable back to 0; the bus then moves directly from ACCESS to SETUP (REF-001 3.1, 4.1). The bridge supports this without any idle cycle. The reason is that the Setup phase is recognized by the levels i_apb_psel = 1 and i_apb_penable = 0 while the APB FSM is idle, not by a rising edge of i_apb_psel. The PREADY cycle of a transfer is also the cycle in which the APB FSM is in ENUM_ST_DONE, and the APB FSM is in ENUM_ST_IDLE again in the next cycle, which is the Setup cycle of the next transfer. The A-channel flops, the response flops and both FSMs are therefore free in time for the next capture, and the next transfer starts exactly like the first one. The same holds when the Requester releases i_apb_psel for one or more cycles in between. Figure 6-4 shows a write, a read and an illegal write one after the other with i_apb_psel held high.

### 5.4 Invariants

- At most one TL-UL request is outstanding, and its a_source is PARA_SRC_ID.
- o_tlul_a_valid is high only in the TL-UL FSM state ENUM_ST_REQ, and channel A does not change while o_tlul_a_valid is high and i_tlul_a_ready is low.
- o_apb_pready is high only in the APB FSM state ENUM_ST_DONE, for one cycle.
- No TL-UL request is issued for an illegal APB request.
- The TL-UL FSM is idle whenever the APB FSM is idle.

## 6. External interfaces and ports

### 6.1 Interface inventory

| Interface ID | Type and revision | Role | Direction at IP boundary | Clock domain | Required / optional | Configurations |
|---|---|---|---|---|---|---|
| IF-001 | AMBA APB4 (REF-001 Issue D, APB4 subset) | Completer (subordinate) | Requests in, completion out | CLK-CORE | Required | All |
| IF-002 | TL-UL, OpenTitan profile (REF-002) | Host (manager) | Requests out, responses in | CLK-CORE | Required | All |
| IF-003 | Clock and reset | Receiver | Inputs | CLK-CORE | Required | All |

### 6.2 Complete port list

Port names follow REF-003 PRT-01: `i_` or `o_`, then the protocol tag, then the signal mnemonic, with the tag `apb` for APB and the tag `tlul` for TL-UL (REF-003 has no TL-UL entry). The clock and reset are named `i_clk_core` and `i_rst_n_core` because one clock serves both buses (DEC-012). The TL-UL signal set is the OpenTitan `tl_h2d_t` and `tl_d2h_t` set, flattened. The inputs d_param, d_size, d_sink and d_user are present for integration but no logic reads them (DEC-006). Output ports marked "flop" come directly from a flip-flop; ports marked "constant" are tie-offs (DEC-005).

| Port | Direction | Width | Meaning (function) | Clock domain | Signal type | Reset / idle value | Timing / sampling | Configurations |
|---|---|---|---|---|---|---|---|---|
| i_clk_core | Input | 1 | Clock for both interfaces | CLK-CORE | Clock | Not applicable (clock) | Rising edge | All |
| i_rst_n_core | Input | 1 | Active-low reset | RST-CORE | Reset (asynchronous assertion, level) | Not applicable (reset) | Asynchronous assertion, synchronous release by the SoC | All |
| i_ctrl_pprot_filter_en | Input | 1 | 1 = filter PPROT, 0 = ignore PPROT; from an external control register | Asynchronous to CLK-CORE | Level (hold for at least 3 cycles of i_clk_core) | Not used in reset (the synchronizer is 0) | 2-FF synchronizer; used in the Setup phase | All |
| i_apb_psel | Input | 1 | APB select | CLK-CORE | Level (high for the whole transfer) | Not used in reset | Sampled every cycle on the APB-idle state | All |
| i_apb_penable | Input | 1 | APB enable (Access phase) | CLK-CORE | Level (high during the Access phase) | Not used in reset | Sampled with PSEL | All |
| i_apb_pwrite | Input | 1 | 1 = write | CLK-CORE | Data (valid with i_apb_psel) | Not used in reset | Captured at the Setup edge | All |
| i_apb_paddr | Input | PARA_ADDR_W | Byte address | CLK-CORE | Data (valid with i_apb_psel) | Not used in reset | Captured at the Setup edge; bits [1:0] must be 0 | All |
| i_apb_pprot | Input | 3 | Protection type: bit 0 privileged, bit 1 non-secure, bit 2 instruction | CLK-CORE | Data (valid with i_apb_psel) | Not used in reset | Bits [1:0] checked at the Setup edge when the filter is on (REQ-ERR-006); bit 2 ignored | All |
| i_apb_pstrb | Input | 4 | Write strobes | CLK-CORE | Data (valid with i_apb_psel) | Not used in reset | Checked at the Setup edge; must be 4'b1111 for a write | All |
| i_apb_pwdata | Input | 32 | Write data | CLK-CORE | Data (valid with i_apb_psel) | Not used in reset | Captured at the Setup edge | All |
| o_apb_pready | Output (flop) | 1 | Transfer ready | CLK-CORE | Pulse (1 cycle per transfer) | 0 | High for one cycle per transfer | All |
| o_apb_prdata | Output (flop) | 32 | Read data | CLK-CORE | Data (valid with o_apb_pready) | 0 | Valid with o_apb_pready; holds its last value otherwise (DEC-009) | All |
| o_apb_pslverr | Output (flop) | 1 | Transfer error | CLK-CORE | Level (high only with o_apb_pready) | 0 | High only with o_apb_pready | All |
| o_tlul_a_valid | Output (flop) | 1 | Request valid | CLK-CORE | Level (set at the Setup edge, held until i_tlul_a_ready) | 0 | Set at the Setup edge, held until i_tlul_a_ready | All |
| i_tlul_a_ready | Input | 1 | Request accepted | CLK-CORE | Level (handshake with o_tlul_a_valid) | Not used in reset | Sampled while o_tlul_a_valid is high | All |
| o_tlul_a_opcode | Output | 3 | Request opcode: bit 2 from a flop (1 = Get); bits [1:0] constant 0 (PutFullData 3'b000, Get 3'b100) | CLK-CORE | Data (valid with o_tlul_a_valid) | 0 | Stable while valid | All |
| o_tlul_a_param | Output (constant) | 3 | Reserved, always 3'b000 | CLK-CORE | Static (constant 3'b000) | 3'b000 | Constant | All |
| o_tlul_a_size | Output (constant) | 2 | Request size, always 2'b10 (4 bytes) | CLK-CORE | Static (constant 2'b10) | 2'b10 | Constant | All |
| o_tlul_a_source | Output (constant) | PARA_SRC_W | Request identifier, always PARA_SRC_ID | CLK-CORE | Static (constant PARA_SRC_ID) | PARA_SRC_ID | Constant | All |
| o_tlul_a_address | Output | PARA_ADDR_W | Request address: bits [PARA_ADDR_W-1:2] from flops, bits [1:0] constant 0 | CLK-CORE | Data (valid with o_tlul_a_valid) | 0 | Stable while valid | All |
| o_tlul_a_mask | Output (constant) | 4 | Byte lanes, always 4'b1111 | CLK-CORE | Static (constant 4'b1111) | 4'b1111 | Constant | All |
| o_tlul_a_data | Output (flop) | 32 | Write data (copy of PWDATA; unused by the device on Get) | CLK-CORE | Data (valid with o_tlul_a_valid) | 0 | Stable while valid | All |
| o_tlul_a_user | Output (constant, or flop for the 14 check bits) | PARA_A_USER_W | PARA_INTG_EN = 0: always '0. PARA_INTG_EN = 1: {zeros, instr_type, cmd_intg, data_intg} (section 9.1) | CLK-CORE | Static, or data (valid with o_tlul_a_valid) | PARA_INTG_EN = 0: 0. PARA_INTG_EN = 1: instr_type 4'h9, check bits 0 | Stable while valid | All |
| i_tlul_d_valid | Input | 1 | Response valid | CLK-CORE | Level (handshake with o_tlul_d_ready) | Not used in reset | Sampled while o_tlul_d_ready is high | All |
| o_tlul_d_ready | Output (flop) | 1 | Response accepted | CLK-CORE | Level (0 in reset, then constant 1) | 0 in reset, then 1 (DEC-010) | Constant 1 after the first clock edge following reset release | All |
| i_tlul_d_opcode | Input | 3 | Response opcode (3'b000 AccessAck, 3'b001 AccessAckData) | CLK-CORE | Data (valid with i_tlul_d_valid) | Not used in reset | Checked with a valid response | All |
| i_tlul_d_source | Input | PARA_SRC_W | Response identifier, expected PARA_SRC_ID | CLK-CORE | Data (valid with i_tlul_d_valid) | Not used in reset | Checked with a valid response | All |
| i_tlul_d_data | Input | 32 | Read data | CLK-CORE | Data (valid with i_tlul_d_valid) | Not used in reset | Captured with a valid read response | All |
| i_tlul_d_error | Input | 1 | Response error | CLK-CORE | Data (valid with i_tlul_d_valid) | Not used in reset | Captured with a valid response | All |
| i_tlul_d_param | Input | 3 | Response parameter (reserved) | CLK-CORE | Data (ignored) | Not used in reset | Unused, no logic reads it (DEC-006) | All |
| i_tlul_d_size | Input | 2 | Response size | CLK-CORE | Data (ignored) | Not used in reset | Unused, not checked (DEC-006) | All |
| i_tlul_d_sink | Input | PARA_D_SINK_W | Response sink identifier | CLK-CORE | Data (ignored) | Not used in reset | Unused (DEC-006) | All |
| i_tlul_d_user | Input | PARA_D_USER_W | Response user bits | CLK-CORE | Data (ignored) | Not used in reset | Unused (DEC-006) | All |

Signal types: a level is held until it is acknowledged or changed; the only pulse is o_apb_pready, one cycle per transfer, which the APB requester samples in that cycle; data signals are qualified by the signal named in their type; static signals never change after reset. All signals are in the clock domain CLK-CORE except i_rst_n_core, whose release is synchronized by the SoC, and i_ctrl_pprot_filter_en, which the bridge synchronizes. Test and interrupt ports: none. See section 16 for DFT. The inputs i_tlul_d_param, i_tlul_d_size, i_tlul_d_sink and i_tlul_d_user and the bit i_apb_pprot[2] are unused; the top joins them in the net w_unused, so lint is clean without a waiver (section 14.3).

### 6.3 Protocol behavior

**APB4 (IF-001, REF-001).** The Completer is single-transfer. The Setup phase lasts one cycle (PSEL = 1, PENABLE = 0); the Access phase starts in the next cycle and lasts until PREADY is high (REF-001 4.1). The signals PADDR, PWRITE, PWDATA and PSTRB stay unchanged from Setup until PREADY (REF-001 3.1, 4.1), which lets the bridge capture them once, at the Setup edge. PSLVERR is only valid in the last cycle of the transfer (REF-001 3.4), and the bridge asserts it only together with PREADY. PSTRB is LOW on reads (REF-001 3.2) and is ignored by the bridge on reads. Back-to-back transfers with i_apb_psel held high are supported (REQ-FUNC-008, section 5.3).

**TL-UL (IF-002, REF-002).** The bridge issues one request at a time. The request is stable until accepted. The bridge accepts a response at any time; a response that does not belong to an accepted request is discarded (REQ-FUNC-007, REQ-ERR-005), as the OpenTitan hosts do (REF-002, explicit error cases). Unlike those hosts, the bridge does not discard a response with a wrong d_opcode but ends the transfer with PSLVERR (section 2.3). A response in the same cycle as the request acceptance is allowed by REF-005 and is supported.

| Case | Legal behavior | Illegal / unsupported case | IP response | Requirement IDs |
|---|---|---|---|---|
| Write, PSTRB = 4'b1111, aligned address | PutFullData, size 2, mask 4'b1111 | None | Normal completion | REQ-FUNC-002 |
| Write, any other PSTRB (including 4'b0000) | None | Not supported (DEC-001) | PREADY = 1 with PSLVERR = 1 in the first Access cycle; no TL-UL request | REQ-ERR-001 |
| Read, aligned address (any PSTRB value is ignored) | Get, size 2, mask 4'b1111 | None | Data on PRDATA | REQ-FUNC-003 |
| Read or write, PADDR[1:0] not 2'b00 | None | Not supported | PREADY = 1 with PSLVERR = 1 in the first Access cycle; no TL-UL request | REQ-ERR-002 |
| Read or write that the PPROT filter rejects | None | Unprivileged or non-secure, as selected by PARA_PPROT_CHK | PREADY = 1 with PSLVERR = 1 in the first Access cycle; no TL-UL request | REQ-ERR-006 |
| Next Setup phase right after PREADY, i_apb_psel held at 1 | Transfer accepted exactly like the first one | None | Same results; Setup-to-Setup interval as in 10.4 | REQ-FUNC-008, REQ-PERF-004 |
| TL-UL response with d_error = 1 | None | Error response | PSLVERR = 1, PRDATA = 0 | REQ-ERR-003 |
| TL-UL response with a wrong d_opcode | None | Protocol error of the device | PSLVERR = 1, PRDATA = 0 | REQ-ERR-004 |
| TL-UL response with a wrong d_source | None | Response of another request | Discarded, no APB effect; the bridge keeps waiting for its own response | REQ-ERR-005 |
| TL-UL response with no accepted request | None | Orphan response | Discarded, no APB effect | REQ-FUNC-007 |

![APB write to TL-UL PutFullData](figures/apb_write_ok.svg)

*Figure 6-1. Successful write, device responds one cycle after acceptance (source: `figures/apb_write_ok.json`). 3 Access cycles.*

![APB read to TL-UL Get](figures/apb_read_ok.svg)

*Figure 6-2. Successful read (source: `figures/apb_read_ok.json`).*

![Channel A back pressure](figures/tlul_backpressure.svg)

*Figure 6-3. The device holds a_ready low for two extra cycles; channel A stays stable and the Access phase is extended (source: `figures/tlul_backpressure.json`).*

![Back-to-back APB transfers](figures/apb_back_to_back.svg)

*Figure 6-4. Back-to-back transfers with i_apb_psel held high and only i_apb_penable changing: a full-strobe write (3 Access cycles), a read (3 Access cycles) and a write with PSTRB = 4'b0011 that gets a local error (1 Access cycle). The Setup cycles are 4 cycles apart (source: `figures/apb_back_to_back.json`).*

### 6.4 Interrupts and events

| Signal/event | Polarity | Assert condition | Clear/deassert condition | Mask/priority | Crossing | Reset state |
|---|---|---|---|---|---|---|
| Not applicable | Not applicable | The IP has no interrupt or event output; errors are reported only through PSLVERR | Not applicable | Not applicable | Not applicable | Not applicable |

## 7. Clock, reset, and power

### 7.1 Clock domains

| Domain | Clock port | Edge | Frequency range | Source | Relationship to other clocks | Gating policy |
|---|---|---|---|---|---|---|
| CLK-CORE | i_clk_core | Rising | 600 MHz (FREQ-001) | SoC clock controller | Single domain; the APB and TL-UL buses share it | No clock gating inside the IP |

### 7.2 CDC and RDC

| Crossing ID | From → to | Signals | Structure | Reset handling | Constraints / verification |
|---|---|---|---|---|---|
| Not applicable | Not applicable | **Not required (confirmed by user, 2026-10-18):** the buses use one clock domain and one reset domain, so no bus signal crosses | Not applicable | Not applicable | TEST-016 |
| CDC-001 | External control register to CLK-CORE | i_ctrl_pprot_filter_en | 2-FF synchronizer, cell VLSIT_CELL_SYNC_2FF_RN in `m_ctrl_sync` | Both flops reset to 0 by i_rst_n_core: the filter is off until the second clock edge after reset release | set_false_path to the first flop (TE-001); one bit, so no coherency question; TEST-016 checks the chain |

**Use of the filter control.** The level is a quasi-static setting. The external register should drive it directly from a flip-flop, because a glitch on the way could be captured. Software should change it while no APB transfer to the bridge is running and then wait for 3 cycles of i_clk_core. A change during traffic is safe for the protocol: each transfer uses the one level of its Setup cycle. Because the synchronizer is 0 after reset, an access in the first two cycles after reset release is not filtered, also when the register already holds 1; the Requester shall not start in these cycles when that matters.

### 7.3 Reset domains and sequencing

| Reset ID | Port | Polarity / assertion | Sync or async | Scope | Deassertion | Reset value |
|---|---|---|---|---|---|---|
| RST-CORE | i_rst_n_core | Active-low | Asynchronous assertion; synchronous release provided by the SoC reset controller (REF-003 RST-02, DEP-002) | All flip-flops | Synchronous to i_clk_core | Both FSMs in ENUM_ST_IDLE; reg_a_valid, reg_d_ready, reg_pready, reg_pslverr, reg_prdata, reg_a_rd, reg_a_addr, reg_a_data, the synchronizer and (PARA_INTG_EN = 1) reg_cmd_intg and reg_data_intg = 0 |

Every flip-flop has the asynchronous reset (DEC-013): both FSM state registers, reg_a_valid, reg_d_ready, reg_pready, reg_pslverr and reg_prdata, and also the payload registers reg_a_rd, reg_a_addr and reg_a_data. All are reset to 0, so every flop-driven output is defined after reset: o_tlul_a_opcode = 3'b000, o_tlul_a_address = 0 and o_tlul_a_data = 0 while o_tlul_a_valid = 0. reg_d_ready is cleared by reset and its D input is 1, so o_tlul_d_ready becomes 1 at the first clock edge after reset release (DEC-010). A transfer in progress when the reset asserts is abandoned; the SoC resets the APB Requester and the TL-UL device together with the bridge (DEP-002).

**Reset of the whole path (mandatory for the integrator, DEP-002, DEC-016).** The bridge, the APB Requester and everything on the TL-UL side that can hold a request or a response (fabric and device) form one reset group. A watchdog or debug reset shall also reset the whole group, never one member alone:

1. Assert the reset of all members, so that there is a time in which all of them are in reset.
2. Keep it asserted for the time that the SoC needs (DEP-002).
3. Release it synchronously to i_clk_core, for all members in the same cycle, or for the APB Requester last.

The RTL does not detect a partial reset. Its effect, and the check of the verification source set that reports it in simulation, are:

| Reset applied to | Effect | Reported by |
|---|---|---|
| APB Requester only | The bridge stays in ENUM_ST_BUSY; the next transfer is not sent, but it is completed with the old response and PSLVERR = 0. A write is lost, a read gets old data | SVA-011 |
| Bridge only | The Requester stays in its Access phase and never gets PREADY | SVA-012 |
| Bridge and Requester, not the TL-UL side | The old response is discarded when it arrives before a new request is accepted; after that it completes the new transfer with old data | A response with no request: TL-10 of the checker. A response after a new request: not detectable at the ports |

### 7.4 Power intent (if applicable)

**Not required (confirmed by user, 2026-10-18):** the IP is in the always-on domain of the SoC and has no isolation, retention or power sequencing of its own.

## 8. Parameters and elaboration configurations

Parameter declarations follow REF-003 PAR-01 and PAR-02. Example:

```systemverilog
// Parameter Description: Width of the byte address on both buses.
// Parameter values: 16 to 32, default 32.
// Parameter unit: bits
parameter logic [31:0] PARA_ADDR_W = 32'd32,
```

| Parameter | Purpose | Default | Legal values / range | Dependencies / invalid combinations | Effect |
|---|---|---|---|---|---|
| PARA_ADDR_W | Address width of both buses | 32 | 16 to 32 | None | Width of i_apb_paddr and o_tlul_a_address |
| PARA_SRC_W | Width of the TL-UL source identifier | 8 | 1 to 8 | PARA_SRC_ID shall fit in PARA_SRC_W minus the source bits that the fabric adds (see below) | Width of o_tlul_a_source and i_tlul_d_source |
| PARA_SRC_ID | Constant source identifier of every request | 0 | 0 to 2^(PARA_SRC_W - N) - 1, where N is the number of source bits that the fabric adds; N = 0 without an M:1 socket | Shall fit in PARA_SRC_W - N bits (DEP-003) | Value of o_tlul_a_source and of the expected i_tlul_d_source |
| PARA_A_USER_W | Width of the a_user bits | 1 | 1 to 32; 18 to 32 when PARA_INTG_EN = 1 | OpenTitan uses 23 (5 reserved bits above instr_type). The default is the lowest width because the bits are constant zero without the integrity | Width of o_tlul_a_user |
| PARA_D_SINK_W | Width of the unused d_sink input (width only) | 1 | 1 to 4 | None | Width of i_tlul_d_sink; no behavior |
| PARA_D_USER_W | Width of the unused d_user input (width only) | 1 | 1 to 32 | None | Width of i_tlul_d_user; no behavior |
| PARA_INTG_EN | Generates the OpenTitan bus integrity | 0 | 0 or 1 | 1 needs PARA_A_USER_W of 18 or more | Content of o_tlul_a_user; 14 more flip-flops |
| PARA_PPROT_CHK | Checks of the PPROT filter: bit 0 = reject unprivileged, bit 1 = reject non-secure | 3 | 1 to 3 | No effect while the filter is off | REQ-ERR-006 |

| Configuration | Parameter overrides | Features/interfaces | Expected hierarchy | Elaboration/lint/synthesis target |
|---|---|---|---|---|
| CFG-BASE | Defaults | FEAT-001 to FEAT-007 | m_apb_tlul_bridge with three children | Elaborates and lints clean; synthesizes without memories |
| CFG-NARROW | PARA_ADDR_W = 16, PARA_SRC_W = 1, PARA_SRC_ID = 1, PARA_PPROT_CHK = 1 | Same | Same | Same targets |
| CFG-WIDE | PARA_SRC_ID = 90, PARA_A_USER_W = 16, PARA_D_SINK_W = 4, PARA_D_USER_W = 32, PARA_PPROT_CHK = 2 | Same | Same | Same targets; checks the width-only parameters |
| CFG-INTG | PARA_INTG_EN = 1, PARA_A_USER_W = 23, PARA_D_USER_W = 14 | FEAT-001 to FEAT-008 | m_tlul_intg_gen below m_tlul_if in addition | Same targets |

The module m_tlul_if also holds four constants that are not parameters and cannot be overridden: LPARA_A_SIZE = 2 (request size code, 4 bytes), LPARA_A_MASK = 4'b1111 (all byte lanes), LPARA_D_ACK_DATA = 1 (d_opcode of AccessAckData) and LPARA_INSTR_DATA = 9 (instr_type of a data access). The parity masks of section 9.1 are constants of m_tlul_intg_gen. They only give names to the constant fields of section 6.2.

**Limit of PARA_SRC_ID behind an M:1 socket.** An M:1 TL-UL socket shifts a_source left, puts its own sub-source bits into the low positions, and shifts zeros into the top of d_source on the way back (REF-002, source ID growth). The upper bits of PARA_SRC_ID are therefore lost. N is the sum of ceil(log2(M)) over all M:1 sockets between the bridge and the device. Example with PARA_SRC_W = 8: behind one 2:1 socket (N = 1) the legal range is 0 to 127; behind one 5:1 socket (N = 3) it is 0 to 31. A value outside the range never matches the returned d_source, so every response is discarded (REQ-ERR-005) and every legal access waits forever (ERR-006). The value 0 is always legal and is recommended, because one outstanding request needs no identifier. The bridge does not know N, so its own parameter check covers only the PARA_SRC_W bits; the integrator shall check the limit (DEP-003).

An illegal parameter value shall be reported at elaboration of the verification source set and shall not be silently clamped. The check is the module `verification/env/apb_tlul_param_chk.sv`, one error per rule of the table above; the testbench instantiates it, and `verification/env/apb_tlul_bind.sv` attaches it to the bridge in an SoC. The port list depends on a parameter only through widths.

## 9. Data representation and arithmetic

All hardware data are unsigned 4-state logic vectors. Bit 0 is the least significant bit. The data bus is 32 bits wide; byte lane i carries bits [8i+7:8i], and PSTRB[i] and a_mask[i] refer to the same lane.

| Quantity | Width | Encoding / range | Extension / truncation | Overflow / invalid behavior |
|---|---:|---|---|---|
| APB address | PARA_ADDR_W | Byte address; bits [1:0] shall be 0 | Bits [PARA_ADDR_W-1:2] are copied to a_address[PARA_ADDR_W-1:2]; a_address[1:0] = 2'b00 | Non-zero bits [1:0] give PSLVERR (REQ-ERR-002) |
| a_opcode | 3 | 3'b000 PutFullData, 3'b100 Get | Bit 2 = read, bits [1:0] = 0 | Other values are never generated |
| a_size | 2 | 2'b10 (4 bytes) | None | Other values are never generated |
| a_mask | 4 | 4'b1111 | None | Other values are never generated (DEC-001) |
| d_opcode | 3 | 3'b000 AccessAck, 3'b001 AccessAckData | None | Any value other than the expected one gives PSLVERR |
| Read data | 32 | Unsigned word | Forced to 0 for writes and for every error completion | Not applicable |

### 9.1 Bus integrity in a_user (PARA_INTG_EN = 1)

| Bits of o_tlul_a_user | Field | Value |
|---|---|---|
| [PARA_A_USER_W-1:18] | rsvd | 0 |
| [17:14] | instr_type | 4'h9, MuBi4False: every access is marked as a data access, also when PPROT[2] = 1 |
| [13:7] | cmd_intg | Check bits of the command word |
| [6:0] | data_intg | Check bits of o_tlul_a_data, on reads as well |

The command word has 57 bits: {14'b0, instr_type[3:0], address[31:0], a_opcode[2:0], a_mask[3:0]}. With PARA_ADDR_W below 32 the address is extended with zeros; the fabric shall extend o_tlul_a_address in the same way, because a device checks 32 address bits. Check bit n is the parity of the bits that are 1 in mask n, inverted for n = 1, 3 and 5 (REF-007, prim_secded_inv_39_32_enc and prim_secded_inv_64_57_enc). The masks are the constants of `m_tlul_intg_gen`.

The check bits are calculated from the APB inputs of the Setup cycle and loaded into flip-flops together with channel A, so REQ-IF-003 holds and no cycle is added. The bridge does not check the response integrity in d_user (DEC-017); a fabric that needs this check places it at the TL-UL port.

## 10. Detailed functional behavior

### 10.1 Modes and state transitions

There are two small FSMs, one in each module. Names follow REF-003 ENM-04 and ENM-05. Unused encodings recover to ENUM_ST_IDLE (REF-003 ENM-03).

**APB FSM** (`m_apb_if`, `reg_fsm_apb_current_state`, 2 bits):

| Mode/state | Entry condition | Behavior | Exit condition | Outputs / side effects |
|---|---|---|---|---|
| ENUM_ST_IDLE | Reset release, or end of ENUM_ST_DONE | Waits for the Setup phase (i_apb_psel = 1, i_apb_penable = 0) | Legal request: ENUM_ST_BUSY. Illegal request: ENUM_ST_DONE | Legal: w_req_launch = 1. Illegal: reg_pready, reg_pslverr set, reg_prdata cleared at the Setup edge |
| ENUM_ST_BUSY | Legal request launched | Waits for w_resp_valid | w_resp_valid = 1: ENUM_ST_DONE | At that edge reg_pready, reg_pslverr and reg_prdata load the response |
| ENUM_ST_DONE | Response loaded, or local error | o_apb_pready = 1 for one cycle | Next cycle: ENUM_ST_IDLE | reg_pready and reg_pslverr cleared at the edge that leaves the state |

![APB FSM](figures/fsm_apb.svg)

*Figure 10-1. APB FSM. An arrow without a label is the implicit hold. Source: `figures/fsm_apb.json` and `figures/fsm_apb.drawio`; the tab CONDITION_MAPPING gives the exact condition of every label.*

**TL-UL FSM** (`m_tlul_if`, `reg_fsm_tlul_current_state`, 2 bits):

| Mode/state | Entry condition | Behavior | Exit condition | Outputs / side effects |
|---|---|---|---|---|
| ENUM_ST_IDLE | Reset release, or response taken | No request outstanding | w_req_launch = 1: ENUM_ST_REQ | At that edge reg_a_valid, reg_a_rd, reg_a_addr, reg_a_data load |
| ENUM_ST_REQ | Request launched | o_tlul_a_valid = 1; channel A stable | i_tlul_a_ready = 1 with a valid response in the same cycle: ENUM_ST_IDLE; i_tlul_a_ready = 1 without response: ENUM_ST_WAIT | reg_a_valid cleared when the request is accepted |
| ENUM_ST_WAIT | Request accepted | Waits for the response | Valid response: ENUM_ST_IDLE | w_resp_valid = 1 in the exit cycle |

![TL-UL FSM](figures/fsm_tlul.svg)

*Figure 10-2. TL-UL FSM. An arrow without a label is the implicit hold. Source: `figures/fsm_tlul.json` and `figures/fsm_tlul.drawio`; the tab CONDITION_MAPPING gives the exact condition of every label.*

A response counts only when its d_source equals PARA_SRC_ID, and only in ENUM_ST_WAIT, or in ENUM_ST_REQ together with i_tlul_a_ready = 1. A d_valid in any other state is an orphan and is discarded (REQ-FUNC-007). A d_valid with another d_source is discarded in every state (REQ-ERR-005): in the acceptance cycle the FSM still goes to ENUM_ST_WAIT, and in ENUM_ST_WAIT it stays there.

### 10.2 Operations

Combinational equations (all inputs go to flip-flop D pins or to the next-state logic only; no output port is driven combinationally, REQ-IF-003):

| Name | Definition |
|---|---|
| w_setup | state APB = ENUM_ST_IDLE and i_apb_psel = 1 and i_apb_penable = 0 |
| w_legal | i_apb_paddr[1:0] = 2'b00 and (i_apb_pwrite = 0 or i_apb_pstrb = 4'b1111) and not w_prot_err |
| w_prot_err | w_pprot_filter_en and ((PARA_PPROT_CHK[0] and i_apb_pprot[0] = 0) or (PARA_PPROT_CHK[1] and i_apb_pprot[1] = 1)) |
| w_req_launch | w_setup and w_legal |
| w_local_err | w_setup and not w_legal |
| w_resp_valid (named w_resp_hit inside m_tlul_if) | i_tlul_d_valid and reg_d_ready and (i_tlul_d_source = PARA_SRC_ID) and ((TL-UL state = ENUM_ST_REQ and i_tlul_a_ready) or TL-UL state = ENUM_ST_WAIT) |
| w_resp_err | i_tlul_d_error or (i_tlul_d_opcode differs from (reg_a_rd ? 3'b001 : 3'b000)) |
| w_resp_rdata | (reg_a_rd and not w_resp_err) ? i_tlul_d_data : 32'h0 |

Each row is one observable outcome. S is the Setup cycle. A response counts only under the condition of w_resp_valid above; events that coincide are in section 10.4.

| Operation / scenario ID | Feature / TOP REQ IDs | Inputs, configuration and prior DUT state | Sampled trigger / acceptance and processing | Expected changes and new values | Expected holds | Clock edge, latency and ordering | SVA applicability |
|---|---|---|---|---|---|---|---|
| OP-001 | FEAT-001, FEAT-003 / REQ-FUNC-001, REQ-FUNC-002, REQ-FUNC-006, REQ-IF-004, REQ-IF-005 | Write, PSTRB = 4'b1111, PADDR[1:0] = 2'b00, not rejected by the PPROT filter; All configurations; both FSMs in ENUM_ST_IDLE | Setup cycle S (i_apb_psel = 1, i_apb_penable = 0) sampled at the edge that ends S: w_req_launch = 1. The request is accepted at the edge with i_tlul_a_ready = 1. The response counts as defined for w_resp_valid | Cycle after S: o_tlul_a_valid = 1, o_tlul_a_opcode = 3'b000 (PutFullData), a_size = 2, a_mask = 4'b1111, a_source = PARA_SRC_ID, o_tlul_a_address = PADDR, o_tlul_a_data = PWDATA. After AccessAck with d_error = 0: o_apb_pready = 1, o_apb_pslverr = 0, o_apb_prdata = 0 | o_tlul_a_opcode, o_tlul_a_address and o_tlul_a_data hold until the next launch; o_apb_pready = 0 until the completion | Rising edge of i_clk_core. Setup to o_tlul_a_valid: 1 cycle. Response to o_apb_pready: 1 cycle. 3 Access cycles with a prompt device; one more for each cycle of a_ready or response delay | Required |
| OP-002 | FEAT-002, FEAT-003 / REQ-FUNC-001, REQ-FUNC-003, REQ-FUNC-006, REQ-IF-004, REQ-IF-005 | Read, any PSTRB, PADDR[1:0] = 2'b00, not rejected by the PPROT filter; All configurations; both FSMs in ENUM_ST_IDLE | As OP-001 | Cycle after S: o_tlul_a_valid = 1, o_tlul_a_opcode = 3'b100 (Get), a_size = 2, a_mask = 4'b1111, a_source = PARA_SRC_ID, o_tlul_a_address = PADDR. After AccessAckData with d_error = 0: o_apb_pready = 1, o_apb_pslverr = 0, o_apb_prdata = i_tlul_d_data of the response | As OP-001. o_apb_prdata holds its value until the next completion. o_tlul_a_data takes i_apb_pwdata and has no meaning for a Get | As OP-001 | Required |
| OP-003 | FEAT-004, FEAT-007 / REQ-ERR-001, REQ-ERR-002, REQ-ERR-006, REQ-IF-004 | Write with PSTRB other than 4'b1111, or any access with PADDR[1:0] not 2'b00, or any access that the PPROT filter rejects; All configurations; both FSMs in ENUM_ST_IDLE | Setup cycle S sampled at the edge that ends S: w_local_err = 1; the request is rejected | Cycle after S: o_apb_pready = 1, o_apb_pslverr = 1, o_apb_prdata = 0 | o_tlul_a_valid stays 0; channel A payload and the TL-UL FSM hold | Rising edge of i_clk_core. 1 Access cycle, no wait state | Required |
| OP-004 | FEAT-005 / REQ-ERR-003, REQ-ERR-004, REQ-FUNC-006, REQ-IF-004 | Response with d_source = PARA_SRC_ID and with d_error = 1 or a d_opcode that does not fit the request; All configurations; a request in ENUM_ST_WAIT, or in ENUM_ST_REQ with i_tlul_a_ready = 1 | i_tlul_d_valid = 1 and o_tlul_d_ready = 1 sampled at the edge; w_resp_err = 1; the response is consumed | Next cycle: o_apb_pready = 1, o_apb_pslverr = 1, o_apb_prdata = 0; the TL-UL FSM returns to ENUM_ST_IDLE | Channel A payload holds; no retry is sent | Rising edge of i_clk_core. Response to o_apb_pready: 1 cycle; the Access phase is as long as in OP-001 or OP-002 | Required |
| OP-005 | FEAT-001, FEAT-002 / REQ-FUNC-004, REQ-FUNC-005 | Request on channel A with i_tlul_a_ready = 0, or accepted and without a response; All configurations; APB FSM in ENUM_ST_BUSY | i_tlul_a_ready = 0 in ENUM_ST_REQ, or no response of this request in ENUM_ST_WAIT, sampled at every edge | None: both FSMs keep their state. o_tlul_a_valid goes to 0 in the cycle after the acceptance | Before the acceptance o_tlul_a_valid = 1 and every channel A field hold. o_apb_pready = 0 and o_apb_prdata hold until the completion | Rising edge of i_clk_core. No upper limit: the bridge has no timeout (DEC-003, ERR-006) | Required |
| OP-006 | FEAT-005 / REQ-FUNC-007 | Orphan response: i_tlul_d_valid = 1 with any d_source, d_opcode and d_error; All configurations; no request accepted (TL-UL FSM in ENUM_ST_IDLE, or in ENUM_ST_REQ with i_tlul_a_ready = 0) | i_tlul_d_valid = 1 and o_tlul_d_ready = 1 sampled at the edge; w_resp_valid = 0; the response is discarded | None | Both FSMs, channel A, o_apb_pready, o_apb_pslverr and o_apb_prdata are the same as without the orphan | Rising edge of i_clk_core. The transfer in progress gets no extra cycle | Required |
| OP-007 | FEAT-001, FEAT-002 / REQ-RESET-001, REQ-IF-006 | i_rst_n_core = 0, then released; All configurations; any state | Assertion acts at once (asynchronous); release is synchronous to i_clk_core (section 7.3) | In reset: both FSMs in ENUM_ST_IDLE; o_tlul_a_valid, o_tlul_d_ready, o_apb_pready, o_apb_pslverr, o_apb_prdata, o_tlul_a_opcode, o_tlul_a_address, o_tlul_a_data and the synchronized filter level are 0. First edge after release: o_tlul_d_ready = 1 | All other outputs keep their reset value until the first transfer | Assertion: no clock edge needed. o_tlul_d_ready rises at the first rising edge after release | Alternative: TEST-001 - the test compares every listed output at the asynchronous assertion, which a clocked property does not sample; SVA-006 covers o_tlul_d_ready in addition |
| OP-008 | FEAT-008 / REQ-FUNC-009 | Request of OP-001 or OP-002 with PARA_INTG_EN = 1; CFG-INTG; both FSMs in ENUM_ST_IDLE | As OP-001: the check bits are loaded at the edge that ends S | Cycle after S: o_tlul_a_user[17:14] = 4'h9, [13:7] = cmd_intg, [6:0] = data_intg (section 9.1), higher bits 0 | o_tlul_a_user holds until the next launch | Rising edge of i_clk_core. Same cycle as o_tlul_a_valid; no added cycle | Required |

### 10.3 Cycle-level behavior

**Waveform plan (rule R-024).** The list below was proposed from sections 6.3 and 10.2 and confirmed by the designer on 2026-10-21 (option "proposed list"). It covers every operation of 10.2, the success and the error case of both interfaces, and the special cases.

| Waveform ID | Function / operation | Scenario (success / error / corner) | Signals shown | Figure | Confirmed by user |
|---|---|---|---|---|---|
| WF-001 | OP-001 full-strobe write; OP-008 has the same cycles (a_user is not drawn) | success | APB write, channels A and D, both FSMs, PREADY | figures/apb_write_ok.svg (Figure 6-1) | 2026-10-21 |
| WF-002 | OP-002 read | success | APB read, Get, read data on PRDATA | figures/apb_read_ok.svg (Figure 6-2) | 2026-10-21 |
| WF-003 | OP-003 illegal request, local error | error | PSTRB, PREADY and PSLVERR in the first Access cycle, no channel A request | figures/apb_local_err.svg (Figure 12-2) | 2026-10-21 |
| WF-004 | OP-004 TL-UL error response | error | d_error, PSLVERR, PRDATA = 0 | figures/apb_write_resp_err.svg (Figure 12-1) | 2026-10-21 |
| WF-005 | OP-005: OP-001 and OP-002 with channel A back pressure | corner | a_ready low, channel A stable, extended Access phase | figures/tlul_backpressure.svg (Figure 6-3) | 2026-10-21 |
| WF-006 | OP-001, OP-002 and OP-003 back to back with PSEL held high | corner | Setup detection by level, Setup-to-Setup interval | figures/apb_back_to_back.svg (Figure 6-4) | 2026-10-21 |
| WF-007 | OP-001 with the response in the acceptance cycle | corner | d_valid with a_ready, 2 Access cycles | figures/apb_write_same_cycle.svg (Figure 10-1) | 2026-10-21 |
| WF-008 | OP-007 reset and the first cycles after release | corner | rst_n, d_ready 0 then 1, outputs 0 | figures/reset_sequence.svg (Figure 10-2) | 2026-10-21 |
| WF-009 | OP-006 orphan response discarded | corner | d_valid with no accepted request, no APB effect | figures/tlul_orphan_response.svg (Figure 10-3) | 2026-10-21 |

Active edge: rising edge of i_clk_core. Inputs are sampled at the edge that ends a cycle; flip-flop outputs change after that edge. The table follows Figure 6-1 (write, device accepts in A1 and responds in A2).

| Cycle / event | Input condition | State/action | Output condition |
|---|---|---|---|
| S (Setup) | i_apb_psel = 1, i_apb_penable = 0, legal request | At the end of S: channel A flops load, reg_a_valid set, APB FSM to ENUM_ST_BUSY, TL-UL FSM to ENUM_ST_REQ | All outputs idle (o_apb_pready = 0, o_tlul_a_valid = 0) |
| A1 (Access 1) | i_apb_penable = 1, i_tlul_a_ready = 1 | Request accepted at the end of A1; TL-UL FSM to ENUM_ST_WAIT | o_tlul_a_valid = 1 with the request; o_apb_pready = 0 |
| A2 (Access 2) | i_tlul_d_valid = 1, i_tlul_d_error = 0 | Response checked and loaded at the end of A2; both FSMs move on (TL-UL to ENUM_ST_IDLE, APB to ENUM_ST_DONE) | o_tlul_a_valid = 0; o_apb_pready = 0 |
| A3 (Access 3) | Not applicable | APB FSM in ENUM_ST_DONE | o_apb_pready = 1, o_apb_pslverr = 0, o_apb_prdata valid |
| Next cycle | i_apb_psel = 0, or the next Setup phase | APB FSM to ENUM_ST_IDLE | reg_pready and reg_pslverr cleared |

Variants: a response in A1 (the cycle of acceptance) gives o_apb_pready = 1 in A2, a 2-cycle Access phase (REQ-PERF-002). A local error loads reg_pready at the end of S, so o_apb_pready = 1 in A1, a 1-cycle Access phase (REQ-PERF-003, Figure 12-2). A device that holds a_ready low or answers late extends the Access phase by the same number of cycles. For back-to-back transfers the Setup cycle of the next transfer is the cycle after the PREADY cycle, with i_apb_psel still 1 and i_apb_penable = 0; the APB FSM is in ENUM_ST_IDLE in that cycle and captures the request at its end (Figure 6-4).

![Response in the acceptance cycle](figures/apb_write_same_cycle.svg)

*Figure 10-1. The device answers in the cycle in which it accepts the request: 2 Access cycles (source: `figures/apb_write_same_cycle.json`).*

![Reset sequence](figures/reset_sequence.svg)

*Figure 10-2. Reset and release: all flop outputs are 0 in reset; o_tlul_d_ready becomes 1 at the first clock edge after release (source: `figures/reset_sequence.json`).*

![Orphan responses](figures/tlul_orphan_response.svg)

*Figure 10-3. d_valid at T1 (idle), T3 (before acceptance) and T7 (after the response) is discarded; the real response is at T5 (source: `figures/tlul_orphan_response.json`).*

### 10.4 Arbitration, buffering, and throughput

There is no arbitration and no buffer: one request is outstanding. The earliest next Setup phase is the cycle after PREADY, because the APB FSM is back in ENUM_ST_IDLE by then. The minimum interval between the starts of two transfers is therefore 4 cycles with a prompt device (S plus 3 Access cycles), 3 cycles with a same-cycle response, and 2 cycles for a local error. The same intervals apply when i_apb_psel stays high between transfers (REQ-FUNC-008, REQ-PERF-004): the bridge adds no idle cycle, because it needs only the PREADY cycle to return to idle.

The table resolves the events that can fall into the same cycle. There is no FIFO, no counter, no register write by software and no interrupt, so no collision of those kinds exists.

| Collision ID | Events and coincidence condition | State, configuration and clock edge | Priority / combined action | Final values, holds and observation cycle | Governing requirement / section | SVA applicability |
|---|---|---|---|---|---|---|
| COL-001 | Request accepted (i_tlul_a_ready = 1) and its response (i_tlul_d_valid = 1, d_source = PARA_SRC_ID) in the same cycle | All configurations; rising edge of i_clk_core; TL-UL FSM in ENUM_ST_REQ | Combined: the request is accepted and the response is taken; ENUM_ST_WAIT is skipped | Next cycle: o_tlul_a_valid = 0, o_apb_pready = 1 with the result of the response, TL-UL FSM in ENUM_ST_IDLE. 2 Access cycles with a prompt device | REQ-PERF-002; section 10.1 | Alternative: TEST-011 - the requirement is a cycle count of the whole transfer, which the scoreboard compares; SVA-016 checks the completion itself |
| COL-002 | i_tlul_d_valid = 1 in the Setup cycle, or while o_tlul_a_valid = 1 and i_tlul_a_ready = 0 | All configurations; rising edge of i_clk_core; TL-UL FSM in ENUM_ST_IDLE or ENUM_ST_REQ | The response is dropped, also with d_source = PARA_SRC_ID; the launch or the waiting request goes on | The launch takes place, or channel A holds; o_apb_pready stays 0. The later response completes the transfer | REQ-FUNC-007; section 10.1 | Required |
| COL-003 | A response with a foreign d_source while a request is accepted or waits for its response | All configurations; rising edge of i_clk_core; TL-UL FSM in ENUM_ST_REQ with i_tlul_a_ready = 1, or in ENUM_ST_WAIT | The response is dropped whatever its d_error and d_opcode are; an acceptance in the same cycle still counts | Next cycle: TL-UL FSM in ENUM_ST_WAIT, o_apb_pready = 0; o_apb_prdata holds. The own response completes the transfer | REQ-ERR-005; DEC-008; ERR-005 | Required |
| COL-004 | d_error = 1 and a wrong d_opcode in the same response | All configurations; rising edge of i_clk_core; request accepted, d_source = PARA_SRC_ID | Combined: w_resp_err is the OR of both; no priority is needed because the result is the same | Next cycle: o_apb_pready = 1, o_apb_pslverr = 1, o_apb_prdata = 0 | REQ-ERR-003, REQ-ERR-004; section 12 | Required |
| COL-005 | More than one reason to reject a request: strobe, address, PPROT filter | All configurations; rising edge of i_clk_core; APB FSM in ENUM_ST_IDLE, Setup cycle | Combined: w_legal is 0 when any reason applies; no priority is needed because the result is the same | Next cycle: one completion with o_apb_pready = 1, o_apb_pslverr = 1, o_apb_prdata = 0; o_tlul_a_valid stays 0 | REQ-ERR-001, REQ-ERR-002, REQ-ERR-006; section 12 | Required |
| COL-006 | Setup cycle of the next transfer directly after the PREADY cycle, with i_apb_psel held at 1 | All configurations; rising edge of i_clk_core; the APB FSM has left ENUM_ST_DONE and is in ENUM_ST_IDLE | Both take effect: the first transfer is complete and the new Setup cycle is sampled as usual | Cycle after the Setup cycle: o_tlul_a_valid = 1 (legal) or o_apb_pready = 1 (rejected). Setup-to-Setup interval of 4, 3 or 2 cycles as above | REQ-FUNC-008; section 13, PERF-004 for the intervals | Required |
| COL-007 | Setup cycle while a request is outstanding | All configurations; rising edge of i_clk_core; APB FSM in ENUM_ST_BUSY or ENUM_ST_DONE | Unreachable with a Requester that follows REF-001, which stays in the Access phase until PREADY (ASM-001, SVA-011). If it happens, the bridge ignores the Setup cycle | No second request; the outstanding request goes on. Section 7.3 gives the effect of a Requester that was reset alone | REQ-FUNC-004; ASM-001 | Required |
| COL-008 | i_ctrl_pprot_filter_en changes near a Setup cycle | All configurations; rising edge of i_clk_core; the input is asynchronous; APB FSM in ENUM_ST_IDLE | The level at the output of the synchronizer in the Setup cycle decides; a later change does not affect the transfer | A change is effective in the Setup cycle that follows two rising edges after it. When the input changes at a clock edge, silicon may need one edge more (CDC-001) | REQ-CLK-002, REQ-ERR-006; section 7.2 | Alternative: TEST-020 - the change is asynchronous, so the test moves it between clock edges and compares with a model of the synchronizer; SVA-014 checks the rejection |
| COL-009 | i_rst_n_core = 0 during a transfer | All configurations; asynchronous assertion; any state other than idle | Reset has priority over every other event; the transfer is abandoned | All outputs of OP-007 are 0 at once. After release: no request and no completion for the abandoned transfer | REQ-RESET-002; section 7.3 | Alternative: TEST-012 - the test asserts the reset in each Access cycle and watches the outputs after the release |

### 10.5 Memories and storage

| Storage ID | Kind | Depth × width | Ports | Read latency | Write mask | Reset/init | ECC/parity | Implementation |
|---|---|---|---|---|---|---|---|---|
| Not applicable | Not applicable | **Not required (confirmed by user, 2026-10-18):** the IP has no memory; the captured request and the response are plain flip-flops | Not applicable | Not applicable | Not applicable | Not applicable | Not applicable | Not applicable |

## 11. Register and programming model

**Not required (confirmed by user, 2026-10-18):** the bridge has no software-visible registers. It is configured only by parameters (section 8), and its only status is PSLVERR on each transfer. No CSR workbook is delivered.

## 12. Error handling and recovery

| Error ID | Detection condition | Observable response/status | Interrupt | Clear/recovery | Reset behavior |
|---|---|---|---|---|---|
| ERR-001 | Write with PSTRB other than 4'b1111 | PREADY = 1 and PSLVERR = 1 in the first Access cycle; PRDATA = 0; no TL-UL request | None | The next transfer is independent | Not applicable (no stored error) |
| ERR-002 | PADDR[1:0] not 2'b00 | Same as ERR-001 | None | Same | Same |
| ERR-003 | i_tlul_d_error = 1 on the accepted response | PSLVERR = 1, PRDATA = 0, with PREADY | None | Same | Same |
| ERR-004 | d_opcode not equal to the expected opcode | Same as ERR-003 | None | Same | Same |
| ERR-005 | d_source not equal to PARA_SRC_ID | None: the response is discarded and the APB transfer goes on waiting | None | The own response of the request completes the transfer. If the device corrupted the d_source of that response, ERR-006 applies | Same |
| ERR-006 | No response with d_source = PARA_SRC_ID ever arrives | The APB Requester waits (no PREADY) | None | Handled by the SoC watchdog (DEC-003); reset of the bridge, the Requester and the device together recovers (section 7.3) | Reset abandons the transfer |
| ERR-007 | Access that the PPROT filter rejects (REQ-ERR-006) | Same as ERR-001 | None | The next transfer is independent | Not applicable (no stored error) |

All errors reported to the APB side (ERR-001 to ERR-004 and ERR-007) give the same result, PSLVERR = 1 with PRDATA = 0, so no priority between them is needed. A write that gets PSLVERR from the device may or may not have updated the device (REF-001 3.4). The bridge keeps no sticky error flag in the RTL: errors are visible only on PSLVERR. For simulation, the verification source set holds a sticky counter of each error kind, the bins of COV-002 (DEC-009), so the RTL carries no dead logic.

![TL-UL error response mapped to PSLVERR](figures/apb_write_resp_err.svg)

*Figure 12-1. Write whose response has d_error = 1 (source: `figures/apb_write_resp_err.json`).*

![Local error for an unsupported strobe](figures/apb_local_err.svg)

*Figure 12-2. Write with PSTRB = 4'b0011: no TL-UL request, PSLVERR in the first Access cycle (source: `figures/apb_local_err.json`).*

## 13. Performance, power, and area

| Metric ID | Metric | Target / limit | Conditions | Measurement method | Hard / goal |
|---|---|---|---|---|---|
| PERF-001 | Access-phase length, normal transfer | 3 cycles (2 wait states) | Device accepts in A1 and responds in A2 | Simulation TEST-002, TEST-006 | Hard (REQ-PERF-001) |
| PERF-002 | Access-phase length, same-cycle response | 2 cycles (1 wait state) | Device responds in the acceptance cycle | Simulation TEST-011 | Hard (REQ-PERF-002) |
| PERF-003 | Access-phase length, local error | 1 cycle (0 wait states) | Illegal strobe or address | Simulation TEST-004, TEST-005 | Hard (REQ-PERF-003) |
| PERF-004 | Minimum transfer interval | 4 cycles normal, 3 same-cycle response, 2 local error; the same when i_apb_psel is held high | As above | Simulation TEST-013, TEST-019 | Hard |
| PPA-001 | Maximum frequency | At least 600 MHz (FREQ-001) | Library, corner and voltage chosen by the integrator (TBD-002) | STA with the SDC template of section 17.1; not run yet | Hard |
| PPA-002 | Area | TBD-002 (105 flip-flops at PARA_ADDR_W = 32: 30 address, 32 write data, 32 read data, 9 control, 2 synchronizer; 14 more with PARA_INTG_EN = 1; counted by TEST-017) | Library chosen by the integrator | Cell area report | Goal |
| PPA-003 | Dynamic and leakage power | TBD-002 | Activity and corner chosen by the integrator | Power analysis | Goal |

No timing closure is claimed from RTL alone. The early-launch choice puts the legality check (PSTRB, PADDR[1:0], PPROT[1:0]) and the Setup detection in front of the enable of about 66 channel-A flip-flops; this is the critical path to watch (sections 13.2 and 17.1.2).

### 13.1 Frequency and combinational logic depth targets

| Target ID | Clock domain | Target frequency (period) | Hard / goal | Usable logic time per stage | Maximum combinational depth per register-to-register stage | Input and output logic budget | Technology basis | Source |
|---|---|---|---|---|---|---|---|---|
| FREQ-001 | CLK-CORE | 600 MHz (1.667 ns) | Hard | About 0.70 ns on the input paths: 1.667 ns minus 0.833 ns external delay, 0.083 ns uncertainty and 0.05 ns setup | 10 levels of two-input gates, also from an input port to a register | 50 percent of the period outside the IP for inputs, 60 percent for outputs, as in the SDC template | No library chosen: 0.07 ns per level is assumed, with its wire and its share of the fan-out | Frequency: user, 2026-12-27. Budget and delay per level: ASM-008 |

The clock is fixed by the user. The library and corner are still open (TBD-002), so the depth target rests on the assumed delay per level (ASM-008). The APB manager and the TL-UL device run at the same 600 MHz and must meet the external half of the budget. The bridge has almost no register-to-register logic; the input paths of 13.2 set the frequency.

### 13.2 Deep combinational paths and architecture decisions

The depth is counted on the netlist of Yosys with a delay-driven ABC mapping to two-input gates and multiplexers, at PARA_ADDR_W = 32 and PARA_SRC_W = 8; the larger value of PARA_INTG_EN = 0 and 1 is given. A mapping that is not delay-driven gives up to 12 levels (TEST-017), so synthesis must optimize these paths for speed. The count shows the structure and is not a timing result; no cell library was available.

| Path ID | Block / function | Start register -> end register | Estimated depth (method) | Target | Decision | Latency or interface impact | Requirement |
|---|---|---|---|---|---|---|---|
| DP-001 | Setup detection, legality check and PPROT filter to the launch of the request | APB input ports -> reg_a_valid and both FSM state registers; a local error also goes to reg_pready, reg_pslverr and reg_prdata | 9 levels to the states, 7 to reg_a_valid, at most 8 to the response registers (Yosys netlist) | FREQ-001 | Meets the target with a faster structure: reg_a_valid is calculated from w_load and the present state, not from the next state, which had 11 levels | None: same cycles and ports | REQ-PERF-001 |
| DP-002 | Same check to the load enable of the channel A payload, 63 flip-flops, 77 with PARA_INTG_EN = 1 | APB input ports -> reg_a_addr, reg_a_data, reg_a_rd (enable) | 6 levels plus the fan-out tree, estimated at 2 to 3 levels (Yosys netlist) | FREQ-001 | Meets the target with little margin. The physical flow buffers or duplicates the enable | None | REQ-PERF-001 |
| DP-003 | Response check: source and opcode compare, error, read data gating | TL-UL channel D input ports -> reg_prdata, reg_pslverr, reg_pready | 8 levels (Yosys netlist) | FREQ-001 | Meets the target | None | REQ-ERR-003, REQ-ERR-004 |
| DP-004 | Integrity parity trees, PARA_INTG_EN = 1 | APB input ports -> reg_cmd_intg, reg_data_intg (data) | 5 levels, mostly XOR gates, which are slower than NAND gates (Yosys netlist) | FREQ-001 | Meets the target. The codes are calculated before the registers, so that the outputs stay flip-flop outputs | None | REQ-FUNC-009, REQ-IF-003 |

DP-001 is the critical path. Its 9 levels leave 0.078 ns per level, including wires and fan-out. If the real library still misses the budget, the integrator reduces the external APB delay, or a register stage is added on the APB inputs; the register stage costs one more Access cycle and changes REQ-PERF-001 to REQ-PERF-004.

## 14. RTL implementation contract

### 14.1 Required coding baseline

The VLSIT RTL Design Rules v2 in VLSIT_RTL_Design_Rule.md (REF-003) are the mandatory RTL coding authority. The RTL complies with it without local exceptions. Items that matter most for this IP: one module per file with the file name equal to the module name; a structural top (HIE-02); ANSI ports with `input wire` and `output logic`; `reg_`, `w_`, `p_ff_`, `p_com_` names; FSM names `reg_fsm_apb_current_state`, `w_fsm_apb_nxt_state`, `reg_fsm_tlul_current_state`, `w_fsm_tlul_nxt_state` with `ENUM_ST_*` members (ENM-04, ENM-05); parameters `PARA_*` with the three PAR-02 comment lines; at most 30 characters per name (NAM-07); comment lines of at most 100 characters; every flip-flop, including the payload registers, has the asynchronous reset of section 7.3 (SEQ-04, DEC-013).

### 14.2 RTL hierarchy

| Module | Responsibility | Parent / instance | Clock/reset domains | Interface |
|---|---|---|---|---|
| m_apb_tlul_bridge | Structural top: ports, parameters, interconnect wires and the three instances only | Top | CLK-CORE / RST-CORE | All ports of section 6.2 |
| m_apb_if | All APB-facing logic: Setup detect, legality check, APB FSM, response flops (reg_pready, reg_pslverr, reg_prdata) | m_apb_tlul_bridge / u_apb_if | CLK-CORE / RST-CORE | APB4 Completer ports and the internal wires of section 5.1 |
| m_tlul_if | All TL-UL-facing logic: channel A flops, TL-UL FSM, reg_d_ready, D-channel check | m_apb_tlul_bridge / u_tlul_if | CLK-CORE / RST-CORE | TL-UL host ports and the internal wires of section 5.1 |
| m_ctrl_sync | Synchronizer of the filter control; the only module with a library cell, u_dont_touch_sync2ff (VLSIT_CELL_SYNC_2FF_RN; the file in `rtl/` is a model that the library cell replaces) | m_apb_tlul_bridge / u_pprot_sync | CLK-CORE / RST-CORE | One level in, one level out |
| m_tlul_intg_gen | Combinational integrity generator, only with PARA_INTG_EN = 1 | m_tlul_if / gen_intg.u_intg_gen | None (combinational) | Request fields in, check bits out |

State is owned by `m_apb_if` and `m_tlul_if`. `m_apb_if` has no TL-UL port and `m_tlul_if` has no APB port (REQ-IF-007).

### 14.3 Synthesis assumptions

| Item | Value / source |
|---|---|
| Top / source file list | m_apb_tlul_bridge; `rtl/filelist.f`, the modules of section 14.2 and the synchronizer cell |
| Frontend version and options | Recorded per run (REF-003 SCP-02) |
| Parameters/configuration | CFG-BASE, CFG-NARROW, CFG-WIDE and CFG-INTG |
| Libraries/corners | Chosen by the integrator (TBD-002) |
| Memory flow | Not applicable: no memories |
| Lint rule configuration | The project lint set with `default_nettype none` checking; no waiver. The top joins the unused inputs in the net w_unused, which has no load and disappears in synthesis. The reasons of the remaining rule-check warnings are in `lint/README.md` |

## 15. Verification specification

### 15.1 Scope and strategy

Block-level simulation with directed tests and constrained-random traffic (decision of 2026-10-18). The environment has an APB Requester model that drives legal and illegal requests and varies the idle time between transfers, and a TL-UL device model that delays a_ready and d_valid, answers in the acceptance cycle, injects d_error and wrong opcode, sends responses with a foreign source before the real response, and sends orphan responses with a foreign and with the right source. It drives random values on the inputs that the bridge ignores (PPROT[2], d_param, d_size, d_sink, d_user), and it changes the PPROT filter control at any time between two clock edges. The APB protocol checks and the TL-UL rules of REF-005 are connected at the ports; they are written as clocked checks, because Icarus Verilog runs neither the OpenTitan module tlul_assert nor concurrent assertions. A scoreboard compares each TL-UL request and each APB completion with the APB transfer that caused it. Each run records its seed. Formal proof is not part of this plan (decision of 2026-10-18). The acceptance criterion is that every requirement in section 3 is covered by at least one passing test and that all coverage bins of 15.3 are hit.

### 15.2 Requirement-based test plan

| Test ID | Requirements | Scenario / stimulus | Expected result | Test type | Configuration |
|---|---|---|---|---|---|
| TEST-001 | REQ-RESET-001, REQ-IF-006 | Assert and release reset; observe outputs | All listed outputs 0 in reset (including o_tlul_a_opcode, o_tlul_a_address, o_tlul_a_data); o_tlul_d_ready becomes 1 at the first edge after release | Directed | All configurations |
| TEST-002 | REQ-FUNC-001, REQ-FUNC-002, REQ-FUNC-006, REQ-PERF-001 | Aligned write with PSTRB = 4'b1111 to a prompt device | PutFullData, size 2, mask 4'b1111, address and data correct; 3 Access cycles; PRDATA = 0 | Directed | All configurations |
| TEST-003 | REQ-FUNC-002, REQ-FUNC-003 | Random aligned reads and writes with random data | Scoreboard matches every request and completion | Constrained random | All configurations |
| TEST-004 | REQ-ERR-001, REQ-PERF-003 | Write with each of the 15 PSTRB values other than 4'b1111 | No TL-UL request; PREADY and PSLVERR in the first Access cycle; PRDATA = 0 | Directed | All configurations |
| TEST-005 | REQ-ERR-002, REQ-PERF-003 | Reads and writes with PADDR[1:0] = 2'b01, 2'b10, 2'b11 | Same as TEST-004 | Directed | All configurations |
| TEST-006 | REQ-FUNC-001, REQ-FUNC-003, REQ-FUNC-006, REQ-PERF-001 | Read with random data, PSTRB = 4'b0000 and also non-zero (ignored) | Get; PRDATA equals d_data; 3 Access cycles | Directed and random | All configurations |
| TEST-007 | REQ-ERR-003, REQ-FUNC-006 | Response with d_error = 1 on a read and on a write, with the expected and with every wrong d_opcode | PSLVERR = 1; PRDATA = 0 | Directed | All configurations |
| TEST-008 | REQ-ERR-004, REQ-ERR-005 | Every wrong d_opcode (7 values); and a response with every foreign d_source (2^PARA_SRC_W - 1 values), in the acceptance cycle and while waiting, before the real response (CFG-NARROW uses PARA_SRC_ID = 1) | Wrong d_opcode: PSLVERR = 1, PRDATA = 0. Foreign d_source: no completion; the transfer then completes with the data of its own response and PSLVERR = 0 | Directed | All configurations |
| TEST-009 | REQ-FUNC-005 | Every combination of 0 to 8 cycles of a_ready delay and a response delay of 0 (same cycle) to 7 cycles; random delays in the same ranges | Channel A stable while valid and not ready; request accepted once; Access phase of 2 + both delays | Directed and random | All configurations |
| TEST-010 | REQ-FUNC-007 | d_valid pulses while idle, before acceptance, and after the response, with a foreign and with the right d_source | Orphans discarded; no APB effect, also on o_apb_prdata while idle; next transfer correct | Directed and random | All configurations |
| TEST-011 | REQ-PERF-002 | Response in the acceptance cycle | 2 Access cycles | Directed | All configurations |
| TEST-012 | REQ-RESET-002 | Reset during A1, A2 and A3, of a write and of a read, with the filter off and on | Both FSMs idle after release; no request and no completion for the abandoned transfer | Directed | All configurations |
| TEST-013 | REQ-FUNC-004, REQ-PERF-003 | Back-to-back transfers of all kinds with random idle gaps | One outstanding request; intervals as in 10.4 | Constrained random | All configurations |
| TEST-014 | REQ-PARAM-001 | 7 legal and 12 illegal parameter sets, with the check instantiated (Icarus Verilog) and bound (slang) | Legal sets elaborate; every illegal set is reported with its rule | Elaboration, `make param` | All configurations |
| TEST-015 | REQ-VER-001 | The testbench fails when an assertion fails or never fires | No checker error in any run | Self-checking | All configurations |
| TEST-016 | REQ-RTL-001, REQ-IF-001, REQ-IF-002, REQ-CLK-001, REQ-CLK-002 | Rule check and lint; on the Yosys netlist: one clock and one reset on every flip-flop, and the asynchronous input drives only a chain of two flip-flops. This is a structural check, not a run of a sign-off CDC tool | No error; one crossing, CDC-001 | Static, `make check lint struct` | All configurations |
| TEST-017 | REQ-IF-003, REQ-IF-007 | Structural check that every non-constant output is driven by a flip-flop Q pin, and that the module boundaries are as in 14.2 | No violation | Static, `make struct` | All configurations |
| TEST-018 | REQ-DFT-001 | Structural check of the Yosys netlist | No latch, loop, tri-state, memory or gated clock | Static, `make struct` | All configurations |
| TEST-019 | REQ-FUNC-008, REQ-PERF-004 | Back-to-back transfers with i_apb_psel held at 1 and only i_apb_penable changing, in every ordered pair of write, read, illegal-strobe write and misaligned access, with a prompt device, a same-cycle response and a device error; then the same with one and with several idle cycles between transfers | Every transfer completes correctly in order; Setup-to-Setup intervals as in 10.4; no TL-UL request for the illegal ones; scoreboard match | Directed and constrained random | All configurations |
| TEST-020 | REQ-ERR-006, REQ-CLK-002 | All 8 PPROT values, write and read, with the filter off and on; 64 changes of the control at different times, 0 to 3 cycles before a transfer; random changes during random traffic | Rejected accesses get PSLVERR in the first Access cycle and no TL-UL request; a change is effective after exactly two clock edges | Directed and random | All configurations (PARA_PPROT_CHK = 1, 2 and 3) |
| TEST-021 | REQ-FUNC-009 | All tests with PARA_INTG_EN = 1, at PARA_ADDR_W = 32 and 16 | a_user of every request equals an independent model of the codes, built from the columns of the OpenTitan matrices | Directed and random | CFG-INTG |
| TEST-022 | REQ-VER-001 | Faulty copies of the RTL (`verification/tests/run_mutation.py`) | The testbench or the structural check rejects every copy | Mutation run, `make mutation` | All configurations |

### 15.3 Assertions and coverage

The properties are written as clocked checks in `verification/tests/verificationapb_tlul_protocol_assertions.sv`, because Icarus Verilog has no concurrent assertions; each check samples as a concurrent assertion would. The names APB-nn, TL-nn and CROSS-nn are the names of the checks in that file.

| SVA ID | TOP REQ IDs and behavior / collision | Sampled trigger or invariant condition | Required or forbidden observable outcome | Response cycle or allowed window | Clock / edge and reset, disable or re-enable conditions | Modes / configurations | Checker owner / source set and acceptance criterion |
|---|---|---|---|---|---|---|---|
| SVA-001 | REQ-IF-004 / OP-001, OP-002, OP-003, OP-004 | o_apb_pready = 1 or o_apb_pslverr = 1 | o_apb_pready = 1 only with i_apb_psel = 1 and i_apb_penable = 1, and not in two cycles in a row; o_apb_pslverr = 1 only with o_apb_pready = 1 | Same edge; next edge for the length of one cycle | Rising edge of i_clk_core, sampled before the update of the flip-flops. Off while i_rst_n_core = 0 and at the first edge after release; on from the second edge | All configurations | `apb_tlul_protocol_assertions`, checks APB-08, APB-09 and APB-13; never fails and is exercised in every run |
| SVA-002 | REQ-FUNC-005 / OP-005 | o_tlul_a_valid = 1 and i_tlul_a_ready = 0 | o_tlul_a_valid stays 1 and opcode, size, source, address, mask and data keep their value | Next edge | Rising edge of i_clk_core, sampled before the update of the flip-flops. Off while i_rst_n_core = 0 and at the first edge after release; on from the second edge | All configurations | `apb_tlul_protocol_assertions`, check TL-08; never fails and is exercised in every run |
| SVA-003 | REQ-FUNC-004 / OP-005, COL-007 | Request accepted (o_tlul_a_valid = 1 and i_tlul_a_ready = 1) | No earlier request is without its response | Same edge | Rising edge of i_clk_core, sampled before the update of the flip-flops. Off while i_rst_n_core = 0 and at the first edge after release; on from the second edge | All configurations | `apb_tlul_protocol_assertions`, check TL-09; never fails and is exercised in every run |
| SVA-004 | REQ-FUNC-002, REQ-FUNC-003 / OP-001, OP-002 | o_tlul_a_valid = 1 | Opcode PutFullData or Get, size of 4 bytes, full and contiguous mask, address aligned to the size (REF-005 legalAOpcode, sizeMatchesMask, addrSizeAligned, contigMask) | Same edge | Rising edge of i_clk_core, sampled before the update of the flip-flops. Off while i_rst_n_core = 0 and at the first edge after release; on from the second edge | All configurations | `apb_tlul_protocol_assertions`, checks TL-01, TL-03, TL-04, TL-05 and TL-18; never fails and is exercised in every run |
| SVA-005 | REQ-IF-005 / OP-001, OP-002 | o_tlul_a_valid = 1 | a_param = 0, a_size = 2, a_mask = 4'b1111 and a_source = PARA_SRC_ID | Same edge | Rising edge of i_clk_core, sampled before the update of the flip-flops. Off while i_rst_n_core = 0 and at the first edge after release; on from the second edge | All configurations | `apb_tlul_protocol_assertions`, checks TL-02, TL-17 and TL-18; never fails and is exercised in every run |
| SVA-006 | REQ-IF-006 / OP-007 | Every clock edge | o_tlul_d_ready = 0 in reset and 1 after release | In reset: from the second clock edge of the run. After release: from the second edge, which samples the value set by the first | Rising edge of i_clk_core; one check runs in reset, the other after it | All configurations | `apb_tlul_protocol_assertions`, checks TL-15 and TL-19; never fails and is exercised in every run |
| SVA-007 | REQ-ERR-001, REQ-ERR-002 / OP-003, COL-005 | Setup cycle with an illegal strobe or address, or rejected by the filter | o_apb_pready = 1, o_apb_pslverr = 1, o_apb_prdata = 0 and o_tlul_a_valid = 0 | Next edge | Rising edge of i_clk_core, sampled before the update of the flip-flops. Off while i_rst_n_core = 0 and at the first edge after release; on from the second edge | All configurations | `apb_tlul_protocol_assertions`, check CROSS-02; never fails and is exercised in every run |
| SVA-008 | REQ-FUNC-001, REQ-FUNC-002, REQ-FUNC-003 / OP-001, OP-002 | Setup cycle with a legal request | o_tlul_a_valid = 1 with the opcode, the address and, for a write, the data of the Setup cycle. o_tlul_a_valid never rises without a Setup cycle before it | Next edge | Rising edge of i_clk_core, sampled before the update of the flip-flops. Off while i_rst_n_core = 0 and at the first edge after release; on from the second edge | All configurations | `apb_tlul_protocol_assertions`, checks CROSS-03 and TL-16; never fails and is exercised in every run |
| SVA-009 | REQ-FUNC-007, REQ-ERR-005 / OP-006, COL-002, COL-003 | i_tlul_d_valid = 1 and o_tlul_d_ready = 1 while no request is accepted, or with a foreign d_source | o_apb_pready = 1 only for a rejected Setup cycle of the same edge; otherwise o_apb_prdata keeps its value; o_tlul_a_valid = 1 exactly for a launch at the same edge or a request that still waits | Next edge | Rising edge of i_clk_core, sampled before the update of the flip-flops. Off while i_rst_n_core = 0 and at the first edge after release; on from the second edge | All configurations | `apb_tlul_protocol_assertions`, check TL-21; never fails and is exercised in every run |
| SVA-010 | REQ-FUNC-008 / COL-006 | i_apb_psel = 1 and i_apb_penable = 0, also directly after a PREADY cycle | o_tlul_a_valid = 1 (legal request) or o_apb_pready = 1 (illegal request) | Next edge | Rising edge of i_clk_core, sampled before the update of the flip-flops. Off while i_rst_n_core = 0 and at the first edge after release; on from the second edge | All configurations | `apb_tlul_protocol_assertions`, checks CROSS-02 and CROSS-03; COV-005 shows the direct sequence; never fails and is exercised in every run |
| SVA-013 | REQ-FUNC-009 / OP-008 | o_tlul_a_valid = 1 | o_tlul_a_user = {zeros, 4'h9, cmd_intg, data_intg}, with the check bits of an independent model | Same edge | Rising edge of i_clk_core, sampled before the update of the flip-flops. Off while i_rst_n_core = 0 and at the first edge after release; on from the second edge | CFG-INTG | `apb_tlul_protocol_assertions`, check TL-20; never fails and is exercised in every run |
| SVA-014 | REQ-ERR-006 / OP-003, COL-005, COL-008 | Setup cycle that the filter rejects | o_apb_pready = 1, o_apb_pslverr = 1, o_apb_prdata = 0 and o_tlul_a_valid = 0 | Next edge | Rising edge of i_clk_core, sampled before the update of the flip-flops. Off while i_rst_n_core = 0 and at the first edge after release; on from the second edge | All configurations | `apb_tlul_protocol_assertions`, check APB-16; never fails and is exercised in every run |
| SVA-015 | REQ-IF-005 / OP-001, OP-002 | o_tlul_a_valid = 1 | o_tlul_a_user = 0 | Same edge | Rising edge of i_clk_core, sampled before the update of the flip-flops. Off while i_rst_n_core = 0 and at the first edge after release; on from the second edge | CFG-BASE, CFG-NARROW, CFG-WIDE | `apb_tlul_protocol_assertions`, check TL-20 with PARA_INTG_EN = 0; never fails and is exercised in every run |
| SVA-016 | REQ-FUNC-006, REQ-ERR-003, REQ-ERR-004 / OP-001, OP-002, OP-004, COL-004 | Response with d_source = PARA_SRC_ID to an accepted request | o_apb_pready = 1; o_apb_pslverr = 1 exactly when d_error = 1 or d_opcode is wrong; o_apb_prdata = d_data for a read without error, otherwise 0 | Next edge | Rising edge of i_clk_core, sampled before the update of the flip-flops. Off while i_rst_n_core = 0 and at the first edge after release; on from the second edge | All configurations | `apb_tlul_protocol_assertions`, check CROSS-01; never fails and is exercised in every run. COV-002 shows d_error and a wrong d_opcode in one response (COL-004) |
| SVA-017 | REQ-IF-004 / OP-001, OP-002, OP-003, OP-004 | o_apb_pready = 1 | The cycle before had a response with d_source = PARA_SRC_ID to an accepted request, or a rejected Setup cycle | Previous edge | Rising edge of i_clk_core, sampled before the update of the flip-flops. Off while i_rst_n_core = 0 and at the first edge after release; on from the second edge | All configurations | `apb_tlul_protocol_assertions`, check APB-17; never fails and is exercised in every run |
| SVA-018 | REQ-FUNC-006 / OP-001, OP-002, OP-004 | o_apb_pready = 0 | o_apb_prdata has the value of the previous cycle, also while the bus is idle | Same edge | Rising edge of i_clk_core, sampled before the update of the flip-flops. Off while i_rst_n_core = 0 and at the first edge after release; on from the second edge | All configurations | `apb_tlul_protocol_assertions`, check APB-18; never fails and is exercised in every run |

Two properties check the Requester, not the bridge. They belong to an assumption, so no requirement of section 3 owns them:

| Property / coverage ID | Intent | Requirements | Checker / source set | Acceptance criterion |
|---|---|---|---|---|
| SVA-011 | i_apb_psel and i_apb_penable stay 1 from the first Access cycle until o_apb_pready = 1, and a Setup cycle is followed by an Access cycle (checks APB-02 and APB-03) | ASM-001, DEP-002 | Verification source set; bind it in the SoC simulation too | Never fails |
| SVA-012 | No Access phase (i_apb_psel = 1 and i_apb_penable = 1) in the first cycle after reset release (check APB-15) | ASM-001, DEP-002 | Verification source set; bind it in the SoC simulation too | Never fails |

Functional coverage:

| Property / coverage ID | Intent | Requirements | Checker / source set | Acceptance criterion |
|---|---|---|---|---|
| COV-001 | All 16 PSTRB values on writes, reads with PSTRB = 0 and non-zero | REQ-FUNC-002, REQ-ERR-001 | Verification source set | All bins hit |
| COV-002 | Error kinds: d_error, wrong opcode, both in one response, foreign source discarded, illegal strobe (write only), misaligned address, unprivileged and non-secure access rejected, on read and write | REQ-ERR-001 to REQ-ERR-006 | Verification source set | All bins hit |
| COV-003 | a_ready wait cycles (0 to 8) and response delay (same cycle, and 1 to 7 cycles after the acceptance) | REQ-PERF-001, REQ-PERF-002 | Verification source set | All bins hit |
| COV-004 | Orphan response before acceptance, while idle, and after the response | REQ-FUNC-007 | Verification source set | All bins hit |
| COV-005 | Back-to-back pairs with i_apb_psel held high: write to write, write to read, read to write, read to read, and each of them to and from an illegal request; also the same pairs with 1 and with 2 or more idle cycles between | REQ-FUNC-008, REQ-PERF-004 | Verification source set | All bins hit |
| COV-006 | Filter off and on with every PPROT[1:0]; the level rises and falls | REQ-ERR-006, REQ-CLK-002 | Verification source set | All bins hit |

Assertions and coverage live outside the synthesis file list. The checkers sample channel A only while o_tlul_a_valid is 1, as REF-005 requires. The coverage bins are counters in `verification/env/apb_tlul_coverage.sv`; a run fails when a bin is not hit, except the bins that PARA_PPROT_CHK makes impossible. The counters of COV-002 are the sticky error-kind counters of section 12. The last results, with tool versions and the hash of each RTL file, are in `verification/docs/test_results.md`.

### 15.4 Formal, CDC, and RDC

| Analysis | Scope | Assumptions / constraints | Evaluation method |
|---|---|---|---|
| Formal | **Not required (confirmed by user, 2026-10-18):** verification is by simulation and assertions only | Not applicable | Not applicable |
| CDC / RDC | Whole IP | Single clock, single reset, one asynchronous input | Structural check of the netlist: one crossing, CDC-001 (TEST-016). A sign-off CDC and RDC tool has not been run; the integrator runs it in the SoC |

## 16. DFT and testability

| Topic | Requirement / decision |
|---|---|
| Scan architecture and scan eligibility | All flip-flops are scan-eligible: no latch, no combinational loop, no tri-state, no clock gating, no derived clock (REQ-DFT-001) |
| Scan/test clocks, controls, reset behavior | The SoC controls the scan clock and any reset override in its wrapper or reset controller (REF-003 RST-04); the IP has no DFT ports |
| Test-mode entry/exit and safe state | Handled by the SoC; the IP is in the idle state after reset |
| MBIST, memory repair, LBIST | **Not required (confirmed by user, 2026-10-18):** no memory in the IP |
| Test access, wrappers, test points | **Not required (confirmed by user, 2026-10-18):** only the general scan rule above applies |
| Clock-gating test enable | **Not required (confirmed by user, 2026-10-18):** no clock gating |
| ATPG constraints and exclusions | **Not required (confirmed by user, 2026-10-18):** none beyond the general scan rule |
| DFT insertion architecture and generated test artifacts | **Not required (confirmed by user, 2026-10-18):** defined by the SoC DFT flow |

## 17. Physical design and timing integration

### 17.1 Timing constraints and budgets

`sdc/m_apb_tlul_bridge.sdc` is a template of the tables below. Its numbers are examples and have not been checked with a library or a timing tool; the integrator replaces them. The SoC owns the clock source and the interface delays.

#### 17.1.1 Clock and analysis scenarios

| Clock ID | Port / source object | Primary/generated and master | Period, waveform, phase / ratio | Latency / uncertainty / transition | Clock group / mode | Constraint source |
|---|---|---|---|---|---|---|
| CLK-CORE | i_clk_core | Primary | 1.667 ns (600 MHz), 50 percent duty cycle | Set by the integrator; the template uses 5 percent uncertainty | One group; functional mode | `sdc/m_apb_tlul_bridge.sdc` |

#### 17.1.2 Interface timing budgets

| Interface / port group | Direction | Reference clock | External min / max delay | Input transition / output load | IP timing budget | Mode / condition | Constraint source |
|---|---|---|---|---|---|---|---|
| APB4 inputs (psel, penable, pwrite, paddr, pprot, pstrb, pwdata) | Input | CLK-CORE | Set by the integrator | Set by the integrator | Critical: the Setup detect and the legality check drive the load enable of the channel-A flops in the same cycle, so the budget is one cycle minus setup minus the fan-out of about 66 flip-flops. Reference budget: at most 50 percent of the cycle outside the IP. With PARA_INTG_EN = 1 the parity trees (up to 32 inputs) are on the data path in the same cycle | Functional | `sdc/m_apb_tlul_bridge.sdc` |
| TL-UL inputs (a_ready, d_valid, d_opcode, d_source, d_error, d_data) | Input | CLK-CORE | Set by the integrator | Set by the integrator | The response check (compare of d_opcode and d_source, OR with d_error) feeds the response flops and the FSM next-state logic in the same cycle | Functional | `sdc/m_apb_tlul_bridge.sdc` |
| APB4 and TL-UL outputs | Output | CLK-CORE | Set by the integrator | Set by the integrator | Every changing output is a flip-flop Q pin: one cycle minus clock-to-output (REQ-IF-003) | Functional | `sdc/m_apb_tlul_bridge.sdc` |

#### 17.1.3 Timing exception inventory

The longest combinational path has 9 levels of two-input gates with a delay-driven mapping and up to 12 without it (TEST-017, section 13.2). The integrator checks it with the real library. All other paths are single-cycle.

| Exception ID | Type / SDC command | From | Through | To | Value and setup/hold/min/max meaning | Mode / condition | Technical rationale |
|---|---|---|---|---|---|---|---|
| TE-001 | set_false_path | i_ctrl_pprot_filter_en | Not applicable | First flip-flop of u_pprot_sync | No timing check on the asynchronous input | All | CDC-001: 2-FF synchronizer of one quasi-static bit |

### 17.2 Physical assumptions

| Topic | Requirement / assumption |
|---|---|
| Hard/memory macros and views | None |
| Floorplan, placement region, pin placement | No requirement; the integrator should place the APB pins and the TL-UL pins on the side of their buses |
| Utilization/congestion target | Not applicable (small block) |
| Power intent, clock/reset trees | Single clock and reset net from the SoC trees |
| High-fanout controls, physical-only cells | The channel-A load enable fans out to about 66 flip-flops; the integrator may buffer or duplicate it |
| ECO/spare cells | Decided by the integrator |
| Extraction and timing-analysis corners | Decided by the integrator |
| Delivery form: RTL/netlist/hardened layout | Soft RTL |

## 18. Security, safety, and reliability

| Topic | Requirement / rationale | Verification method / expected behavior |
|---|---|---|
| Security boundary and threat assumptions | The bridge makes one security decision, the optional PPROT filter (DEC-018). It gives no other protection: after the bridge all accesses look the same, as one TL-UL host with one privilege level, so a fabric cannot tell a privileged, secure or instruction access from any other | TEST-020 |
| Access control / privilege | The integrator shall either switch the filter on with i_ctrl_pprot_filter_en, or filter PPROT before the bridge, when unprivileged or non-secure software can reach the APB port. The control register shall be writable only by trusted software. PPROT[2] (instruction) is never used | TEST-020; integration check |
| Secure clearing / zeroization | **Not required (confirmed by user, 2026-10-18):** the payload flops hold no secret beyond one transfer | Not applicable |
| Information leakage / side channels | **Not required (confirmed by user, 2026-10-18):** no secret-dependent timing | Not applicable |
| ECC/parity and fault detection | With PARA_INTG_EN = 1 the bridge generates the command and data integrity of the request (REQ-FUNC-009). The path from the APB port to the integrity flops is not protected, and the response integrity is not checked (DEC-017) | TEST-021 |
| Safety goal / integrity level | **Not required (confirmed by user, 2026-10-18):** no safety goal is assigned to this IP | Not applicable |
| Diagnostics, fail-safe state, recovery | **Not required (confirmed by user, 2026-10-18):** no timeout or recovery mechanism in the IP (DEC-003) | Not applicable |

## 19. Requirement-to-verification traceability

| Requirement ID | RTL module/location | Test/property | Verification method / analysis | Configuration | Behavior / collision and module reference |
|---|---|---|---|---|---|
| REQ-FUNC-001 | m_apb_if, m_tlul_if | TEST-002, TEST-006, SVA-008 | Simulation, assertion | All configurations | OP-001, OP-002 |
| REQ-FUNC-002 | m_apb_if, m_tlul_if | TEST-002, TEST-003, SVA-004, SVA-008, COV-001 | Simulation, assertion, coverage | All configurations | OP-001 |
| REQ-FUNC-003 | m_apb_if, m_tlul_if | TEST-003, TEST-006, SVA-004, SVA-008 | Simulation, assertion | All configurations | OP-002 |
| REQ-FUNC-004 | m_apb_if, m_tlul_if | TEST-013, SVA-003 | Simulation, assertion | All configurations | OP-005, COL-007 |
| REQ-FUNC-005 | m_tlul_if | TEST-009, SVA-002, COV-003 | Simulation, assertion | All configurations | OP-005 |
| REQ-FUNC-006 | m_apb_if, m_tlul_if | TEST-002, TEST-006, TEST-007, SVA-016, SVA-018 | Simulation, assertion | All configurations | OP-001, OP-002, OP-004 |
| REQ-FUNC-007 | m_tlul_if | TEST-010, SVA-009, COV-004 | Simulation, assertion, coverage | All configurations | OP-006, COL-002 |
| REQ-FUNC-008 | m_apb_if | TEST-019, SVA-010, COV-005 | Simulation, assertion, coverage | All configurations | COL-006 |
| REQ-FUNC-009 | m_tlul_intg_gen, m_tlul_if | TEST-021, SVA-013 | Simulation, assertion | CFG-INTG | OP-008 |
| REQ-IF-001 | m_apb_tlul_bridge | TEST-016 | Lint, review | All configurations | Not applicable: static or environment check |
| REQ-IF-002 | m_apb_tlul_bridge | TEST-016 | Lint, review | All configurations | Not applicable: static or environment check |
| REQ-IF-003 | m_apb_if, m_tlul_if | TEST-017 | Static structural check | All configurations | Not applicable: static or environment check |
| REQ-IF-004 | m_apb_if | SVA-001, SVA-017 | Assertion, APB protocol checker | All configurations | OP-001, OP-002, OP-003, OP-004 |
| REQ-IF-005 | m_tlul_if | SVA-005 | Assertion | All configurations | OP-001, OP-002 |
| REQ-IF-005 | m_tlul_if | SVA-015 | Assertion | CFG-BASE, CFG-NARROW, CFG-WIDE | OP-001, OP-002 |
| REQ-IF-006 | m_tlul_if | TEST-001, SVA-006 | Simulation, assertion | All configurations | OP-007 |
| REQ-IF-007 | m_apb_tlul_bridge | TEST-017 | Hierarchy review | All configurations | Not applicable: static or environment check |
| REQ-ERR-001 | m_apb_if | TEST-004, SVA-007, COV-001, COV-002 | Simulation, assertion, coverage | All configurations | OP-003, COL-005 |
| REQ-ERR-002 | m_apb_if | TEST-005, SVA-007, COV-002 | Simulation, assertion, coverage | All configurations | OP-003, COL-005 |
| REQ-ERR-003 | m_tlul_if | TEST-007, SVA-016, COV-002 | Simulation, assertion, coverage | All configurations | OP-004, COL-004 |
| REQ-ERR-004 | m_tlul_if | TEST-008, SVA-016, COV-002 | Simulation, assertion, coverage | All configurations | OP-004, COL-004 |
| REQ-ERR-005 | m_tlul_if | TEST-008, SVA-009, COV-002 | Simulation, assertion, coverage | All configurations | COL-003 |
| REQ-ERR-006 | m_apb_if | TEST-020, SVA-014, COV-002, COV-006 | Simulation, assertion, coverage | All configurations | OP-003, COL-005, COL-008 |
| REQ-CLK-001 | m_apb_tlul_bridge | TEST-016 | Structural CDC check | All configurations | Not applicable: static or environment check |
| REQ-CLK-002 | m_ctrl_sync | TEST-016, TEST-020, COV-006 | Structural CDC check, simulation | All configurations | COL-008 |
| REQ-RESET-001 | m_apb_if, m_tlul_if | TEST-001 | Reset test | All configurations | OP-007 |
| REQ-RESET-002 | m_apb_if, m_tlul_if | TEST-012 | Simulation | All configurations | COL-009 |
| REQ-PARAM-001 | m_apb_tlul_bridge | TEST-014 | Elaboration check | All configurations | Not applicable: static or environment check |
| REQ-PERF-001 | m_apb_if, m_tlul_if | TEST-002, TEST-006, COV-003 | Simulation | All configurations | OP-001, OP-002 |
| REQ-PERF-002 | m_apb_if, m_tlul_if | TEST-011, COV-003 | Simulation | All configurations | COL-001 |
| REQ-PERF-003 | m_apb_if | TEST-004, TEST-005, TEST-013 | Simulation | All configurations | OP-003, COL-006 |
| REQ-PERF-004 | m_apb_if | TEST-019, COV-005 | Simulation, coverage | All configurations | COL-006 |
| REQ-RTL-001 | All modules | TEST-016 | Lint, review | All configurations | Not applicable: static or environment check |
| REQ-VER-001 | Verification source set | TEST-015, TEST-022 | Self-checking run, mutation run | All configurations | Not applicable: static or environment check |
| REQ-DFT-001 | All modules | TEST-018 | Static rule check | All configurations | Not applicable: static or environment check |

## 20. Assumptions, dependencies, and decisions

| ID | Type | Assumption / dependency / unresolved decision | Technical impact / version / configuration | Resolution / status |
|---|---|---|---|---|
| ASM-001 | Assumption | The APB Requester follows REF-001: a transfer starts with a Setup phase (PSEL = 1, PENABLE = 0) and keeps address and control stable until PREADY | The capture at the Setup edge relies on it. A transfer that starts with PENABLE = 1 (for example after a reset applied to the bridge only) is never answered | Open; APB checker (TEST-015). Back-to-back transfers with PSEL held high are valid and supported (DEC-014) |
| ASM-002 | Assumption | The TL-UL device returns exactly one response per request and no response before acceptance, and obeys REF-005 | A device that never answers blocks the bridge (DEC-003) | Open; integration check |
| ASM-003 | Assumption | Data width 32 bits (DW = 32, DBW = 4, SZW = 2) and the OpenTitan default of 8-bit source ID | Section 6.2 | Announced to the designer, not contested |
| ASM-004 | Assumption | The module is named `m_apb_tlul_bridge`; TL-UL ports use the tag `tlul` | Section 6.2 | Announced to the designer, not contested |
| ASM-005 | Assumption | A width parameter PARA_A_USER_W is needed to declare o_tlul_a_user; it was not in the parameter list the designer approved (answer 4A). The parameter PARA_A_USER was removed on 2026-10-18 and o_tlul_a_user is driven to '0 | One extra parameter, no behavior | Confirmed by the designer, 2026-10-18; default width 1 (lowest) because the bits carry a fixed value without the integrity |
| ASM-006 | Assumption | The real-world applications of section 1.4 are proposed by the author from the common industrial use of this kind of block and confirmed by the user | Section 1.4 only; no requirement depends on them | Confirmed by the user, 2026-11-02 |
| ASM-008 | Assumption | At 600 MHz: 50 percent of the period outside the IP on the inputs, 5 percent uncertainty, 0.05 ns setup and 0.07 ns per level of logic | Section 13.1 and the SDC template | Proposed by the author, 2026-12-27; to be confirmed with the library and the SoC budget |
| DEC-001 | Decision | Only full-strobe writes (PSTRB = 4'b1111) and word-aligned addresses are accepted; every other write PSTRB (including 4'b0000) and every misaligned address returns PSLVERR with no TL-UL request | Partial writes are not available through this bridge. TL-UL PutPartialData is never issued | Confirmed by the designer, 2026-10-18 |
| DEC-002 | Decision | Single outstanding request; early launch: the request is captured at the Setup edge so that channel A is valid in the first Access cycle | 3 Access cycles with a prompt device; a_valid comes from a flop | Confirmed by the designer, 2026-10-18 |
| DEC-003 | Decision | No timeout and no drain mechanism; the SoC watchdog handles a device that never answers, or that never answers with the d_source of the request | The APB Requester waits indefinitely (ERR-006) | Confirmed by the designer, 2026-10-18 |
| DEC-004 | Decision | Replaced by DEC-017. Before 2026-12-26: a_user is driven to zero and no bus integrity is generated or checked | None | Replaced, 2026-12-26 |
| DEC-005 | Decision | "Every output comes from a flip-flop" is applied to all outputs that can change. Outputs that never change after reset (a_param, a_size, a_mask, a_source, a_user, a_opcode[1:0], a_address[1:0]) are constant tie-offs, not flip-flops | They have no logic and no glitch; adding flops with a constant D input would be removed by synthesis | Confirmed by the designer, 2026-10-18 (tie-off, no flip-flop needed) |
| DEC-006 | Decision | The ports d_param, d_size, d_sink and d_user are present but unused; d_size and d_param are not checked. The width-only parameters PARA_D_SINK_W and PARA_D_USER_W default to 1 (lowest) | The full OpenTitan port set eases integration; the unused inputs are joined in the net w_unused, so no lint waiver is needed | Port presence confirmed by the designer, 2026-10-18; the two width parameters closed with BUG-010, 2026-12-26 |
| DEC-007 | Decision | Replaced by DEC-018. Before 2026-12-26: PPROT is accepted and always ignored | None | Replaced, 2026-12-26 |
| DEC-008 | Decision | A response with d_source different from PARA_SRC_ID is discarded and the bridge keeps waiting. A response with the right d_source is checked for d_error and d_opcode; any failure gives PSLVERR = 1 and PRDATA = 0 | Replaces the answer 3B of 2026-10-18 for d_source, which ended the transfer with PSLVERR = 1 and let the late real response complete the next transfer with old data (BUG-001). Cost: a device or fabric that corrupts d_source makes the Requester wait (ERR-006) | Confirmed by the designer, 2026-10-18; d_source part changed by the designer, 2026-12-26 |
| DEC-009 | Decision | Error kinds are not stored in the RTL; the sticky error observation is a verification-only counter in the verification source set. PRDATA is 0 on every error and write completion and holds its last value otherwise | Answer 1A asked for a simulation-only sticky flag; placing it in the RTL would leave dead logic | Confirmed by the designer, 2026-10-18 (no sticky flag in the RTL) |
| DEC-010 | Decision | reg_d_ready is a flop reset to 0 with D = 1: o_tlul_d_ready is 0 in reset and 1 from the first edge after release | Satisfies answers 1A (0 after reset) and 2A (constant 1); a request cannot be outstanding in the first cycle | Confirmed by the designer, 2026-10-18 |
| DEC-011 | Decision | The data width is fixed at 32 bits; no data-width parameter | APB4 and TL-UL profile of this project | Confirmed by the designer (answer 4A) |
| DEC-012 | Decision | Clock `i_clk_core` and reset `i_rst_n_core` (REF-003 PRT-02 suggests `apb`; one clock serves both buses so a neutral domain name is used) | Naming only | Announced, not contested |
| DEC-013 | Decision | All flip-flops, including the payload registers reg_a_rd, reg_a_addr and reg_a_data, are reset to 0 | Every flop-driven output is defined after reset; costs about 66 resettable flops instead of plain flops | Confirmed by the designer, 2026-10-18 |
| DEC-014 | Decision | The Setup phase is recognized by the levels i_apb_psel = 1 and i_apb_penable = 0, never by an edge of i_apb_psel, so back-to-back transfers with i_apb_psel held high are supported with no added idle cycle | Section 5.3; REQ-FUNC-008 | Requested and confirmed by the designer, 2026-10-18 |
| DEC-015 | Decision | PARA_SRC_ID is limited to the source bits that survive the fabric; 0 is recommended. The RTL is not changed | Section 8; closes BUG-002 | Confirmed by the designer, 2026-12-26 |
| DEC-016 | Decision | The APB Requester, the bridge and the TL-UL side are always reset together. The bridge has no abort or drain logic for a partial reset | Section 7.3; the SoC never resets the Requester alone; closes BUG-003 | Confirmed by the designer, 2026-12-26 |
| DEC-017 | Decision | The bridge generates the OpenTitan bus integrity in a_user when PARA_INTG_EN = 1. The default 0 keeps a_user at zero for a fabric without integrity checking. instr_type always marks a data access. The response integrity in d_user is not checked | Section 9.1; 14 more flip-flops and parity logic in the Setup cycle; no added cycle; closes BUG-004, OI-001 and TBD-001 | Confirmed by the designer, 2026-12-26 (generation in the RTL) and 2027-01-01 (default value 0, fixed instr_type, unchecked response integrity) |
| DEC-018 | Decision | One new input, i_ctrl_pprot_filter_en, selects whether PPROT is ignored (0) or filtered (1). It comes from an external control register, is asynchronous, and passes a 2-FF synchronizer. PARA_PPROT_CHK selects what the filter rejects; the default rejects unprivileged and non-secure accesses | REQ-ERR-006, REQ-CLK-002, sections 7.2 and 18; closes BUG-005 | Confirmed by the designer, 2026-12-26 (input and synchronizer) and 2027-01-01 (the default filter rejects unprivileged and non-secure accesses). The reset value 0 was chosen by the author |
| DEP-001 | Dependency | A TL-UL fabric or device that follows REF-002 and REF-005 | Interface behavior | Integration |
| DEP-002 | Dependency | A reset controller that releases the reset synchronously to i_clk_core and resets the APB Requester and the TL-UL side (fabric and device) together with the bridge, in the sequence of section 7.3; this is mandatory. REF-002 notes that TileLink 1.7.1 asks hosts to hold valid low for 100 cycles in reset; the bridge drives valid low while reset is asserted, the length is set by the SoC | REQ-RESET-001, REQ-RESET-002 | Integration |
| DEP-003 | Dependency | The integrator counts the source bits N that the M:1 sockets between the bridge and the device add, and keeps PARA_SRC_ID below 2^(PARA_SRC_W - N) | A larger value hangs every legal access (section 8, ERR-006) | Integration |
| TBD-001 | Closed | Layout and width of a_user | Section 9.1: tl_a_user_t of REF-007, 23 bits | Closed 2026-12-26 with DEC-017 |
| TBD-002 | Open decision | Library and corner, and the area and power targets that depend on them; the frequency is fixed at 600 MHz | Section 13; timing is not proven without them | Needs the integrator |
| OI-001 | Closed | OpenTitan devices that check the integrity answer a request without it with d_error | PARA_INTG_EN = 1 is required for such devices | Closed 2026-12-26 with DEC-017 |
| OI-002 | Open item | Whether an APB master can ever issue a first Access cycle without a preceding Setup phase in the target SoC (ASM-001) | A hang would result | Integration check |
| OI-003 | Open item | The base TileLink specification (REF-006) was not available to the author | REF-005 section references are not cross-checked | User to supply the PDF |
| OI-004 | Closed | Clock frequency | 600 MHz, sections 7.1, 13.1 and 17.1.1 and the SDC template | Closed 2026-12-27 by the user |
| OI-005 | Closed | Shorter equation of reg_a_valid for 600 MHz | DP-001 meets the target | Closed 2026-12-27: approved by the user and applied in `m_tlul_if` |

## 21. Glossary

| Term / acronym | Definition |
|---|---|
| APB | Arm AMBA Advanced Peripheral Bus |
| Requester / Completer | APB terms of REF-001 for master and subordinate |
| TL-UL | TileLink Uncached Lightweight, the bus of the OpenTitan project |
| Host / manager | The TL-UL agent that issues requests (this bridge) |
| PSTRB / a_mask | Byte-lane write strobes of APB4 and of TL-UL |
| PutFullData, Get | TL-UL request opcodes 3'b000 and 3'b100 |
| AccessAck, AccessAckData | TL-UL response opcodes 3'b000 and 3'b001 |
| Setup / Access phase | The first cycle and the following cycles of an APB transfer |
| Early launch | Capture of the request at the Setup edge so that TL-UL channel A is valid in the first Access cycle |
| Orphan response | A TL-UL response for which no request has been accepted |
| MuBi4 | Four-bit coded boolean of OpenTitan: 4'h6 true, 4'h9 false |
| SECDED | Code that corrects one and detects two wrong bits; here only its check bits are generated |
| FSM | Finite-state machine |

## 22. References used to shape this template

1. Arm AMBA APB Protocol Specification, IHI 0024 Issue D, [IHI 0024 Issue D](https://developer.arm.com/documentation/ihi0024/d/) (licensed): signals, transfers, error response, operating states, signal validity.
2. OpenTitan TL-UL bus specification, [README.md](https://github.com/lowRISC/opentitan/blob/ee5f4a1/hw/ip/tlul/README.md) (Apache-2.0, lowRISC): signals, opcodes, errors, timing diagrams.
3. OpenTitan TL-UL protocol checker, [TlulProtocolChecker.md](https://github.com/lowRISC/opentitan/blob/f6298b3/hw/ip/tlul/doc/TlulProtocolChecker.md) (Apache-2.0, lowRISC): checks used in section 15.3.
4. VLSIT ASIC IP Design Specification Template and VLSIT RTL Design Rules v2: structure and coding baseline.
5. Reference-IP research of this design: `research/reference_ip_log.md` (no qualified reference IP was found).
