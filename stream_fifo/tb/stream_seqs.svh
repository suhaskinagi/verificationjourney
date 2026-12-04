// =============================================================================
// stream_seqs.svh - stimulus (Installment 2)
// =============================================================================

// N random words with random gaps.
class rand_seq extends uvm_sequence #(stream_item);
  `uvm_object_utils(rand_seq)
  int unsigned num_items = 100;

  function new(string name = "rand_seq");
    super.new(name);
  endfunction

  task body();
    repeat (num_items) begin
      req = stream_item::type_id::create("req");
      start_item(req);
      if (!req.randomize()) `uvm_fatal("SEQ", "randomize failed")
      finish_item(req);
    end
  endtask
endclass

// N random words with NO gaps - pushes as hard as possible to fill the FIFO.
class burst_seq extends rand_seq;
  `uvm_object_utils(burst_seq)

  function new(string name = "burst_seq");
    super.new(name);
  endfunction

  task body();
    repeat (num_items) begin
      req = stream_item::type_id::create("req");
      start_item(req);
      if (!req.randomize()) `uvm_fatal("SEQ", "randomize failed")
      req.delay = 0;   // random data, but never a gap
      finish_item(req);
    end
  endtask
endclass
