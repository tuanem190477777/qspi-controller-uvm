class apb_monitor extends uvm_monitor;

    `uvm_component_utils(apb_monitor)

    virtual apb_if                vif;
    uvm_analysis_port #(apb_item) ap;

    function new(string name, uvm_component parent);
        super.new(name, parent);
        ap = new("ap", this);
    endfunction

    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        if (!uvm_config_db #(virtual apb_if)::get(this, "", "vif", vif))
            `uvm_fatal("APB_MON", "virtual interface not set")
    endfunction

    virtual task run_phase(uvm_phase phase);
        apb_item     item;
        int unsigned waits = 0;
        forever begin
            @(vif.mon_cb);
            if (vif.rst_n !== 1'b1 || !(vif.mon_cb.psel && vif.mon_cb.penable)) begin
                waits = 0;
                continue;
            end
            if (vif.mon_cb.pready !== 1'b1) begin
                waits++;
                continue;
            end
            item = apb_item::type_id::create("item");
            item.addr        = vif.mon_cb.paddr;
            item.write       = vif.mon_cb.pwrite;
            item.strb        = vif.mon_cb.pstrb;
            item.data        = item.write ? vif.mon_cb.pwdata : vif.mon_cb.prdata;
            item.slverr      = vif.mon_cb.pslverr;
            item.wait_states = waits;
            waits = 0;
            ap.write(item);
        end
    endtask

endclass
