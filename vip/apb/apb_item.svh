class apb_item extends uvm_sequence_item;

    rand bit [15:0]   addr;
    rand bit          write;
    rand bit [31:0]   data;         // write data, or read data after the transfer
    rand bit [3:0]    strb;
    rand int unsigned idle_cycles;  // idle clocks before the transfer
    bit               slverr;
    int unsigned      wait_states;

    constraint c_strb { soft strb == 4'hF; }
    constraint c_idle { idle_cycles dist {0 := 6, [1:3] := 3, [4:8] := 1}; }

    `uvm_object_utils_begin(apb_item)
        `uvm_field_int(addr,   UVM_ALL_ON | UVM_HEX)
        `uvm_field_int(write,  UVM_ALL_ON)
        `uvm_field_int(data,   UVM_ALL_ON | UVM_HEX)
        `uvm_field_int(strb,   UVM_ALL_ON | UVM_BIN)
        `uvm_field_int(slverr, UVM_ALL_ON)
    `uvm_object_utils_end

    function new(string name = "apb_item");
        super.new(name);
    endfunction

    virtual function string convert2string();
        return $sformatf("%s addr=%04h data=%08h strb=%b slverr=%0b",
                         write ? "WR" : "RD", addr, data, strb, slverr);
    endfunction

endclass
