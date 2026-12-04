// =============================================================================
// fifo_sva.sv - SystemVerilog Assertions (Installment 4)
// -----------------------------------------------------------------------------
// Each property is one sentence of the spec written as a checkable rule.
// A failing assertion raises a UVM_ERROR, so the test fails automatically.
// =============================================================================
`include "uvm_macros.svh"

module fifo_sva #(
  parameter int DATA_W = 8,
  parameter int DEPTH  = 8
) (
  input logic                    clk,
  input logic                    rst_n,
  input logic                    s_valid,
  input logic                    s_ready,
  input logic [DATA_W-1:0]       s_data,
  input logic                    m_valid,
  input logic                    m_ready,
  input logic [DATA_W-1:0]       m_data,
  input logic [$clog2(DEPTH):0]  level
);
  import uvm_pkg::*;

  wire push = s_valid && s_ready;
  wire pop  = m_valid && m_ready;

  // Every property below is checked on the rising clock edge and ignored
  // during reset:  @(posedge clk) disable iff (!rst_n)

  // ---- Protocol rule for the UPSTREAM side (checks our own driver) ----------
  // Once valid is raised, it must stay up with stable data until accepted.
  ASM_IN_HOLD: assert property (@(posedge clk) disable iff (!rst_n)
      s_valid && !s_ready |=> s_valid && $stable(s_data))
    else `uvm_error("SVA", "Input side dropped valid or changed data before s_ready")

  // ---- Rules for the DUT ---------------------------------------------------
  // R1: output data must not change while the consumer is stalling.
  A_OUT_HOLD: assert property (@(posedge clk) disable iff (!rst_n)
      m_valid && !m_ready |=> m_valid && $stable(m_data))
    else `uvm_error("SVA", "m_valid/m_data changed while m_ready was low")

  // R2: a full FIFO must refuse new data.
  A_NO_OVERFLOW: assert property (@(posedge clk) disable iff (!rst_n)
      level == DEPTH |-> !s_ready)
    else `uvm_error("SVA", "s_ready is high while the FIFO is full")

  // R3: a FIFO that is not full must accept data (no lost capacity).
  A_NO_LOST_CAPACITY: assert property (@(posedge clk) disable iff (!rst_n)
      level < DEPTH |-> s_ready)
    else `uvm_error("SVA", $sformatf("s_ready low with only %0d of %0d entries used", level, DEPTH))

  // R4: m_valid means "there is stored data", nothing else.
  A_VALID_MATCHES_LEVEL: assert property (@(posedge clk) disable iff (!rst_n)
      m_valid == (level != 0))
    else `uvm_error("SVA", $sformatf("m_valid=%0b but level=%0d", m_valid, level))

  // R5: level moves by exactly (+1 per push) and (-1 per pop).
  A_LEVEL_TRACKS: assert property (@(posedge clk) disable iff (!rst_n)
      $past(rst_n) |->
        int'(level) == int'($past(level)) + int'($past(push)) - int'($past(pop)))
    else `uvm_error("SVA", "level did not follow push/pop")

  // R6: level never exceeds DEPTH.
  A_LEVEL_BOUND: assert property (@(posedge clk) disable iff (!rst_n)
      level <= DEPTH)
    else `uvm_error("SVA", "level > DEPTH")

  // ---- Cover properties: prove the interesting situations really happened --
  C_FULL:            cover property (@(posedge clk) disable iff (!rst_n) level == DEPTH);
  C_PUSH_WHEN_FULL:  cover property (@(posedge clk) disable iff (!rst_n) level == DEPTH && s_valid);
  C_PUSH_AND_POP:    cover property (@(posedge clk) disable iff (!rst_n) push && pop);
  C_STALL_THEN_POP:  cover property (@(posedge clk) disable iff (!rst_n) m_valid && !m_ready ##1 pop);

endmodule
