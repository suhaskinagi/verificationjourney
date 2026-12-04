// =============================================================================
// stream_fifo.sv  -  Valid/ready stream FIFO (the DUT)
// -----------------------------------------------------------------------------
// A small first-word-fall-through FIFO with AXI-Stream-style valid/ready
// handshakes on both sides. Buffers like this sit in every link-layer data
// path (PCIe, USB, SerDes lanes): they absorb backpressure between producer
// and consumer without losing or reordering data.
//
//   s_valid/s_ready/s_data  : input  (upstream pushes data in)
//   m_valid/m_ready/m_data  : output (downstream pops data out)
//   level                   : number of entries currently stored (0..DEPTH)
//
// Handshake rule: a transfer happens on a rising clock edge when
// valid && ready are both 1.
//
// BUG parameter (for mutation testing - Installment 6):
//   BUG = 0 : correct design
//   BUG = 1 : FIFO refuses data one entry too early (loses capacity)
//   BUG = 2 : FIFO accepts data when full (overwrites unread data)
//   BUG = 3 : m_valid rises before the data is actually stored
//   BUG = 4 : read pointer advances even when downstream is not ready
//   BUG = 5 : level counts wrong on a simultaneous push + pop
//   BUG = 6 : LSB of the word that fills the last free slot is flipped
// =============================================================================
module stream_fifo #(
  parameter int DATA_W = 8,
  parameter int DEPTH  = 8,     // must be a power of two
  parameter int BUG    = 0
) (
  input  logic              clk,
  input  logic            rst_n,
  // input side
  input  logic              s_valid,
  output logic              s_ready,
  input  logic [DATA_W-1:0] s_data,
  // output side
  output logic              m_valid,
  input  logic              m_ready,
  output logic [DATA_W-1:0] m_data,
  // status
  output logic [$clog2(DEPTH):0] level
);

  localparam int AW = $clog2(DEPTH);

  logic [DATA_W-1:0] mem [DEPTH];
  logic [AW-1:0]     wr_ptr, rd_ptr;
  logic [AW:0]       count;
  logic              push, pop;

  // ---------------------------------------------------------------- handshakes
  always_comb begin
    s_ready = (count < DEPTH);
    if (BUG == 1) s_ready = (count < DEPTH - 1);
    if (BUG == 2) s_ready = (count <= DEPTH);

    m_valid = (count != 0);
    if (BUG == 3) m_valid = (count != 0) || s_valid;
  end

  assign push   = s_valid && s_ready;
  assign pop    = (BUG == 4) ? m_valid : (m_valid && m_ready);
  assign m_data = mem[rd_ptr];
  assign level  = count;

  // ------------------------------------------------------------------ storage
  always_ff @(posedge clk) begin
    if (push) begin
      if (BUG == 6 && count == DEPTH - 1) mem[wr_ptr] <= s_data ^ 1'b1;
      else                                mem[wr_ptr] <= s_data;
    end
  end

  // ---------------------------------------------------------- pointers, count
  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      wr_ptr <= '0;
      rd_ptr <= '0;
      count  <= '0;
    end else begin
      if (push) wr_ptr <= wr_ptr + 1'b1;   // wraps naturally (DEPTH = 2^AW)
      if (pop)  rd_ptr <= rd_ptr + 1'b1;

      case ({push, pop})
        2'b10:   count <= count + 1'b1;
        2'b01:   count <= count - 1'b1;
        2'b11:   count <= (BUG == 5) ? count + 1'b1 : count;
        default: count <= count;
      endcase
    end
  end

endmodule
