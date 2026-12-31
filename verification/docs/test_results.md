# Test results of m_apb_tlul_bridge

Written by `make results` on 2027-01-01; do not edit by hand. Overall: **PASS**.

Not run, because no tool or library was available: synthesis with a cell library, static timing analysis, a sign-off CDC or RDC tool, gate-level simulation and formal proof.

| Check | Command | Result |
|---|---|---|
| Rule check | `make check` | RESULT: PASS |
| Lint, Verilator, PARA_INTG_EN = 0 / 1 | `make lint` | RESULT: PASS (0 errors, 0 warnings) / RESULT: PASS (0 warnings) |
| Lint, slang, PARA_INTG_EN = 0 / 1 | `make lint` | RESULT: PASS (0 errors, 0 warnings) / RESULT: PASS (0 warnings) |
| Simulation, base | `make sim-base SEED=1 N=400` | TB PASS: apb_tlul_bridge, 1237 TL-UL requests, 42 protocol assertions, 93 coverage bins, ADDR_W=32 SRC_W=8 SRC_ID=0 INTG_EN=0 PPROT_CHK=3 |
| Simulation, narrow | `make sim-narrow SEED=1 N=400` | TB PASS: apb_tlul_bridge, 741 TL-UL requests, 42 protocol assertions, 91 coverage bins, ADDR_W=16 SRC_W=1 SRC_ID=1 INTG_EN=0 PPROT_CHK=1 |
| Simulation, wide | `make sim-wide SEED=1 N=400` | TB PASS: apb_tlul_bridge, 1258 TL-UL requests, 42 protocol assertions, 91 coverage bins, ADDR_W=32 SRC_W=8 SRC_ID=90 INTG_EN=0 PPROT_CHK=2 |
| Simulation, intg | `make sim-intg SEED=1 N=400` | TB PASS: apb_tlul_bridge, 1237 TL-UL requests, 42 protocol assertions, 93 coverage bins, ADDR_W=32 SRC_W=8 SRC_ID=0 INTG_EN=1 PPROT_CHK=3 |
| Simulation, intg_narrow | `make sim-intg-narrow SEED=1 N=400` | TB PASS: apb_tlul_bridge, 1237 TL-UL requests, 42 protocol assertions, 93 coverage bins, ADDR_W=16 SRC_W=8 SRC_ID=0 INTG_EN=1 PPROT_CHK=3 |
| Simulation, base | `make sim-base SEED=7 N=2000` | TB PASS: apb_tlul_bridge, 2318 TL-UL requests, 42 protocol assertions, 93 coverage bins, ADDR_W=32 SRC_W=8 SRC_ID=0 INTG_EN=0 PPROT_CHK=3 |
| Simulation, narrow | `make sim-narrow SEED=7 N=2000` | TB PASS: apb_tlul_bridge, 1878 TL-UL requests, 42 protocol assertions, 91 coverage bins, ADDR_W=16 SRC_W=1 SRC_ID=1 INTG_EN=0 PPROT_CHK=1 |
| Simulation, wide | `make sim-wide SEED=7 N=2000` | TB PASS: apb_tlul_bridge, 2400 TL-UL requests, 42 protocol assertions, 91 coverage bins, ADDR_W=32 SRC_W=8 SRC_ID=90 INTG_EN=0 PPROT_CHK=2 |
| Simulation, intg | `make sim-intg SEED=7 N=2000` | TB PASS: apb_tlul_bridge, 2318 TL-UL requests, 42 protocol assertions, 93 coverage bins, ADDR_W=32 SRC_W=8 SRC_ID=0 INTG_EN=1 PPROT_CHK=3 |
| Simulation, intg_narrow | `make sim-intg-narrow SEED=7 N=2000` | TB PASS: apb_tlul_bridge, 2318 TL-UL requests, 42 protocol assertions, 93 coverage bins, ADDR_W=16 SRC_W=8 SRC_ID=0 INTG_EN=1 PPROT_CHK=3 |
| Parameter test (TEST-014) | `make param` | PARAM TEST PASS: 38 of 38 cases |
| Structure check (TEST-016 to TEST-018) | `make struct` | STRUCTURE CHECK PASS: 5 of 5 configurations |
| Mutation run (TEST-022) | `make mutation` | MUTATION RUN PASS: 45 faulty copies, 0 unexpected result(s) |

