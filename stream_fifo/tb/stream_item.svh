// =============================================================================
// stream_item.svh - one data word travelling through the FIFO (Installment 2)
// =============================================================================
class stream_item extends uvm_sequence_item;
  `uvm_object_utils(stream_item)

  rand bit [`FIFO_DATA_W-1:0] data;
  rand int unsigned           delay;   // idle cycles before driving this word

  // Mostly back-to-back traffic, sometimes a short gap.
  constraint c_delay { delay dist { 0 := 70, [1:3] := 30 }; }

  function new(string name = "stream_item");
    super.new(name);
  endfunction

  function string convert2string();
    return $sformatf("data=0x%02h delay=%0d", data, delay);
  endfunction
endclass
