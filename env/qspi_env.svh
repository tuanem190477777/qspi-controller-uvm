class qspi_env extends uvm_env;

    `uvm_component_utils(qspi_env)

    apb_agent                      apb;
    spi_flash_agent                flash;
    qspi_reg_block                 regs;
    qspi_reg_adapter               adapter;
    uvm_reg_predictor #(apb_item)  predictor;
    qspi_scoreboard                scoreboard;
    qspi_coverage                  coverage;
    qspi_vsequencer                vsequencer;

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        apb        = apb_agent::type_id::create("apb", this);
        flash      = spi_flash_agent::type_id::create("flash", this);
        adapter    = qspi_reg_adapter::type_id::create("adapter");
        predictor  = uvm_reg_predictor #(apb_item)::type_id::create("predictor", this);
        scoreboard = qspi_scoreboard::type_id::create("scoreboard", this);
        coverage   = qspi_coverage::type_id::create("coverage", this);
        vsequencer = qspi_vsequencer::type_id::create("vsequencer", this);
        regs       = qspi_reg_block::type_id::create("regs");
        regs.build();
    endfunction

    virtual function void connect_phase(uvm_phase phase);
        super.connect_phase(phase);
        // The mirror follows the bus monitor, not the driver.
        regs.default_map.set_sequencer(apb.sequencer, adapter);
        regs.default_map.set_auto_predict(0);
        predictor.map     = regs.default_map;
        predictor.adapter = adapter;
        apb.monitor.ap.connect(predictor.bus_in);

        apb.monitor.ap.connect(scoreboard.apb_imp);
        apb.monitor.ap.connect(coverage.apb_imp);
        flash.monitor.ap.connect(scoreboard.spi_imp);
        scoreboard.cmd_ap.connect(coverage.cmd_imp);

        vsequencer.apb_sqr   = apb.sequencer;
        vsequencer.regs      = regs;
        vsequencer.flash_cfg = flash.cfg;
        vsequencer.flash     = flash.model;
    endfunction

endclass
