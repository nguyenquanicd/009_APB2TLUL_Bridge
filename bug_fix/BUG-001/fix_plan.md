# Fix plan - BUG-001

Status: approved by the designer and applied on 2026-12-26. Results on the repository files: [results.txt](results.txt), ledger: [runs.json](runs.json).

| Item | Value |
|---|---|
| Root cause | `rtl/m_tlul_if.sv:102` accepts any d_valid as the response; `:109-110` checks d_source only as an error |
| Decision | Designer, 2026-12-26: a response with a foreign d_source is discarded and the bridge keeps waiting. DEC-008 and REQ-ERR-005 are already changed in the specification |
| Requirement clauses | REQ-ERR-005 - covered; REQ-FUNC-007 - unchanged, tests T5 pass; REQ-ERR-003 and REQ-ERR-004 - now only for the own response, covered by T4 |
| Similar-bug sweep | i_tlul_d_source is read only at `m_tlul_if.sv:110` - included. d_size and d_param are not checked - not a defect, DEC-006 |
| Change | Move the comparison `d_source == PARA_SRC_ID` from w_resp_err into w_resp_hit. One comparator moves; no port, parameter or flip-flop is added |
| Side effect 1 | A device that corrupts the d_source of its own response now blocks the APB bus (ERR-006) instead of giving PSLVERR - accepted by the designer |
| Side effect 2 | BUG-002 becomes worse until its limit is applied: behind an M:1 socket, a PARA_SRC_ID that uses the upper bits now hangs on every legal access instead of giving PSLVERR. The default 0 is not affected |
| Side effect 3 | The d_source comparison now also feeds the FSM next-state logic, so this input path is longer. No timing run exists |
| Documents | Specification sections 3, 5.1, 6.3, 10.1, 10.2, 12, 15, 20 - done. Bug report after the fix |
| Stimulus / oracle | The device model sends a foreign response (random non-zero source difference, right opcode, no error) before the real one. The checker expects no completion for it |
| Files to change | `rtl/m_tlul_if.sv`, `verification/docs/verificationREADME.md` (CROSS-01 text), `verification/env/verificationtb_apb_tlul_bridge.sv`, `verification/tests/verificationapb_tlul_protocol_assertions.sv` |

The exact change is in [proposed_fix.diff](proposed_fix.diff).

## Results on a copy with the proposed change

| Check | Present RTL | Fixed copy |
|---|---|---|
| New regression, default and narrow, seed 1, 400 transfers | FAIL, 64 checks and 27 assertions in each | PASS, both |
| New regression, default and narrow, seed 7, 2000 transfers | not run | PASS, both |
| Directed test of BUG-001, foreign response and then three more reads | FAIL, 3 reads with old data | PASS |
| New regression on a mutant of the fixed copy that compares only bit 0 of d_source | - | detected |
| Formal, one configuration (16/2/1), legal requester: section 5.4 invariants, foreign response has no effect, own response gives the right result | not run with these properties | proved (abc pdr), 20-cycle BMC pass, 4 of 4 covers reached |
| Verilator -Wall, slang, rule check | 5 UNUSEDSIGNAL, 0, 0 errors | same, no new warning |

The testbench of commit 654f01e fails on the fixed RTL, because it expects PSLVERR for a wrong d_source. RTL and testbench therefore changed together.

Not run: synthesis, timing, CDC. The formal run does not prove that every transfer completes, since that depends on the device.
