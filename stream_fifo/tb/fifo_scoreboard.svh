// =============================================================================
// fifo_scoreboard.svh - the checker (Installment 3)
// -----------------------------------------------------------------------------
// Reference model of a FIFO = a SystemVerilog queue.
//   input monitor  -> push expected value
//   output monitor -> pop expected value and compare
// "Skeptic" checks (skill 4): a scoreboard that never compares passes
// everything, so we FAIL if nothing was compared or data was left behind.
// =============================================================================
`uvm_analysis_imp_decl(_in)
`uvm_analysis_imp_decl(_out)

class fifo_scoreboard extends uvm_scoreboard;
  `uvm_component_utils(fifo_scoreboard)

  uvm_analysis_imp_in  #(stream_item, fifo_scoreboard) in_imp;
  uvm_analysis_imp_out #(stream_item, fifo_scoreboard) out_imp;

  bit [`FIFO_DATA_W-1:0] expected[$];
  int unsigned n_in, n_compared, n_errors;

  function new(string name, uvm_component parent);
    super.new(name, parent);
    in_imp  = new("in_imp",  this);
    out_imp = new("out_imp", this);
  endfunction

  function void write_in(stream_item t);
    expected.push_back(t.data);
    n_in++;
  endfunction

  function void write_out(stream_item t);
    bit [`FIFO_DATA_W-1:0] exp;
    if (expected.size() == 0) begin
      `uvm_error("SB", $sformatf("FIFO produced 0x%02h but nothing was written", t.data))
      n_errors++;
      return;
    end
    exp = expected.pop_front();
    n_compared++;
    if (t.data !== exp) begin
      `uvm_error("SB", $sformatf("Mismatch #%0d: expected 0x%02h, got 0x%02h",
                                 n_compared, exp, t.data))
      n_errors++;
    end
  endfunction

  function int unsigned pending();
    return expected.size();
  endfunction

  function void check_phase(uvm_phase phase);
    if (n_compared == 0)
      `uvm_error("SB", "Scoreboard compared NOTHING - the testbench is not checking")
    if (expected.size() != 0)
      `uvm_error("SB", $sformatf("%0d word(s) went into the FIFO and never came out",
                                 expected.size()))
  endfunction

  function void report_phase(uvm_phase phase);
    `uvm_info("SB", $sformatf("words in=%0d compared=%0d mismatches=%0d left=%0d",
                              n_in, n_compared, n_errors, expected.size()), UVM_NONE)
  endfunction
endclass
