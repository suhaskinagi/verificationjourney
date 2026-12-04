// =============================================================================
// fifo_env.svh - agents + environment: wiring everything together
// (Installment 3)
//
//              +-------------------- fifo_env ---------------------+
//  rand_seq -> | in_agent:  sequencer -> in_driver ---> s_* pins   |
//              |            monitor(IN)  --+                       |
//              |                           +--> scoreboard         |
//              | out_agent: monitor(OUT) --+                       |
//              |            ready_driver ------> m_ready pin       |
//              | coverage   (samples pins every clock)             |
//              +---------------------------------------------------+
// =============================================================================

class in_agent extends uvm_agent;
  `uvm_component_utils(in_agent)
  uvm_sequencer #(stream_item) sqr;
  in_driver                    drv;
  stream_monitor               mon;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    sqr = uvm_sequencer#(stream_item)::type_id::create("sqr", this);
    drv = in_driver::type_id::create("drv", this);
    mon = stream_monitor::type_id::create("mon", this);
    mon.side = stream_monitor::IN_SIDE;
  endfunction

  function void connect_phase(uvm_phase phase);
    drv.seq_item_port.connect(sqr.seq_item_export);
  endfunction
endclass

class out_agent extends uvm_agent;
  `uvm_component_utils(out_agent)
  ready_driver   drv;
  stream_monitor mon;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    drv = ready_driver::type_id::create("drv", this);
    mon = stream_monitor::type_id::create("mon", this);
    mon.side = stream_monitor::OUT_SIDE;
  endfunction
endclass

class fifo_env extends uvm_env;
  `uvm_component_utils(fifo_env)
  in_agent        in_agt;
  out_agent       out_agt;
  fifo_scoreboard sb;
  fifo_coverage   cov;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    in_agt  = in_agent::type_id::create("in_agt", this);
    out_agt = out_agent::type_id::create("out_agt", this);
    sb      = fifo_scoreboard::type_id::create("sb", this);
    cov     = fifo_coverage::type_id::create("cov", this);
  endfunction

  function void connect_phase(uvm_phase phase);
    in_agt.mon.ap.connect(sb.in_imp);
    out_agt.mon.ap.connect(sb.out_imp);
  endfunction
endclass
