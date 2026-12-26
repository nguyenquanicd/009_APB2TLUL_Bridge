/*
 * Project      : VLSI Technology - AI RTL generator
 * Author       : Nguyen Quan and Claude (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-26
 * Description  : Generates the two OpenTitan TL-UL integrity fields of a request: cmd_intg over the
 *                instruction type, address, opcode and mask, and data_intg over the write data.
 *                Both are the 7 check bits of an inverted SECDED code. Combinational.
 */
`timescale 1ns/1ps

module m_tlul_intg_gen #(
  // Parameter Description: width of the channel A byte address; its two low bits are always zero.
  // Parameter values: legal range is 16 to 32; default is 32.
  // Parameter unit: bit
  parameter logic [31:0] PARA_ADDR_W = 32,
  // Parity masks of the (39,32) code: check bit n covers the data bits that are 1 in mask n.
  localparam logic [31:0] LPARA_DATA_MASK_0 = 32'h2606_BD25,
  localparam logic [31:0] LPARA_DATA_MASK_1 = 32'hDEBA_8050,
  localparam logic [31:0] LPARA_DATA_MASK_2 = 32'h413D_89AA,
  localparam logic [31:0] LPARA_DATA_MASK_3 = 32'h3123_4ED1,
  localparam logic [31:0] LPARA_DATA_MASK_4 = 32'hC2C1_323B,
  localparam logic [31:0] LPARA_DATA_MASK_5 = 32'h2DCC_624C,
  localparam logic [31:0] LPARA_DATA_MASK_6 = 32'h9850_5586,
  // Parity masks of the (64,57) code: check bit n covers the command bits that are 1 in mask n.
  // HI holds mask bits 56 to 32 and LO holds mask bits 31 to 0.
  localparam logic [31:0] LPARA_CMD_HI_0 = 32'h0103_FFF8,
  localparam logic [31:0] LPARA_CMD_LO_0 = 32'h0000_7FFF,
  localparam logic [31:0] LPARA_CMD_HI_1 = 32'h017C_1FF8,
  localparam logic [31:0] LPARA_CMD_LO_1 = 32'h01FF_801F,
  localparam logic [31:0] LPARA_CMD_HI_2 = 32'h01BD_E1F8,
  localparam logic [31:0] LPARA_CMD_LO_2 = 32'h7E07_81E1,
  localparam logic [31:0] LPARA_CMD_HI_3 = 32'h01DE_EE3B,
  localparam logic [31:0] LPARA_CMD_LO_3 = 32'h8E38_8E22,
  localparam logic [31:0] LPARA_CMD_HI_4 = 32'h01EF_76CD,
  localparam logic [31:0] LPARA_CMD_LO_4 = 32'hB2C9_3244,
  localparam logic [31:0] LPARA_CMD_HI_5 = 32'h01F7_BB56,
  localparam logic [31:0] LPARA_CMD_LO_5 = 32'hD552_5488,
  localparam logic [31:0] LPARA_CMD_HI_6 = 32'h01FB_DDA7,
  localparam logic [31:0] LPARA_CMD_LO_6 = 32'h69A4_6910,
  // Inversion of the odd check bits, so an all-zero or all-one bus is never a valid code word.
  localparam logic [31:0] LPARA_CHECK_INV = 32'h0000_002A,
  // Constant command fields: every byte lane active.
  localparam logic [31:0] LPARA_A_MASK = 32'd15
) (
  // Request fields
  input  wire                    i_req_wr,
  input  wire  [3:0]             i_instr_type,
  input  wire  [PARA_ADDR_W-3:0] i_req_addr,
  input  wire  [31:0]            i_req_wdata,

  // Integrity fields
  output logic [6:0]             o_cmd_intg,
  output logic [6:0]             o_data_intg
);

  logic [31:0] w_byte_addr;
  logic [56:0] w_cmd;
  logic [6:0]  w_cmd_par;
  logic [6:0]  w_data_par;

  // Byte address on 32 bits: the default of zero extends a narrow address.
  always_comb begin : p_com_byte_addr
    w_byte_addr = '0;
    w_byte_addr[PARA_ADDR_W-1:2] = i_req_addr;
  end

  // Command word: instruction type, byte address, opcode (Get = 4, PutFullData = 0) and mask in
  // the low 43 bits; the other bits are zero.
  assign w_cmd = {14'd0, i_instr_type, w_byte_addr, ~i_req_wr, 2'b00, LPARA_A_MASK[3:0]};

  // One parity bit per mask.
  assign w_cmd_par[0]  = ^(w_cmd & {LPARA_CMD_HI_0[24:0], LPARA_CMD_LO_0});
  assign w_cmd_par[1]  = ^(w_cmd & {LPARA_CMD_HI_1[24:0], LPARA_CMD_LO_1});
  assign w_cmd_par[2]  = ^(w_cmd & {LPARA_CMD_HI_2[24:0], LPARA_CMD_LO_2});
  assign w_cmd_par[3]  = ^(w_cmd & {LPARA_CMD_HI_3[24:0], LPARA_CMD_LO_3});
  assign w_cmd_par[4]  = ^(w_cmd & {LPARA_CMD_HI_4[24:0], LPARA_CMD_LO_4});
  assign w_cmd_par[5]  = ^(w_cmd & {LPARA_CMD_HI_5[24:0], LPARA_CMD_LO_5});
  assign w_cmd_par[6]  = ^(w_cmd & {LPARA_CMD_HI_6[24:0], LPARA_CMD_LO_6});
  assign w_data_par[0] = ^(i_req_wdata & LPARA_DATA_MASK_0);
  assign w_data_par[1] = ^(i_req_wdata & LPARA_DATA_MASK_1);
  assign w_data_par[2] = ^(i_req_wdata & LPARA_DATA_MASK_2);
  assign w_data_par[3] = ^(i_req_wdata & LPARA_DATA_MASK_3);
  assign w_data_par[4] = ^(i_req_wdata & LPARA_DATA_MASK_4);
  assign w_data_par[5] = ^(i_req_wdata & LPARA_DATA_MASK_5);
  assign w_data_par[6] = ^(i_req_wdata & LPARA_DATA_MASK_6);

  // Check bits with the inversion of the code.
  assign o_cmd_intg  = w_cmd_par ^ LPARA_CHECK_INV[6:0];
  assign o_data_intg = w_data_par ^ LPARA_CHECK_INV[6:0];

endmodule
