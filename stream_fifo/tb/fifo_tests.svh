// =============================================================================
// fifo_tests.svh - tests (Installments 1, 3, 5)
// -----------------------------------------------------------------------------
//   smoke_test        : 20 words, consumer always ready. "Does it work at all?"
//   random_test       : 500 words, random gaps, consumer ready 60% of the time
//   fill_drain_test   : burst into a slow consumer until full, then drain
//   regression_test   : all of the above in one run (used for mutation testing)
// Select one with  +UVM_TESTNAME=<name>
// =============================================================================

class base_test extends uvm_test;
  `uvm_component_utils(base_test)
  fifo_env        env;
  fifo_env_cfg    cfg;
  virtual fifo_if vif;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    cfg = fifo_env_cfg::type_id::create("cfg");
    uvm_config_db#(fifo_env_cfg)::set(this, "*", "cfg", cfg);
    if (!uvm_config_db#(virtual fifo_if)::get(this, "", "vif", vif))
      `uvm_fatal("NOVIF", "virtual interface not set")
    env = fifo_env::type_id::create("env", this);
  endfunction

  // ----- helpers used by every test -----
  task run_rand(int unsigned n, int unsigned ready_pct);
    rand_seq s = rand_seq::type_id::create("s");
    cfg.ready_pct = ready_pct;
    s.num_items   = n;
    s.start(env.in_agt.sqr);
  endtask

  task run_burst(int unsigned n, int unsigned ready_pct);
    burst_seq s = burst_seq::type_id::create("s");
    cfg.ready_pct = ready_pct;
    s.num_items   = n;
    s.start(env.in_agt.sqr);
  endtask

  // Let the consumer empty the FIFO (or give up after 1000 cycles).
  task drain();
    int unsigned cycles = 0;
    cfg.ready_pct = 100;
    while (env.sb.pending() != 0 && cycles < 1000) begin
      @(posedge vif.clk);
      cycles++;
    end
    repeat (5) @(posedge vif.clk);
  endtask

  task run_phase(uvm_phase phase);
    phase.raise_objection(this);
    wait (vif.rst_n === 1'b1);
    stimulus();
    drain();
    phase.drop_objection(this);
  endtask

  virtual task stimulus();   // each test overrides this
  endtask

  function void report_phase(uvm_phase phase);
    uvm_report_server rs = uvm_report_server::get_server();
    int errs = rs.get_severity_count(UVM_ERROR) + rs.get_severity_count(UVM_FATAL);
    if (errs == 0) `uvm_info("RESULT", "*** TEST PASSED ***", UVM_NONE)
    else           `uvm_info("RESULT", $sformatf("*** TEST FAILED (%0d errors) ***", errs), UVM_NONE)
  endfunction
endclass

class smoke_test extends base_test;
  `uvm_component_utils(smoke_test)
  function new(string name, uvm_component parent); super.new(name, parent); endfunction
  task stimulus();
    run_rand(20, 100);
  endtask
endclass

class random_test extends base_test;
  `uvm_component_utils(random_test)
  function new(string name, uvm_component parent); super.new(name, parent); endfunction
  task stimulus();
    run_rand(500, 60);
  endtask
endclass

class fill_drain_test extends base_test;
  `uvm_component_utils(fill_drain_test)
  function new(string name, uvm_component parent); super.new(name, parent); endfunction
  task stimulus();
    repeat (5) begin
      run_burst(40, 10);   // fast producer, slow consumer -> FIFO fills up
      drain();             // consumer catches up        -> FIFO empties
    end
  endtask
endclass

class regression_test extends base_test;
  `uvm_component_utils(regression_test)
  function new(string name, uvm_component parent); super.new(name, parent); endfunction
  task stimulus();
    run_rand(20, 100);
    run_rand(500, 60);
    repeat (5) begin
      run_burst(40, 10);
      drain();
    end
  endtask
endclass