## Tools

| Tool | Version |
|---|---|
| Icarus Verilog | Icarus Verilog version 14.0 (devel) (s20260301-1708-geb2f75a2a-dirty) |
| Verilator | Verilator 5.055 devel rev v5.054-681-gd0b4a4a45 (mod) |
| slang | slang version 12.1.0+42710c788 |
| Yosys | Yosys 0.72+51 (git sha1 8721d6128, Release, GNU /usr/bin/x86_64-w64-mingw32-g++ 15.2.1) |

## Source files (SHA-256, LF line ends)

| File | SHA-256 |
|---|---|
| rtl/VLSIT_CELL_SYNC_2FF_RN.sv | fa0aba36b045a7d9d1cfee3afb291b979f792fb4fc976cc773b2047c8b70d9ea |
| rtl/m_ctrl_sync.sv | 8a9247de14f4ea099ad279b294c0eb656a688a229fae19046c402d27d0cff13b |
| rtl/m_tlul_intg_gen.sv | af772b188a41b5dbf580cce3b4b4d3af92190be44e34b4fb4346c62876693ae0 |
| rtl/m_apb_if.sv | a4911242306c9aee9bfee5f230bf937bdb28691566ac20ccd462d44acd8b5370 |
| rtl/m_tlul_if.sv | ceaee8c6f880bc987770478027028dd9f4ef918a36c23532633adc4418006b09 |
| rtl/m_apb_tlul_bridge.sv | 4f2b1a570f16fa3c22c3eccfb33aa83825567341ecbc6b11174cb144a7a0188b |
| verification/tests/verificationapb_tlul_protocol_assertions.sv | 2a7805379e559357fbcd6a440d76d57da3fd0f6aadecbd6ee17225f1b3085e66 |
| verification/env/apb_tlul_param_chk.sv | cf312ecdf678dc3ff7f952c26a2618f0da919a359fbb5269643ed3dcffb7f656 |
| verification/env/apb_tlul_coverage.sv | be3b0097529cede6762fe29349044d3484b659335af418d0225e50240607c54a |
| verification/env/verificationtb_apb_tlul_bridge.sv | 858d78b07259181896a4ec70c7ecfdaebea7c61da758f1072517a10bc9dd4789 |

## Structure

~~~text
PASS base         105 flip-flops, longest path 12 two-input gate levels
PASS narrow       89 flip-flops, longest path 11 two-input gate levels
PASS wide         105 flip-flops, longest path 10 two-input gate levels
PASS intg         119 flip-flops, longest path 12 two-input gate levels
PASS intg_narrow  103 flip-flops, longest path 12 two-input gate levels
~~~

## Coverage, base configuration

~~~text
  COV-001 strobes: 18 of 18 bins
  COV-002 error kinds: 15 of 15 bins
  COV-003 back pressure and response delay: 17 of 17 bins
  COV-004 orphan responses: 6 of 6 bins
  COV-005 back-to-back pairs: 27 of 27 bins
  COV-006 PPROT filter: 10 of 10 bins
  error kinds seen (read/write): d_error 7/10, opcode 21/28, foreign source 263/270, strobe -/96, misaligned 49/48, unprivileged 54/29, non-secure 18/25, d_error with opcode 25/28
---- coverage bins hit: 93 of 93
~~~

## Assertions, base configuration

