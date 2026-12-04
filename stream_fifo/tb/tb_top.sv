// =============================================================================
// tb_top.sv - the top module: clock, reset, DUT, assertions, start UVM
// =============================================================================
`timescale 1ns/1ps
`include "uvm_macros.svh"
`include "fifo_defines.svh"

module tb_top;
  import uvm_pkg::*;
  import fifo_pkg::*;

  // Select a planted bug (0 = correct design). Override from the command line:
  //   Vivado:    xelab ... -generic_top "BUG=3"
  //   (other simulators: -GBUG=3)
  parameter int BUG = 0;

  logic clk = 1'b0;
  always #5 clk = ~clk;              // 100 MHz

  fifo_if vif (clk);

  initial begin
    vif.rst_n = 1'b0;
    repeat (5) @(posedge clk);
    vif.rst_n <= 1'b1;
  end

  stream_fifo #(.DATA_W(`FIFO_DATA_W), .DEPTH(`FIFO_DEPTH), .BUG(BUG)) dut (
    .clk     (clk),
    .rst_n   (vif.rst_n),
    .s_valid (vif.s_valid),
    .s_ready (vif.s_ready),
    .s_data  (vif.s_data),
    .m_valid (vif.m_valid),
    .m_ready (vif.m_ready),
    .m_data  (vif.m_data),
    .level   (vif.level)
  );

  fifo_sva #(.DATA_W(`FIFO_DATA_W), .DEPTH(`FIFO_DEPTH)) sva (
    .clk     (clk),
    .rst_n   (vif.rst_n),
    .s_valid (vif.s_valid),
    .s_ready (vif.s_ready),
    .s_data  (vif.s_data),
    .m_valid (vif.m_valid),
    .m_ready (vif.m_ready),
    .m_data  (vif.m_data),
    .level   (vif.level)
  );

  initial begin
    uvm_config_db#(virtual fifo_if)::set(null, "*", "vif", vif);
    $display("[tb_top] Running with BUG=%0d", BUG);
    run_test();
  end

  // Safety net: no test should take this long.
  initial begin
    #2ms;
    `uvm_fatal("TIMEOUT", "Simulation hung")
  end
endmodule
