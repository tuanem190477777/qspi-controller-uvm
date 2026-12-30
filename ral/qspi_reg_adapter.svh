class qspi_reg_adapter extends uvm_reg_adapter;

    `uvm_object_utils(qspi_reg_adapter)

    function new(string name = "qspi_reg_adapter");
        super.new(name);
        supports_byte_enable = 0;
        provides_responses   = 0;
    endfunction

    virtual function uvm_sequence_item reg2bus(const ref uvm_reg_bus_op rw);
        apb_item item = apb_item::type_id::create("item");
        item.addr        = rw.addr[15:0];
        item.write       = (rw.kind == UVM_WRITE);
        item.data        = rw.data[31:0];
        item.strb        = 4'hF;
        item.idle_cycles = 0;
        return item;
    endfunction

    virtual function void bus2reg(uvm_sequence_item bus_item, ref uvm_reg_bus_op rw);
        apb_item item;
        if (!$cast(item, bus_item)) begin
            `uvm_fatal("RAL", "bus item is not an apb_item")
            return;
        end
        rw.kind    = item.write ? UVM_WRITE : UVM_READ;
        rw.addr    = item.addr;
        rw.data    = item.data;
        rw.status  = item.slverr ? UVM_NOT_OK : UVM_IS_OK;
        // A refused transfer changes no register, so it must not change the mirror.
        rw.byte_en = item.slverr ? '0 : '1;
    endfunction

endclass
