# Verification Journey

Digital design verification projects in SystemVerilog, built while studying
for an MSc in Electronics Design and Technology at the University of Siegen.

| Project | What it shows | Key result |
|---|---|---|
| [UVM Verification of a Valid/Ready Stream FIFO](stream_fifo) | UVM testbench, scoreboard, SVA, functional coverage, mutation testing, Python regression | 6 of 6 planted bugs caught |
| [Traffic Light Controller: Design and Verification](traffic_light) | FSM design, self-checking testbench, 10 SVA properties, functional coverage | Testbench caught a real RTL bug in the first version |

All projects run on the AMD Vivado Simulator (xsim). Each folder has its own
README with the design, the verification approach, results and how to run it.
