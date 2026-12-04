// =============================================================================
// stream_drivers.svh - turn items into pin wiggles (Installment 2)
// =============================================================================

// Shared knobs, set by the test. A handle to ONE object is passed around,
// so a test can change ready_pct in the middle of a run.
class fifo_env_cfg extends uvm_object;
  `uvm_object_utils(fifo_env_cfg)
  int unsigned ready_pct = 100;   // % of cycles the consumer is ready
  function new(string name = "fifo_env_cfg");
    super.new(name);
  endfunction
endclass

// -----------------------------------------------------------------------------
// Upstream driver: s_valid / s_data, waits for s_ready.
// -----------------------------------------------------------------------------
class in_driver extends uvm_driver #(stream_item);
  `uvm_component_utils(in_driver)
  virtual fifo_if vif;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    if (!uvm_config_db#(virtual fifo_if)::get(this, "", "vif", vif))
      `uvm_fatal("NOVIF", "virtual interface not set")
  endfunction

  task run_phase(uvm_phase phase);
    vif.s_valid <= 1'b0;
    vif.s_data  <= '0;
    wait (vif.rst_n === 1'b1);
    @(posedge vif.clk);
    forever begin
      seq_item_port.get_next_item(req);
      repeat (req.delay) @(posedge vif.clk);
      vif.s_valid <= 1'b1;
      vif.s_data  <= req.data;
      // Hold valid + data until the FIFO accepts them (valid && ready on an edge).
      @(posedge vif.clk);
      while (vif.s_ready !== 1'b1) @(posedge vif.clk);
      vif.s_valid <= 1'b0;
      seq_item_port.item_done();
    end
  endtask
endclass

// -----------------------------------------------------------------------------
// Downstream "driver": randomly toggles m_ready to create backpressure.
// No sequencer needed - it only decides ready / not ready each cycle.
// -----------------------------------------------------------------------------
class ready_driver extends uvm_component;
  `uvm_component_utils(ready_driver)
  virtual fifo_if vif;
  fifo_env_cfg    cfg;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    if (!uvm_config_db#(virtual fifo_if)::get(this, "", "vif", vif))
      `uvm_fatal("NOVIF", "virtual interface not set")
    if (!uvm_config_db#(fifo_env_cfg)::get(this, "", "cfg", cfg))
      `uvm_fatal("NOCFG", "fifo_env_cfg not set")
  endfunction

  task run_phase(uvm_phase phase);
    vif.m_ready <= 1'b0;
    forever begin
      @(posedge vif.clk);
      vif.m_ready <= ($urandom_range(99) < cfg.ready_pct);
    end
  endtask
endclass
