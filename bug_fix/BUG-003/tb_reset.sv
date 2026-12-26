`timescale 1ns/1ps
// Partial reset cases of BUG-003, with the delivered checker. CASE 0: all reset together (control),
// 1: requester alone in Access, 2: requester alone after Setup, 3: bridge alone, 4: device keeps its
// request and answers late while idle, 5: device answers the first new request with old data.
module tb_reset;
  parameter CASE = 0;
  reg clk=0, rst_n=0, psel=0, pen=0, pwr=0, aready=1, dv=0; always #5 clk=~clk;
  reg [31:0] pa=0, pwd=0, dd=0; reg [2:0] dop=0;
  wire pready, pslverr, av, dr; wire [31:0] prd, aad, ada; wire [2:0] aop, apr; wire [1:0] asz; wire [7:0] asrc; wire [3:0] am; wire au;
  m_apb_tlul_bridge dut(.i_clk_core(clk),.i_rst_n_core(rst_n),.i_apb_psel(psel),.i_apb_penable(pen),.i_apb_pwrite(pwr),.i_tlul_a_ready(aready),
   .i_tlul_d_valid(dv),.i_tlul_d_error(1'b0),.i_apb_paddr(pa),.i_apb_pprot(3'b0),.i_apb_pstrb(pwr?4'hF:4'h0),.i_apb_pwdata(pwd),.i_tlul_d_opcode(dop),
   .i_tlul_d_param(3'b0),.i_tlul_d_size(2'd2),.i_tlul_d_source(8'd0),.i_tlul_d_sink(1'b0),.i_tlul_d_data(dd),.i_tlul_d_user(1'b0),.o_apb_pready(pready),
   .o_apb_pslverr(pslverr),.o_tlul_a_valid(av),.o_tlul_d_ready(dr),.o_apb_prdata(prd),.o_tlul_a_opcode(aop),.o_tlul_a_param(apr),.o_tlul_a_size(asz),
   .o_tlul_a_source(asrc),.o_tlul_a_address(aad),.o_tlul_a_mask(am),.o_tlul_a_data(ada),.o_tlul_a_user(au));
  apb_tlul_protocol_assertions c(.clk(clk),.rst_n(rst_n),.psel(psel),.penable(pen),.pwrite(pwr),.paddr(pa),.pstrb(pwr?4'hF:4'h0),.pwdata(pwd),
   .pready(pready),.pslverr(pslverr),.prdata(prd),.a_valid(av),.a_ready(aready),.a_opcode(aop),.a_param(apr),.a_size(asz),.a_source(asrc),.a_address(aad),
   .a_mask(am),.a_data(ada),.a_user(au),.d_valid(dv),.d_ready(dr),.d_opcode(dop),.d_param(3'b0),.d_size(2'd2),.d_source(8'd0),.d_data(dd),.d_error(1'b0),
   .i_tb_orphan(1'b0),.i_tb_fault(1'b0),.i_tb_side(1'b0),.i_chk_pstrb_rd(1'b1));
  task t(input integer n); repeat(n) @(negedge clk); endtask
  task setup(input [31:0] a); begin psel=1; pen=0; pwr=0; pa=a; t(1); end endtask
  task resp(input [31:0] d); begin dv=1; dop=1; dd=d; t(1); dv=0; end endtask
  integer n;
  initial begin
    t(3); rst_n=1; t(2);
    setup(32'h10);
    if (CASE==2) begin psel=0; t(3); resp(32'hAAAA0010); t(3); end
    else begin
      pen=1; t(3);                                   // request accepted, response owed
      if (CASE==1) begin psel=0; pen=0; t(3); setup(32'h20); pen=1; t(1); resp(32'hAAAA0010); end
      if (CASE==3) begin rst_n=0; t(2); rst_n=1; t(20); $display("  PREADY after bridge reset: %b", pready); end
      if (CASE==0 || CASE>=4) begin rst_n=0; psel=0; pen=0; t(3); rst_n=1; t(2); end
      if (CASE==4) begin resp(32'hAAAA0010); t(2); end
      if (CASE==0 || CASE==5) begin setup(32'h20); pen=1; t(1); resp(CASE==5 ? 32'hAAAA0010 : 32'hBBBB0020); end
      if (CASE==0 || CASE==1 || CASE==5) begin $display("  read 0x20: PREADY=%b PSLVERR=%b PRDATA=%h (right value bbbb0020)", pready, pslverr, prd); t(1); psel=0; pen=0; t(2); end
    end
    $display("CASE %0d: checker failures %0d", CASE, c.fails); $finish;
  end
endmodule
