// =============================================================================
// fifo_if.sv - one interface bundling every DUT signal.
// The UVM classes reach the pins through a "virtual" handle to this interface.
// =============================================================================
`include "fifo_defines.svh"

interface fifo_if (input logic clk);
  logic                     rst_n;
  // input side (driven by the testbench)
  logic                     s_valid;
  logic                     s_ready;
  logic [`FIFO_DATA_W-1:0]  s_data;
  // output side
  logic                     m_valid;
  logic                     m_ready;   // driven by the testbench (backpressure)
  logic [`FIFO_DATA_W-1:0]  m_data;
  // status
  logic [`FIFO_LVL_W-1:0]   level;
endinterface
