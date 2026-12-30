class apb_driver extends uvm_driver #(apb_item);

    `uvm_component_utils(apb_driver)

    virtual apb_if vif;

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        if (!uvm_config_db #(virtual apb_if)::get(this, "", "vif", vif))
            `uvm_fatal("APB_DRV", "virtual interface not set")
    endfunction

    virtual task run_phase(uvm_phase phase);
        idle_bus();
        forever begin
            seq_item_port.get_next_item(req);
            drive(req);
            seq_item_port.item_done();
        end
    endtask

    task idle_bus();
        vif.psel    <= 1'b0;
        vif.penable <= 1'b0;
        vif.pwrite  <= 1'b0;
        vif.paddr   <= '0;
        vif.pwdata  <= '0;
        vif.pstrb   <= '0;
        vif.pprot   <= '0;
        @(vif.drv_cb);
    endtask

    task drive(apb_item item);
        repeat (item.idle_cycles)
            @(vif.drv_cb);

        // SETUP
        vif.drv_cb.psel    <= 1'b1;
        vif.drv_cb.penable <= 1'b0;
        vif.drv_cb.pwrite  <= item.write;
        vif.drv_cb.paddr   <= item.addr;
        vif.drv_cb.pwdata  <= item.write ? item.data : $urandom();
        vif.drv_cb.pstrb   <= item.write ? item.strb : 4'h0;
        vif.drv_cb.pprot   <= $urandom_range(7);
        @(vif.drv_cb);

        // ACCESS, held until PREADY
        vif.drv_cb.penable <= 1'b1;
        item.wait_states = 0;
        @(vif.drv_cb);
        while (vif.drv_cb.pready !== 1'b1) begin
            item.wait_states++;
            @(vif.drv_cb);
        end
        item.slverr = vif.drv_cb.pslverr;
        if (!item.write)
            item.data = vif.drv_cb.prdata;

        vif.drv_cb.psel    <= 1'b0;
        vif.drv_cb.penable <= 1'b0;
    endtask

endclass
