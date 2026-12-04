// =============================================================================
// fifo_pkg.sv - all UVM classes in one package (order matters!)
// =============================================================================
`include "uvm_macros.svh"
`include "fifo_defines.svh"

package fifo_pkg;
  import uvm_pkg::*;

  `include "stream_item.svh"
  `include "stream_seqs.svh"
  `include "stream_drivers.svh"
  `include "stream_monitor.svh"
  `include "fifo_scoreboard.svh"
  `include "fifo_coverage.svh"
  `include "fifo_env.svh"
  `include "fifo_tests.svh"
endpackage
