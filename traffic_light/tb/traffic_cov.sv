`timescale 1ns / 1ps
// =============================================================================
// traffic_cov.sv - functional coverage for TrafficLightController
// -----------------------------------------------------------------------------
// Coverage does NOT check if the design is correct (the tests and assertions
// do that). It records WHICH situations the tests actually reached, so you
// can spot what was never tested (a "HOLE").
//
// What we want to see at least once:
//   - every state S0..S12
//   - every decision the controller can take:
//       S5 : wait (no car on B)          or go to yellow (car on B)
//       S11: hold green (cars only on B) or go to yellow (any other case)
//   - every combination of the car sensors (Sa, Sb) while in S11,
//     because that is the state where both sensors matter
// =============================================================================
module traffic_cov (
  input logic       clk,
  input logic       rst,     // active low
  input logic [3:0] state,   // the controller's state (0 = S0 ... 12 = S12)
  input logic       Sa, Sb
);

  logic [3:0] prev_state;    // state on the previous clock -> gives transitions

`ifndef VERILATOR             // covergroups: supported by Vivado, not Verilator
  // ---------------- the covergroup (Vivado reports it as a %) ----------------
  covergroup traffic_cg;
    // every state visited
    cp_state: coverpoint state {
      bins S[] = {[0:12]};               // one bin per state: S[0] ... S[12]
    }
    // the decisions, written as {previous state, current state}
    cp_decision: coverpoint {prev_state, state} {
      bins s5_wait   = {8'h55};          // S5  -> S5  : A waits for a car on B
      bins s5_go     = {8'h56};          // S5  -> S6  : car on B, A turns yellow
      bins s11_hold  = {8'hBB};          // S11 -> S11 : B holds green
      bins s11_go    = {8'hBC};          // S11 -> S12 : B turns yellow
    }
    // sensor combinations while in S11
    cp_s11_sensors: coverpoint {Sa, Sb} iff (state == 11) {
      bins no_cars  = {2'b00};
      bins only_B   = {2'b01};
      bins only_A   = {2'b10};
      bins both     = {2'b11};
    }
  endgroup

  traffic_cg cg = new();
`endif

  // ---------------- simple hit counters (work in every simulator) ----------
  // 13 states + 4 decisions + 4 sensor combinations = 21 bins
  int state_hits [13];
  int s5_wait, s5_go, s11_hold, s11_go;
  int s11_no_cars, s11_only_B, s11_only_A, s11_both;

  always @(posedge clk) begin
    if (rst) begin
`ifndef VERILATOR
      cg.sample();
`endif
      if (state <= 12) state_hits[state]++;
      if (prev_state == 5  && state == 5)  s5_wait++;
      if (prev_state == 5  && state == 6)  s5_go++;
      if (prev_state == 11 && state == 11) s11_hold++;
      if (prev_state == 11 && state == 12) s11_go++;
      if (state == 11) begin
        case ({Sa, Sb})
          2'b00: s11_no_cars++;
          2'b01: s11_only_B++;
          2'b10: s11_only_A++;
          2'b11: s11_both++;
        endcase
      end
    end
    prev_state <= state;
  end

  // ---------------- report: call this at the end of the test ----------------
  int holes;

  function void show_line(input string name, input int hits);
    if (hits == 0) begin
      $display("  %-22s %4d   <-- HOLE", name, hits);
      holes++;
    end
    else $display("  %-22s %4d", name, hits);
  endfunction

  function void report();
    holes = 0;
    $display("");
    $display("  FUNCTIONAL COVERAGE      hits");
    $display("  ---------------------- ----");
    for (int s = 0; s <= 12; s++)
      show_line($sformatf("state S%0d", s), state_hits[s]);
    show_line("S5  -> S5  (A waits)",   s5_wait);
    show_line("S5  -> S6  (A yellow)",  s5_go);
    show_line("S11 -> S11 (B holds)",   s11_hold);
    show_line("S11 -> S12 (B yellow)",  s11_go);
    show_line("in S11: no cars",        s11_no_cars);
    show_line("in S11: only B",         s11_only_B);
    show_line("in S11: only A",         s11_only_A);
    show_line("in S11: both",           s11_both);
    $display("  %0d of 21 bins hit", 21 - holes);
`ifndef VERILATOR
    $display("  Covergroup total: %0.1f%%", cg.get_inst_coverage());
`endif
    $display("");
  endfunction

endmodule
