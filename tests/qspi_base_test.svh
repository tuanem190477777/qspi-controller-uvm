class qspi_base_test extends uvm_test;

    `uvm_component_utils(qspi_base_test)

    qspi_env env;

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        env = qspi_env::type_id::create("env", this);
        uvm_root::get().set_timeout(50ms);
    endfunction

    virtual task run_phase(uvm_phase phase);
        phase.raise_objection(this);
        run_sequences();
        #1us;
        phase.drop_objection(this);
    endtask

    virtual task run_sequences();
    endtask

    task run_vseq(qspi_base_vseq vseq);
        `uvm_info("TEST", {"start ", vseq.get_name()}, UVM_LOW)
        vseq.start(env.vsequencer);
    endtask

    virtual function void report_phase(uvm_phase phase);
        uvm_report_server server = uvm_report_server::get_server();
        super.report_phase(phase);
        if (server.get_severity_count(UVM_ERROR) + server.get_severity_count(UVM_FATAL) == 0)
            `uvm_info("TEST", "TEST PASSED", UVM_NONE)
        else
            `uvm_info("TEST", "TEST FAILED", UVM_NONE)
    endfunction

endclass
