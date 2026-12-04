# Traffic Light Controller: Design and Verification

A two-road traffic light controller (finite state machine) written in
SystemVerilog, verified with a self-checking testbench, 10 SystemVerilog
Assertions and functional coverage.

## The design
Two roads, A and B, cross. Sensors `Sa` and `Sb` report a car waiting on each road.

| States | Road A | Road B | Moves on when |
|---|---|---|---|
| S0–S4 | green | red | every clock |
| S5 | green | red | a car is waiting on B (`Sb`) |
| S6 | yellow | red | every clock |
| S7–S10 | red | green | every clock |
| S11 | red | green | a car is on A, or no car is on B |
| S12 | red | yellow | every clock |

Road A gets at least 6 clocks of green, and road B at least 5.

## Verification
| File | What it checks |
|---|---|
| `tb/tb_traffic.sv` | Directed tests T1–T6: reset state, holding green, switching on sensor input, minimum green time |
| `tb/traffic_sva.sv` | 10 assertions on every clock: never both green, at least one road red, yellow always between green and red, holding green, minimum green time |
| `tb/traffic_cov.sv` | Functional coverage: all 13 states, every decision at S5 and S11, all sensor combinations in S11 |

## Results
- All tests and all assertions pass on the final design.
- During verification, the testbench found a bug in the first version
  (a duplicated `case` item), which was then fixed. It was caught by tests
  T2/T3a and assertion A8.
- Assertions were also checked against planted bugs: skipping yellow (caught
  by A4) and green while the other road is still yellow (caught by A2).
- **Coverage:** 19 of 21 bins hit. Two holes: S11 with no cars, and S11 with
  cars only on A. *(Next step: test T7 to close them.)*

## How to run (Vivado)
1. Add `rtl/TrafficLightController.sv` as a design source.
2. Add the three files in `tb/` as simulation sources and set `tb_traffic` as top.
3. Settings → Simulation → `xsim.simulate.runtime` = `all`.
4. Run Behavioral Simulation. The Tcl Console prints the PASS/FAIL lines,
   the coverage table and a final summary.

## Files
```
rtl/TrafficLightController.sv   the design (FSM)
tb/tb_traffic.sv                testbench (top): clock, reset, tests T1-T6
tb/traffic_sva.sv               assertions A1-A10
tb/traffic_cov.sv               functional coverage
```
