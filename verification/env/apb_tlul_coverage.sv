`timescale 1ns/1ps
// Functional coverage COV-001 to COV-006 of the specification, section 15.3, measured at the ports.
//
// Icarus Verilog has no covergroup, so every bin is a counter. The counters of COV-002 are also the
// sticky error-kind counters of DEC-009. The testbench fails when a bin of this configuration is
// not hit. Bins that the parameters make impossible are left out (PARA_PPROT_CHK).
module apb_tlul_coverage #(
  parameter PARA_SRC_W = 8,
  parameter PARA_SRC_ID = 0,
  parameter PARA_PPROT_CHK = 3
) (
  input wire clk,
  input wire rst_n,
  input wire psel,
  input wire penable,
  input wire pwrite,
  input wire [1:0] addr_low,
  input wire [3:0] pstrb,
  input wire [1:0] pprot,
  input wire filter_on,
  input wire pready,
  input wire a_valid,
  input wire a_ready,
  input wire a_read,
  input wire d_valid,
  input wire [2:0] d_opcode,
  input wire [PARA_SRC_W-1:0] d_source,
  input wire d_error
);
  localparam [PARA_SRC_W-1:0] SRC = PARA_SRC_ID;
  // First bin of each group
  localparam G1 = 0, G2 = 18, G3 = 33, G4 = 50, G5 = 56, G6 = 83, NB = 93;
  integer hit [0:NB-1];
  integer i, unhit = 0, total = 0;
  initial for (i = 0; i < NB; i = i + 1) hit[i] = 0;

  reg pending = 1'b0, st_rd = 1'b0, filt_q = 1'b0;
  integer stall = 0, delay = 0, gap = 0, prev = 3, kind;
  wire fire  = a_valid & a_ready;
  wire owed  = pending | fire;
  wire rd    = fire ? a_read : st_rd;
  wire setup = psel & ~penable;
  wire unpriv = filter_on & ((PARA_PPROT_CHK & 1) != 0) & ~pprot[0];
  wire nonsec = filter_on & ((PARA_PPROT_CHK & 2) != 0) & pprot[1];

  task bin;
    input integer n;
    hit[n] = hit[n] + 1;
  endtask

  // Bins that cannot occur with this parameter set.
  function off;
    input integer n;
    off = ((n == G2+9 || n == G2+10) && (PARA_PPROT_CHK & 1) == 0) ||
          ((n == G2+11 || n == G2+12) && (PARA_PPROT_CHK & 2) == 0);
  endfunction

  always @(posedge clk) begin
    if (!rst_n) begin
      pending = 1'b0; stall = 0; delay = 0; gap = 0; prev = 3; filt_q = 1'b0;
    end else begin
      if (setup) begin
        // COV-001: 16 strobes on a write; read with strobe 0 and not 0
        if (pwrite) bin(G1 + pstrb); else bin(G1 + 16 + (pstrb != 0));
        // COV-002, local errors
        if (pwrite && pstrb != 4'hF) bin(G2 + 6);
        if (addr_low != 0)           bin(G2 + 7 + pwrite);
        if (unpriv)                  bin(G2 + 9 + pwrite);
        if (nonsec)                  bin(G2 + 11 + pwrite);
        // COV-005: ordered pair (write, read, illegal) and 0, 1, 2 or more idle cycles between
        kind = (addr_low != 0 || (pwrite && pstrb != 4'hF) || unpriv || nonsec) ? 2 : pwrite ? 0 : 1;
        if (prev < 3) bin(G5 + 9 * (gap > 2 ? 2 : gap) + 3 * prev + kind);
        prev = kind;
        // COV-006: filter level with every PPROT[1:0]
        bin(G6 + 4 * filter_on + pprot);
      end
      if (psel && penable && pready) gap = 0;
      else if (!psel)                gap = gap + 1;
      if (filter_on != filt_q) bin(G6 + 8 + filter_on);
      filt_q = filter_on;

      // COV-003: 0 to 8 cycles of back pressure; response in the same cycle or 1 to 7 cycles later
      if (fire) begin if (stall < 9) bin(G3 + stall); stall = 0; delay = 0; end
      else if (a_valid) stall = stall + 1;
      if (d_valid && owed) begin
        if (d_source != SRC) bin(G2 + 4 + !rd);              // COV-002: foreign source
        else begin
          if (delay < 8) bin(G3 + 9 + delay);
          if (d_error && d_opcode != (rd ? 3'd1 : 3'd0)) bin(G2 + 13 + !rd);   // COV-002: both errors
          else if (d_error)                              bin(G2 + 0 + !rd);
          else if (d_opcode != (rd ? 3'd1 : 3'd0))       bin(G2 + 2 + !rd);
        end
      end
      // COV-004: orphan while idle, before the acceptance, after the response; foreign or own source
      if (d_valid && !owed)
        bin(G4 + 2 * (a_valid ? 1 : (psel && penable) ? 2 : 0) + (d_source == SRC));

      if (fire) st_rd = a_read;
      if (d_valid && owed && d_source == SRC) pending = 1'b0;
      else if (fire) pending = 1'b1;
      if (pending) delay = delay + 1;
    end
  end

  task group;
    input [8*44-1:0] name;
    input integer lo;
    input integer hi;
    integer n, h, t;
    begin
      h = 0; t = 0;
      for (n = lo; n < hi; n = n + 1) if (!off(n)) begin
        t = t + 1;
        if (hit[n] != 0) h = h + 1;
        else $display("  bin %0d of this group is NOT HIT", n - lo);
      end
      $display("  %0s: %0d of %0d bins", name, h, t);
      unhit = unhit + t - h; total = total + t;
    end
  endtask

  task report;
    begin
      unhit = 0; total = 0;
      $display("---- functional coverage");
      group("COV-001 strobes", G1, G2);
      group("COV-002 error kinds", G2, G3);
      group("COV-003 back pressure and response delay", G3, G4);
      group("COV-004 orphan responses", G4, G5);
      group("COV-005 back-to-back pairs", G5, G6);
      group("COV-006 PPROT filter", G6, NB);
      $display("  error kinds seen (read/write): d_error %0d/%0d, opcode %0d/%0d, foreign source %0d/%0d, strobe -/%0d, misaligned %0d/%0d, unprivileged %0d/%0d, non-secure %0d/%0d, d_error with opcode %0d/%0d",
        hit[G2], hit[G2+1], hit[G2+2], hit[G2+3], hit[G2+4], hit[G2+5], hit[G2+6], hit[G2+7], hit[G2+8],
        hit[G2+9], hit[G2+10], hit[G2+11], hit[G2+12], hit[G2+13], hit[G2+14]);
      $display("---- coverage bins hit: %0d of %0d", total - unhit, total);
    end
  endtask
endmodule
