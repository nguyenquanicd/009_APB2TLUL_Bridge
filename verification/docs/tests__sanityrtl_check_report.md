# RTL rule check

Files: m_apb_if.sv, m_apb_tlul_bridge.sv, m_ctrl_sync.sv, m_tlul_if.sv, m_tlul_intg_gen.sv, VLSIT_CELL_SYNC_2FF_RN.sv

| Level | Rule | File:line | Finding |
|---|---|---|---|
| WARN | NAM-08 | m_apb_tlul_bridge.sv:70 | port 'o_tlul_a_source' spells out 'source'; NAM-08 writes 'src' |
| WARN | NAM-08 | m_apb_tlul_bridge.sv:71 | port 'o_tlul_a_address' spells out 'address'; NAM-08 writes 'addr' |
| WARN | NAM-08 | m_apb_tlul_bridge.sv:79 | port 'i_tlul_d_error' spells out 'error'; NAM-08 writes 'err' |
| WARN | NAM-08 | m_apb_tlul_bridge.sv:83 | port 'i_tlul_d_source' spells out 'source'; NAM-08 writes 'src' |
| WARN | NAM-08 | m_tlul_if.sv:57 | port 'o_tlul_a_source' spells out 'source'; NAM-08 writes 'src' |
| WARN | NAM-08 | m_tlul_if.sv:58 | port 'o_tlul_a_address' spells out 'address'; NAM-08 writes 'addr' |
| WARN | NAM-08 | m_tlul_if.sv:66 | port 'i_tlul_d_error' spells out 'error'; NAM-08 writes 'err' |
| WARN | NAM-08 | m_tlul_if.sv:68 | port 'i_tlul_d_source' spells out 'source'; NAM-08 writes 'src' |
| WARN | R-068 | VLSIT_CELL_SYNC_2FF_RN.sv:18 | module `VLSIT_CELL_SYNC_2FF_RN` is a cell model (rule R-068): library pin names are exempt from ordinary naming checks and need manual confirmation; a real design uses the cell of the synthesis library |
| WARN | R-100 | m_tlul_if.sv:233 | 'reg_d_ready' is set to 1 outside reset but never cleared: a set-only register. A pulse needs a per-clock default of 0 before the conditional set; a sticky flag needs the clear condition of the specification; only a flag that the specification clears by reset alone may stay, with that clause named in the report (R-100, R-013) |

Rules failed: none
Rules warned: NAM-08, R-068, R-100
Rules clean: ARI-04, ARI-05, CMT-01, CMT-05, COM-02, COM-03, COM-04, COM-06, COM-07, COM-09, COM-10, COM-11, COM-12, COM-13, ENM-01, ENM-03, ENM-04, ENM-05, ENM-06, FIL-01, FIL-02, FIL-03, FIL-04, FIL-05, FIL-06, HIE-01, HIE-02, HIE-03, HIE-05, NAM-07, NAM-09, NAM-TBL, P1, P11, P12, P13, P14, P17, P18, P19, P2, P20, P21, P22, P24, P25, P26, P27, P29, P3, P30, P31, P32, P33, P34, P35, P36, P37, P38, P4, P6, P7, PAR-01, PAR-02, PAR-03, R-019, R-027, R-032, R-035, R-036, R-038, R-069, R-071, R-072, SCP-01, SEC-8.1, SEQ-01, TYP-02, TYP-06, TYP-07
