// =============================================================================
// stream_monitor.svh - watches pins, reports every completed transfer
// (Installment 2). The same class watches either side of the FIFO.
// =============================================================================
class stream_monitor extends uvm_monitor;
  `uvm_component_utils(stream_monitor)

  typedef enum {IN_SIDE, OUT_SIDE} side_e;
  side_e          side = IN_SIDE;
  virtual fifo_if vif;
  uvm_analysis_port #(stream_item) ap;

  function new(string name, uvm_component parent);
    super.new(name, parent);
    ap = new("ap", this);
  endfunction

  function void build_phase(uvm_phase phase);
    if (!uvm_config_db#(virtual fifo_if)::get(this, "", "vif", vif))
      `uvm_fatal("NOVIF", "virtual interface not set")
  endfunction

  task run_phase(uvm_phase phase);
    stream_item tr;
    forever begin
      @(posedge vif.clk);
      if (vif.rst_n !== 1'b1) continue;
      if (side == IN_SIDE && vif.s_valid && vif.s_ready) begin
        tr = stream_item::type_id::create("in_tr");
        tr.data = vif.s_data;
        ap.write(tr);
      end
      if (side == OUT_SIDE && vif.m_valid && vif.m_ready) begin
        tr = stream_item::type_id::create("out_tr");
        tr.data = vif.m_data;
        ap.write(tr);
      end
    end
  endtask
endclass
