`timescale 1ns / 1ps
// =============================================================================
// TrafficLightController.sv - traffic light for two crossing roads (A and B)
// -----------------------------------------------------------------------------
// Inputs : Sa = car waiting on road A, Sb = car waiting on road B
//          rst is ACTIVE LOW (rst = 0 resets the controller)
// Outputs: Ra/Ya/Ga = red/yellow/green for road A, Rb/Yb/Gb for road B
//
// States (one clock each, unless it waits):
//   S0..S5  : A green, B red   (S5 waits here until a car arrives on B)
//   S6      : A yellow, B red
//   S7..S11 : A red, B green   (S11 waits while cars on B and none on A)
//   S12     : A red, B yellow
// =============================================================================
module TrafficLightController (
  input  logic clk,
  input  logic rst,          // active low
  input  logic Sa, Sb,
  output logic Ra, Ya, Ga,
  output logic Rb, Yb, Gb
);

  // Named states instead of plain numbers (SystemVerilog "enum")
  typedef enum logic [3:0] {
    S0, S1, S2, S3, S4, S5,          // A green
    S6,                              // A yellow
    S7, S8, S9, S10, S11,            // B green
    S12                              // B yellow
  } state_t;

  state_t state, next_state;

  // ---------------- state register (flip-flops) ----------------
  always_ff @(posedge clk or negedge rst) begin
    if (!rst) state <= S0;
    else      state <= next_state;
  end

  // ---------------- next-state logic ----------------
  always_comb begin
    next_state = state;
    case (state)
      // these states simply move on to the next one
      S0, S1, S2, S3, S4,
      S6, S7, S8, S9, S10: next_state = state_t'(state + 1);

      // A stays green until a car arrives on B
      S5:  if (Sb) next_state = S6;
           else    next_state = S5;

      // B stays green while cars are on B and none on A
      S11: if (Sb && !Sa) next_state = S11;
           else           next_state = S12;

      S12: next_state = S0;

      default: next_state = S0;
    endcase
  end

  // ---------------- output logic ----------------
  always_comb begin
    {Ra, Ya, Ga} = 3'b000;
    {Rb, Yb, Gb} = 3'b000;
    case (state)
      S0, S1, S2, S3, S4, S5: begin Ga = 1; Rb = 1; end   // A green,  B red
      S6:                     begin Ya = 1; Rb = 1; end   // A yellow, B red
      S7, S8, S9, S10, S11:   begin Ra = 1; Gb = 1; end   // A red,    B green
      S12:                    begin Ra = 1; Yb = 1; end   // A red,    B yellow
      default:                begin Ra = 1; Rb = 1; end   // safe: both red
    endcase
  end

endmodule
