# Template constraints of m_apb_tlul_bridge (specification section 17.1).
#
# The clock is the real SoC clock, 600 MHz (specification FREQ-001). The uncertainty and the external
# delays are ASSUMPTIONS (ASM-008): replace them with the values of the SoC. No cell library was
# available, so these constraints have not been run in a timing tool (TBD-002).

# ---- values of the SoC -------------------------------------------------------------------------
set CLK_PERIOD       1.667                        ;# ns, 600 MHz
set CLK_UNCERTAINTY  [expr {0.05 * $CLK_PERIOD}]
set APB_IN_MAX       [expr {0.50 * $CLK_PERIOD}]  ;# APB inputs: half of the cycle is left for the IP
set TLUL_IN_MAX      [expr {0.50 * $CLK_PERIOD}]
set OUT_MAX          [expr {0.60 * $CLK_PERIOD}]  ;# outputs come from flip-flops
set IO_MIN           0.0

# ---- clock and reset ---------------------------------------------------------------------------
create_clock -name CLK_CORE -period $CLK_PERIOD [get_ports i_clk_core]
set_clock_uncertainty $CLK_UNCERTAINTY [get_clocks CLK_CORE]

# The reset is released synchronously to i_clk_core (DEP-002), so recovery and removal are checked.
set_input_delay -clock CLK_CORE -max $APB_IN_MAX [get_ports i_rst_n_core]
set_input_delay -clock CLK_CORE -min $IO_MIN     [get_ports i_rst_n_core]

# ---- synchronous interfaces --------------------------------------------------------------------
set_input_delay  -clock CLK_CORE -max $APB_IN_MAX  [get_ports i_apb_*]
set_input_delay  -clock CLK_CORE -min $IO_MIN      [get_ports i_apb_*]
set_input_delay  -clock CLK_CORE -max $TLUL_IN_MAX [get_ports i_tlul_*]
set_input_delay  -clock CLK_CORE -min $IO_MIN      [get_ports i_tlul_*]
set_output_delay -clock CLK_CORE -max $OUT_MAX     [get_ports {o_apb_* o_tlul_*}]
set_output_delay -clock CLK_CORE -min $IO_MIN      [get_ports {o_apb_* o_tlul_*}]

# ---- asynchronous control input (exception TE-001) ---------------------------------------------
# It ends at the first flip-flop of the 2-FF synchronizer u_pprot_sync. One bit, so no skew limit.
set_false_path -from [get_ports i_ctrl_pprot_filter_en]
