`timescale 1ns/1ps
// Parameter check of m_apb_tlul_bridge (REQ-PARAM-001, section 8 of the specification).
//
// One elaboration error per rule. The testbench instantiates it; an SoC can attach it with
//   bind m_apb_tlul_bridge apb_tlul_param_chk #(.PARA_ADDR_W(PARA_ADDR_W), ...) u_param_chk ();
// It cannot see the source bits that the fabric adds, so DEP-003 stays with the integrator.
module apb_tlul_param_chk #(
  parameter PARA_ADDR_W = 32,
  parameter PARA_SRC_W = 8,
  parameter PARA_SRC_ID = 0,
  parameter PARA_A_USER_W = 1,
  parameter PARA_D_SINK_W = 1,
  parameter PARA_D_USER_W = 1,
  parameter PARA_INTG_EN = 0,
  parameter PARA_PPROT_CHK = 3
) ();
  if (PARA_ADDR_W < 16 || PARA_ADDR_W > 32)     $error("PARAM: PARA_ADDR_W must be 16 to 32");
  if (PARA_SRC_W < 1 || PARA_SRC_W > 8)         $error("PARAM: PARA_SRC_W must be 1 to 8");
  if (PARA_SRC_ID >= (1 << PARA_SRC_W))         $error("PARAM: PARA_SRC_ID does not fit in PARA_SRC_W bits");
  if (PARA_A_USER_W < 1 || PARA_A_USER_W > 32)  $error("PARAM: PARA_A_USER_W must be 1 to 32");
  if (PARA_D_SINK_W < 1 || PARA_D_SINK_W > 4)   $error("PARAM: PARA_D_SINK_W must be 1 to 4");
  if (PARA_D_USER_W < 1 || PARA_D_USER_W > 32)  $error("PARAM: PARA_D_USER_W must be 1 to 32");
  if (PARA_INTG_EN > 1)                         $error("PARAM: PARA_INTG_EN must be 0 or 1");
  if (PARA_INTG_EN == 1 && PARA_A_USER_W < 18)  $error("PARAM: PARA_INTG_EN = 1 needs PARA_A_USER_W of 18 or more");
  if (PARA_PPROT_CHK < 1 || PARA_PPROT_CHK > 3) $error("PARAM: PARA_PPROT_CHK must be 1 to 3");
endmodule
