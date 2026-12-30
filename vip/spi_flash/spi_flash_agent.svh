class spi_flash_agent extends uvm_agent;

    `uvm_component_utils(spi_flash_agent)

    spi_flash_cfg     cfg;
    spi_flash_model   model;
    spi_flash_monitor monitor;

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        if (!uvm_config_db #(spi_flash_cfg)::get(this, "", "cfg", cfg))
            cfg = spi_flash_cfg::type_id::create("cfg");
        monitor = spi_flash_monitor::type_id::create("monitor", this);
        if (get_is_active() == UVM_ACTIVE) begin
            model     = spi_flash_model::type_id::create("model", this);
            model.cfg = cfg;
        end
    endfunction

endclass
