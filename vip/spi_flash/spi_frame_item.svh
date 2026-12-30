// Everything seen on the bus while chip select was low.
class spi_frame_item extends uvm_sequence_item;

    `uvm_object_utils(spi_frame_item)

    realtime  t_fall;
    realtime  t_rise;
    realtime  t_high;           // chip select high time before the frame, 0 for the first
    bit       idle_level;       // SCLK when chip select fell

    // One entry for each SCLK edge
    realtime  edge_time[$];
    bit       edge_level[$];
    bit [3:0] edge_bus[$];
    bit [3:0] edge_oe[$];       // lines driven by the controller

    function new(string name = "spi_frame_item");
        super.new(name);
    endfunction

    virtual function string convert2string();
        return $sformatf("frame at %0t: %0d SCLK edges", t_fall, edge_time.size());
    endfunction

endclass
