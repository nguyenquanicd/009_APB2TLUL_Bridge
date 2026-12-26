// Attaches the parameter check to every instance of the bridge. For simulators and lint tools that
// support bind (Icarus Verilog does not, so the testbench instantiates the check itself).
bind m_apb_tlul_bridge apb_tlul_param_chk #(
  .PARA_ADDR_W    (PARA_ADDR_W),
  .PARA_SRC_W     (PARA_SRC_W),
  .PARA_SRC_ID    (PARA_SRC_ID),
  .PARA_A_USER_W  (PARA_A_USER_W),
  .PARA_D_SINK_W  (PARA_D_SINK_W),
  .PARA_D_USER_W  (PARA_D_USER_W),
  .PARA_INTG_EN   (PARA_INTG_EN),
  .PARA_PPROT_CHK (PARA_PPROT_CHK)
) u_param_chk ();
