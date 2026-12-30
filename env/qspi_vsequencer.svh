class qspi_vsequencer extends uvm_sequencer #(uvm_sequence_item);

    `uvm_component_utils(qspi_vsequencer)

    uvm_sequencer #(apb_item) apb_sqr;
    qspi_reg_block            regs;
    spi_flash_cfg             flash_cfg;
    spi_flash_model           flash;
    virtual spi_flash_if      spi_vif;
    virtual qspi_irq_if       irq_vif;

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        if (!uvm_config_db #(virtual spi_flash_if)::get(this, "", "vif", spi_vif))
            `uvm_fatal("VSQR", "spi interface not set")
        if (!uvm_config_db #(virtual qspi_irq_if)::get(this, "", "irq_vif", irq_vif))
            `uvm_fatal("VSQR", "irq interface not set")
    endfunction

endclass