~~~text
  APB-01 PENABLE only with PSEL (IHI0024D 4.1)                                 hits    7073  fails 0
  APB-02 Setup lasts one cycle, then Access (4.1)                              hits    1520  fails 0
  APB-03 Access holds until PREADY (3.1, 4.1)                                  hits    5553  fails 0
  APB-04 address, control, data stable during a transfer (3.1, 4.1)            hits    7073  fails 0
  APB-05 PSTRB all LOW on a read (3.2)                                         hits    2707  fails 0
  APB-06 request signals known when PSEL (Appendix A)                          hits    8597  fails 0
  APB-07 PREADY known in Access, PSLVERR and PRDATA known at the end (A, 3.4)  hits    7073  fails 0
  APB-08 PSLVERR only together with PREADY (3.4)                               hits     402  fails 0
  APB-09 BRIDGE: PREADY only in the Access phase (REQ-IF-004)                  hits    1512  fails 0
  APB-10 PENABLE LOW after a completed transfer (4.1)                          hits    1512  fails 0
  APB-11 PENABLE LOW in the first cycle of PSEL (4.1)                          hits    1289  fails 0
  APB-12 BRIDGE: an Access phase ends within MAX_WAIT cycles                   hits    5561  fails 0
  APB-13 BRIDGE: PREADY is high for one cycle only (REQ-IF-004)                hits    1512  fails 0
  APB-14 BRIDGE: PREADY and PSLVERR are LOW in reset (REQ-RESET-001)           hits      26  fails 0
  TL-01 legalAOpcode: Get, PutFullData or PutPartialData                       hits    3092  fails 0
  TL-02 legalAParam: a_param is 0                                              hits    3092  fails 0
  TL-03 sizeMatchesMask: 2^a_size equals the number of mask bits               hits    3092  fails 0
  TL-04 addrSizeAligned: a_address aligned to a_size                           hits    3092  fails 0
  TL-05 contigMask: a_mask contiguous for Get and PutFullData                  hits    3092  fails 0
  TL-06 aKnown: channel A fields are not X when a_valid                        hits    3092  fails 0
  TL-07 handshake signals are not X after reset (a/d valid/ready)              hits   10232  fails 0
  TL-08 channel A stable until a_ready (valid and every field)                 hits    1855  fails 0
  TL-09 pendingReqPerSrc: one outstanding request                              hits    1237  fails 0
  TL-10 respMustHaveReq: a response needs an accepted request                  hits    1763  fails 0
  TL-11 respOpcode: AccessAckData for Get, AccessAck otherwise                 hits    1131  fails 0
  TL-12 d_source returns the source of the request                             hits    1131  fails 0
  TL-13 respSzEqReqSz and legalDParam: d_size equals a_size, d_param is 0      hits     594  fails 0
  TL-14 dKnown: channel D fields are not X when d_valid                        hits    1885  fails 0
  TL-15 BRIDGE: d_ready is high from the first cycle after reset               hits   10232  fails 0
  TL-16 BRIDGE: a request starts only after an APB Setup phase                 hits    1237  fails 0
  TL-17 BRIDGE: a_source is the constant PARA_SRC_ID                           hits    3092  fails 0
  TL-18 BRIDGE: size 4 bytes, full mask, Get or PutFullData                    hits    3092  fails 0
  TL-19 reset: a_valid and d_ready are LOW (TileLink 3.2.2, REQ-RESET-001)     hits      26  fails 0
  CROSS-01 the APB completion reflects the TL-UL response (PSLVERR, PRDATA)    hits    1229  fails 0
  CROSS-02 an illegal APB request: no TL-UL request, PSLVERR in the next cycle hits     283  fails 0
  CROSS-03 a legal APB request becomes the matching TL-UL request              hits    1237  fails 0
  APB-15 no Access phase in the first cycle after reset (DEP-002)              hits      13  fails 0
  TL-20 BRIDGE: a_user is 0 or the right integrity (REQ-FUNC-009)              hits    3092  fails 0
  APB-16 BRIDGE: PPROT reject: PSLVERR, no TL-UL request (REQ-ERR-006)         hits     105  fails 0
  APB-17 BRIDGE: PREADY only after a response or a rejected Setup              hits    1512  fails 0
  APB-18 BRIDGE: PRDATA changes only with PREADY                               hits    8720  fails 0
  TL-21 BRIDGE: a discarded response has no effect (REQ-FUNC-007, ERR-005)     hits     652  fails 0
~~~

## Faulty copies

~~~text
base                 original RTL passes
narrow               original RTL passes
wide                 original RTL passes
intg                 original RTL passes
intg_narrow          original RTL passes
strobe_any           base         detected
strobe_on_read       base         detected
addr_bit1_only       base         detected
local_err_silent     base         detected
local_err_prdata     base         detected
prdata_no_hold       base         detected
resp_err_lost        base         detected
done_sticks          base         detected
filter_ignored       base         detected
filter_always        base         detected
filter_priv_inv      narrow       detected
filter_sec_inv       wide         detected
filter_chk0_fixed    wide         detected
filter_chk1_fixed    narrow       detected
op_1bit              base         detected
op_ignored           base         detected
d_error_ignored      base         detected
both_errors          base         detected
src_ignored          base         detected
src_no_bit7          base         detected
orphan_before_acc    base         detected
same_cycle_lost      base         detected
rdata_on_error       base         detected
a_source_zero        wide         detected
a_valid_drops        base         detected
a_valid_stays        base         detected
d_ready_low          base         detected
a_user_one           base         detected
a_user_top_bit       wide         detected
use_d_size           base         detected
use_d_user           intg         detected
use_pprot2           base         detected
sync_bypassed        base         detected
sync_1ff             base         detected
intg_instr_true      intg         detected
intg_instr_code      intg         detected
intg_swapped         intg         detected
intg_late            intg         detected
intg_opcode          intg         detected
intg_no_invert       intg         detected
intg_data_mask       intg         detected
intg_cmd_mask        intg         detected
struct_comb_output   structure    detected
struct_sync_1ff      structure    detected
struct_async_fanout  structure    detected
~~~

