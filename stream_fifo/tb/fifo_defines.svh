// Shared sizes for the testbench. Change them here and everything follows.
`ifndef FIFO_DEFINES_SVH
`define FIFO_DEFINES_SVH
`define FIFO_DATA_W 8
`define FIFO_DEPTH  8
`define FIFO_LVL_W  ($clog2(`FIFO_DEPTH) + 1)
`endif
