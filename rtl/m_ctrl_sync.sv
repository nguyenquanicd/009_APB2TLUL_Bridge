/*
 * Project      : VLSI Technology - AI RTL generator
 * Author       : Nguyen Quan and Claude (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-26
 * Description  : Wrapper of the 2-FF synchronizer cell for one asynchronous control level. The
 *                output follows the input after two rising clock edges and is 0 in reset.
 */
`timescale 1ns/1ps

module m_ctrl_sync (
  // Clock and reset
  input  wire  i_clk_core,
  input  wire  i_rst_n_core,

  // Control level
  input  wire  i_async_level,
  output logic o_sync_level
);

  // The library cell holds both flip-flops, so they stay together in the layout.
  VLSIT_CELL_SYNC_2FF_RN u_dont_touch_sync2ff (
    .CK (i_clk_core),
    .RN (i_rst_n_core),
    .D  (i_async_level),
    .Q  (o_sync_level)
  );

endmodule
