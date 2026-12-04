`timescale 1ns / 1ps
// =============================================================================
// tb_traffic.sv - simple SystemVerilog testbench for TrafficLightController
// -----------------------------------------------------------------------------
// Road A and road B cross. Sa = car waiting on road A, Sb = car waiting on B.
// rst is ACTIVE LOW (rst = 0 resets the controller).
//
// Safety rules (checked automatically on EVERY clock):
//   R1. Each road shows exactly one light (red, yellow or green).
//   R2. At least one road is red (never two non-red roads at once).
//
// Assertions A1-A10 (in traffic_sva.sv) are also checked on every clock.
// Coverage (in traffic_cov.sv) is printed at the end: look for "HOLE".
//
// Behaviour tests (the steps in the "THE TEST" block):
//   T1. After reset, road A is green and road B is red.
//   T2. With no car on B, road A STAYS green.
//   T3. When a car arrives on B: A goes yellow, then B goes green.
//   T4. B stays green while cars are on B and none on A.
//   T5. When a car arrives on A: B goes yellow, then A goes green again.
//   T6. A stays green for at least 6 clocks, even if a car waits on B.
// =============================================================================
module tb_traffic;

  // ---------------- signals ----------------
  logic clk = 0;
  logic rst;
  logic Sa, Sb;
  logic Ra, Ya, Ga;
  logic Rb, Yb, Gb;

  int errors = 0;

  // ---------------- clock: 10 ns period ----------------
  always #5 clk = ~clk;

  // ---------------- the design under test ----------------
  TrafficLightController dut (
    .clk(clk), .rst(rst),
    .Sa(Sa),   .Sb(Sb),
    .Ra(Ra),   .Ya(Ya), .Ga(Ga),
    .Rb(Rb),   .Yb(Yb), .Gb(Gb)
  );

  // ---------------- the assertions (traffic_sva.sv) ----------------
  // Watches the same signals as the design and checks the rules every clock.
  traffic_sva sva (
    .clk(clk), .rst(rst),
    .Sa(Sa),   .Sb(Sb),
    .Ra(Ra),   .Ya(Ya), .Ga(Ga),
    .Rb(Rb),   .Yb(Yb), .Gb(Gb)
  );

  // ---------------- functional coverage (traffic_cov.sv) ----------------
  // dut.state reaches inside the design to read its current state.
  traffic_cov cov (
    .clk(clk), .rst(rst),
    .state(dut.state),
    .Sa(Sa),   .Sb(Sb)
  );

  // ---------------- helpers: lights as text, for messages ----------------
  function string color(input logic r, y, g);
    if (g) return "GREEN";
    if (y) return "YELLOW";
    if (r) return "RED";
    return "OFF";
  endfunction

  function string lights();
    return {"A:", color(Ra, Ya, Ga), "  B:", color(Rb, Yb, Gb)};
  endfunction

  // ---------------- helper: report a check ----------------
  task automatic check(input bit ok, input string what);
    if (ok) $display("[%0t] PASS  %s", $time, what);
    else begin
      $display("[%0t] FAIL  %s   (lights now %s)", $time, what, lights());
      errors++;
    end
  endtask

  // ---------------- helper: reset the controller ----------------
  task automatic do_reset();
    rst = 0;                       // active low: reset ON
    repeat (2) @(posedge clk);
    @(negedge clk);                // release reset BETWEEN clock edges,
    rst = 1;                       // never exactly on one (avoids a race)
  endtask

  // ---------------- helper: wait until a given light turns on ----------------
  // which = GA, YA, GB or YB. Waits at most max_cycles clocks.
  localparam int GA = 0, YA = 1, GB = 2, YB = 3;

  task automatic wait_for(input int which, input int max_cycles, output bit seen);
    seen = 0;
    for (int i = 0; i < max_cycles && !seen; i++) begin
      @(posedge clk); #1;
      case (which)
        GA: seen = Ga;
        YA: seen = Ya;
        GB: seen = Gb;
        YB: seen = Yb;
      endcase
    end
  endtask

  // ---------------- SAFETY RULES: checked on every clock ----------------
  always @(posedge clk) begin
    #1;                                    // let the outputs settle
    if (rst) begin
      if (int'(Ra) + int'(Ya) + int'(Ga) != 1) begin          // exactly one light on road A
        $display("[%0t] FAIL  R1: road A shows %b (R,Y,G) - must be exactly one light", $time, {Ra,Ya,Ga});
        errors++;
      end
      if (int'(Rb) + int'(Yb) + int'(Gb) != 1) begin          // exactly one light on road B
        $display("[%0t] FAIL  R1: road B shows %b (R,Y,G) - must be exactly one light", $time, {Rb,Yb,Gb});
        errors++;
      end
      if (!(Ra || Rb)) begin
        $display("[%0t] FAIL  R2: no road is red! %s", $time, lights());
        errors++;
      end
    end
  end

  // ---------------- THE TEST ----------------
  initial begin
    bit seen;
    bit stayed_green;
    int green_clocks;

    // ===== Part 1: normal traffic =====
    Sa = 0; Sb = 0;
    do_reset();

    // T1: after reset, A green and B red
    check(Ga && Rb, "T1: after reset A is green and B is red");

    // T2: no car on B for 20 clocks -> A must stay green the whole time
    stayed_green = 1;
    repeat (20) begin
      @(posedge clk); #1;
      if (!Ga) stayed_green = 0;
    end
    check(stayed_green, "T2: with no car on B, A stays green");

    // T3: a car arrives on B -> A yellow, then B green
    Sb = 1;
    wait_for(YA, 15, seen);
    check(seen, "T3a: car on B -> A turns yellow");
    wait_for(GB, 5, seen);
    check(seen, "T3b: then B turns green");

    // T4: car still on B, none on A -> B stays green for 10 more clocks
    stayed_green = 1;
    repeat (10) begin
      @(posedge clk); #1;
      if (!Gb) stayed_green = 0;
    end
    check(stayed_green, "T4: cars only on B -> B stays green");

    // T5: a car arrives on A -> B yellow, then A green
    Sa = 1;
    wait_for(YB, 5, seen);
    check(seen, "T5a: car on A -> B turns yellow");
    wait_for(GA, 5, seen);
    check(seen, "T5b: then A turns green again");

    // ===== Part 2: minimum green time =====
    // T6: a car waits on B from the very start. A must still stay green
    //     for at least 6 clocks (states S0..S5) before turning yellow.
    Sa = 0; Sb = 1;
    do_reset();
    green_clocks = 0;
    while (Ga && green_clocks < 50) begin
      green_clocks++;
      @(posedge clk); #1;
    end
    check(green_clocks >= 6,
          $sformatf("T6: A stays green at least 6 clocks (measured %0d)", green_clocks));

    // ===== Summary =====
    cov.report();                  // print the coverage table
    $display("--------------------------------------------");
    $display("Test checks failed : %0d", errors);
    $display("Assertions failed  : %0d", sva.sva_errors);
    if (errors == 0 && sva.sva_errors == 0) $display("*** ALL CHECKS PASSED ***");
    else $display("*** %0d CHECK(S) FAILED ***", errors + sva.sva_errors);
    $display("--------------------------------------------");
    $finish;
  end

endmodule
