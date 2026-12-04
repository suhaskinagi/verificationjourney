// =============================================================================
// fifo_coverage.svh - functional coverage (Installment 5)
// -----------------------------------------------------------------------------
// Coverage answers: "Did my random tests actually reach the risky corners?"
// A FIFO's risky corners: full, empty, push while full, pop while empty,
// push and pop in the same cycle, long back-to-back bursts.
// =============================================================================
class fifo_coverage extends uvm_component;
  `uvm_component_utils(fifo_coverage)
  virtual fifo_if vif;

  // values sampled every clock
  int  level;
  bit  push, pop, prev_push;
  bit  push_blocked;   // s_valid while FIFO refuses  (overflow attempt)
  bit  pop_on_empty;   // m_ready while FIFO is empty (underflow attempt)
  bit  stall;          // m_valid while consumer not ready (backpressure)

`ifndef VERILATOR   // Verilator has no covergroups; Vivado/Questa/VCS do
  covergroup fifo_cg;
    option.per_instance = 1;

    cp_level: coverpoint level {
      bins empty      = {0};
      bins low        = {[1:`FIFO_DEPTH/2]};
      bins high       = {[`FIFO_DEPTH/2+1:`FIFO_DEPTH-1]};
      bins full       = {`FIFO_DEPTH};
    }
    cp_ops: coverpoint {push, pop} {
      bins idle       = {2'b00};
      bins push_only  = {2'b10};
      bins pop_only   = {2'b01};
      bins push_pop   = {2'b11};
    }
    // Which operations happened at which level (e.g. push+pop when nearly full)
    x_level_ops: cross cp_level, cp_ops {
      ignore_bins no_pop_when_empty  = binsof(cp_level.empty) && binsof(cp_ops.pop_only);
      ignore_bins no_pp_when_empty   = binsof(cp_level.empty) && binsof(cp_ops.push_pop);
      ignore_bins no_push_when_full  = binsof(cp_level.full)  && binsof(cp_ops.push_only);
      ignore_bins no_pp_when_full    = binsof(cp_level.full)  && binsof(cp_ops.push_pop);
    }
    cp_overflow_attempt:  coverpoint push_blocked  { bins hit = {1}; }
    cp_underflow_attempt: coverpoint pop_on_empty  { bins hit = {1}; }
    cp_backpressure:      coverpoint stall         { bins hit = {1}; }
    cp_back_to_back_push: coverpoint (push && prev_push) { bins hit = {1}; }
  endgroup
`endif

  // Simple hit counters for the most important bins. Works in every simulator
  // and prints a readable table that shows coverage HOLES at a glance.
  typedef enum {LVL_EMPTY, LVL_FULL, PUSH_POP_SAME_CYCLE, PUSH_WHEN_FULL,
                POP_WHEN_EMPTY, STALL, B2B_PUSH, POP_AT_FULL, PUSH_AT_EMPTY,
                N_BINS} bin_e;
  int unsigned hits[N_BINS];

  function new(string name, uvm_component parent);
    super.new(name, parent);
`ifndef VERILATOR
    fifo_cg = new();
`endif
  endfunction

  function void build_phase(uvm_phase phase);
    if (!uvm_config_db#(virtual fifo_if)::get(this, "", "vif", vif))
      `uvm_fatal("NOVIF", "virtual interface not set")
  endfunction

  task run_phase(uvm_phase phase);
    forever begin
      @(posedge vif.clk);
      if (vif.rst_n !== 1'b1) continue;
      level        = vif.level;
      push         = vif.s_valid && vif.s_ready;
      pop          = vif.m_valid && vif.m_ready;
      push_blocked = vif.s_valid && !vif.s_ready;
      pop_on_empty = vif.m_ready && !vif.m_valid;
      stall        = vif.m_valid && !vif.m_ready;
`ifndef VERILATOR
      fifo_cg.sample();
`endif
      if (level == 0)                       hits[LVL_EMPTY]++;
      if (level == `FIFO_DEPTH)             hits[LVL_FULL]++;
      if (push && pop)                      hits[PUSH_POP_SAME_CYCLE]++;
      if (push_blocked)                     hits[PUSH_WHEN_FULL]++;
      if (pop_on_empty)                     hits[POP_WHEN_EMPTY]++;
      if (stall)                            hits[STALL]++;
      if (push && prev_push)                hits[B2B_PUSH]++;
      if (pop && level == `FIFO_DEPTH)      hits[POP_AT_FULL]++;
      if (push && level == 0)               hits[PUSH_AT_EMPTY]++;
      prev_push    = push;
    end
  endtask

  function void report_phase(uvm_phase phase);
    string tbl = "\n  Coverage bin             hits\n  ------------------------ --------";
    int    holes = 0;
    for (int b = 0; b < N_BINS; b++) begin
      bin_e e = bin_e'(b);
      tbl = {tbl, $sformatf("\n  %-24s %0d%s", e.name(), hits[b], (hits[b] == 0) ? "   <-- HOLE" : "")};
      if (hits[b] == 0) holes++;
    end
    tbl = {tbl, $sformatf("\n  %0d of %0d bins hit", N_BINS - holes, N_BINS)};
`ifndef VERILATOR
    tbl = {tbl, $sformatf("\n  Covergroup total: %0.1f%%", fifo_cg.get_inst_coverage())};
`endif
    `uvm_info("COV", tbl, UVM_NONE)
  endfunction
endclass