## Parameter sets

~~~text
PASS icarus legal    defaults
PASS icarus legal    PARA_ADDR_W=16 PARA_SRC_W=1 PARA_SRC_ID=1 PARA_PPROT_CHK=1
PASS icarus legal    PARA_SRC_ID=90 PARA_A_USER_W=16 PARA_D_SINK_W=4 PARA_D_USER_W=32 PARA_PPROT_CHK=2
PASS icarus legal    PARA_INTG_EN=1 PARA_A_USER_W=23 PARA_D_USER_W=14
PASS icarus legal    PARA_INTG_EN=1 PARA_A_USER_W=18 PARA_ADDR_W=16
PASS icarus legal    PARA_ADDR_W=32 PARA_SRC_W=8 PARA_SRC_ID=255 PARA_A_USER_W=32 PARA_D_SINK_W=4 PARA_D_USER_W=32
PASS icarus legal    PARA_SRC_W=1 PARA_SRC_ID=0 PARA_PPROT_CHK=1
PASS icarus illegal  PARA_ADDR_W=15
PASS icarus illegal  PARA_ADDR_W=33
PASS icarus illegal  PARA_SRC_W=9
PASS icarus illegal  PARA_SRC_ID=256
PASS icarus illegal  PARA_SRC_W=1 PARA_SRC_ID=2
PASS icarus illegal  PARA_A_USER_W=33
PASS icarus illegal  PARA_D_SINK_W=5
PASS icarus illegal  PARA_D_USER_W=33
PASS icarus illegal  PARA_INTG_EN=2 PARA_A_USER_W=23
PASS icarus illegal  PARA_INTG_EN=1 PARA_A_USER_W=17
PASS icarus illegal  PARA_PPROT_CHK=0
PASS icarus illegal  PARA_PPROT_CHK=4
PASS slang  legal    defaults
PASS slang  legal    PARA_ADDR_W=16 PARA_SRC_W=1 PARA_SRC_ID=1 PARA_PPROT_CHK=1
PASS slang  legal    PARA_SRC_ID=90 PARA_A_USER_W=16 PARA_D_SINK_W=4 PARA_D_USER_W=32 PARA_PPROT_CHK=2
PASS slang  legal    PARA_INTG_EN=1 PARA_A_USER_W=23 PARA_D_USER_W=14
PASS slang  legal    PARA_INTG_EN=1 PARA_A_USER_W=18 PARA_ADDR_W=16
PASS slang  legal    PARA_ADDR_W=32 PARA_SRC_W=8 PARA_SRC_ID=255 PARA_A_USER_W=32 PARA_D_SINK_W=4 PARA_D_USER_W=32
PASS slang  legal    PARA_SRC_W=1 PARA_SRC_ID=0 PARA_PPROT_CHK=1
PASS slang  illegal  PARA_ADDR_W=15
PASS slang  illegal  PARA_ADDR_W=33
PASS slang  illegal  PARA_SRC_W=9
PASS slang  illegal  PARA_SRC_ID=256
PASS slang  illegal  PARA_SRC_W=1 PARA_SRC_ID=2
PASS slang  illegal  PARA_A_USER_W=33
PASS slang  illegal  PARA_D_SINK_W=5
PASS slang  illegal  PARA_D_USER_W=33
PASS slang  illegal  PARA_INTG_EN=2 PARA_A_USER_W=23
PASS slang  illegal  PARA_INTG_EN=1 PARA_A_USER_W=17
PASS slang  illegal  PARA_PPROT_CHK=0
PASS slang  illegal  PARA_PPROT_CHK=4
~~~
