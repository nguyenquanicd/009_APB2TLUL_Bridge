# Lint and rule check: remaining warnings

`make check lint` reports no error. Verilator and slang report no warning, for PARA_INTG_EN = 0 and 1.
There is no waiver file. The rule check keeps these warnings; each one was kept on purpose:

| Rule | Where | Why the RTL is not changed |
|---|---|---|
| NAM-08 (8 times) | Ports o_tlul_a_source, o_tlul_a_address, i_tlul_d_error, i_tlul_d_source of m_apb_tlul_bridge and m_tlul_if | The names are those of the TL-UL specification. A short form (src, addr, err) would no longer match the bus names in the fabric, in the documents and in the protocol checks, and it would break the connections of present users |
| R-068 | VLSIT_CELL_SYNC_2FF_RN | The file is a simulation model of a library cell, copied unchanged from the common library. Synthesis replaces it by the cell of the target library |
| R-100 | reg_d_ready in m_tlul_if | The flag is set after reset and only reset clears it, as DEC-010 and REQ-RESET-001 of the specification require: d_ready is 0 in reset and 1 afterwards |

The inputs i_apb_pprot[2], i_tlul_d_param, i_tlul_d_size, i_tlul_d_sink and i_tlul_d_user have no function
(DEC-006, DEC-018). The top joins them in the net w_unused, which has no load, so the lint tools do not report them.

The lint settings are `verilator -Wall` and `slang -Wextra`. The stricter `slang -Weverything` gives one more
message that is accepted: w_unused is never read, which is its purpose.
