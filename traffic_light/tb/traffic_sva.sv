`timescale 1ns / 1ps
// =============================================================================
// traffic_sva.sv - SystemVerilog Assertions for TrafficLightController
// -----------------------------------------------------------------------------
// Each assertion is one rule of the traffic light, checked on EVERY clock.
// Read each one as a sentence:
//
//   assert property (@(posedge clk) disable iff (!rst)   A |-> B );
//                    "on every clock"  "ignore during reset"  "if A then B (same clock)"
//
//   A |=> B   means   "if A now, then B on the NEXT clock"
//   $fell(x)  means   "x was 1 on the last clock and is 0 now"
//   $rose(x)  means   "x was 0 on the last clock and is 1 now"
//   x[*6]     means   "x is 1 for 6 clocks in a row"
// =============================================================================
module traffic_sva (
  input logic clk,
  input logic rst,          // active low
  input logic Sa, Sb,
  input logic Ra, Ya, Ga,
  input logic Rb, Yb, Gb
);

  int sva_errors = 0;       // the testbench reads this at the end

  // -------------------------------------------------------------------------
  // SAFETY: things that must NEVER happen (a crash could follow)
  // -------------------------------------------------------------------------

  // A1: Both roads are never green at the same time.
  A1_never_both_green: assert property (@(posedge clk) disable iff (!rst)
      !(Ga && Gb))
    else begin sva_errors++; $error("A1 FAILED: both roads are green!"); end

  // A2: At least one road is always red.
  A2_one_road_red: assert property (@(posedge clk) disable iff (!rst)
      Ra || Rb)
    else begin sva_errors++; $error("A2 FAILED: no road is red!"); end

  // A3: Each road shows exactly one light (not zero, not two).
  A3_one_light_per_road: assert property (@(posedge clk) disable iff (!rst)
      (int'(Ra) + int'(Ya) + int'(Ga) == 1) && (int'(Rb) + int'(Yb) + int'(Gb) == 1))
    else begin sva_errors++; $error("A3 FAILED: a road shows zero or two lights"); end

  // -------------------------------------------------------------------------
  // SEQUENCE: the lights change in the right order
  // -------------------------------------------------------------------------

  // A4: Green never jumps straight to red: when A's green goes off, A is yellow.
  A4_A_green_then_yellow: assert property (@(posedge clk) disable iff (!rst)
      $fell(Ga) |-> Ya)
    else begin sva_errors++; $error("A4 FAILED: road A left green without going yellow"); end

  // A5: Same rule for road B.
  A5_B_green_then_yellow: assert property (@(posedge clk) disable iff (!rst)
      $fell(Gb) |-> Yb)
    else begin sva_errors++; $error("A5 FAILED: road B left green without going yellow"); end

  // A6: Yellow on A lasts one clock, then B gets green.
  A6_A_yellow_then_B_green: assert property (@(posedge clk) disable iff (!rst)
      Ya |=> Gb)
    else begin sva_errors++; $error("A6 FAILED: after A yellow, B did not turn green"); end

  // A7: Yellow on B lasts one clock, then A gets green.
  A7_B_yellow_then_A_green: assert property (@(posedge clk) disable iff (!rst)
      Yb |=> Ga)
    else begin sva_errors++; $error("A7 FAILED: after B yellow, A did not turn green"); end

  // -------------------------------------------------------------------------
  // BEHAVIOUR: the lights react to the car sensors correctly
  // -------------------------------------------------------------------------

  // A8: While no car waits on B, road A keeps its green.
  A8_A_holds_green: assert property (@(posedge clk) disable iff (!rst)
      (Ga && !Sb) |=> Ga)
    else begin sva_errors++; $error("A8 FAILED: A lost green although no car waits on B"); end

  // A9: While cars wait on B and none on A, road B keeps its green.
  A9_B_holds_green: assert property (@(posedge clk) disable iff (!rst)
      (Gb && Sb && !Sa) |=> Gb)
    else begin sva_errors++; $error("A9 FAILED: B lost green although only B has cars"); end

  // A10: Once A turns green, it stays green for at least 6 clocks.
  A10_A_min_green: assert property (@(posedge clk) disable iff (!rst)
      $rose(Ga) |-> Ga [*6])
    else begin sva_errors++; $error("A10 FAILED: road A was green for less than 6 clocks"); end

endmodule
