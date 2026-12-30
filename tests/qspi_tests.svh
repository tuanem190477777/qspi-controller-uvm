// One test for each feature, and one that runs all of them.

// Reset values, bit bash, read-only and unused addresses
class qspi_reg_test extends qspi_base_test;

    `uvm_component_utils(qspi_reg_test)

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    virtual task run_sequences();
        run_vseq(qspi_reg_vseq::type_id::create("reg_vseq"));
    endtask

endclass

// Flash ID, one page program and read back
class qspi_smoke_test extends qspi_base_test;

    `uvm_component_utils(qspi_smoke_test)

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    virtual task run_sequences();
        run_vseq(qspi_smoke_vseq::type_id::create("smoke_vseq"));
    endtask

endclass

// All lane formats, SPI modes and address sizes on the flash model, QPI
class qspi_flash_test extends qspi_base_test;

    `uvm_component_utils(qspi_flash_test)

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    virtual task run_sequences();
        run_vseq(qspi_flash_vseq::type_id::create("flash_vseq"));
    endtask

endclass

// Word lengths from 4 to 32 bits, data-only and full duplex
class qspi_word_test extends qspi_base_test;

    `uvm_component_utils(qspi_word_test)

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    virtual task run_sequences();
        run_vseq(qspi_word_vseq::type_id::create("word_vseq"));
    endtask

endclass

// Illegal APB accesses, FIFO errors, refused commands
class qspi_error_test extends qspi_base_test;

    `uvm_component_utils(qspi_error_test)

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    virtual task run_sequences();
        run_vseq(qspi_error_vseq::type_id::create("error_vseq"));
    endtask

endclass

// Interrupt flags and FIFO levels
class qspi_irq_test extends qspi_base_test;

    `uvm_component_utils(qspi_irq_test)

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    virtual task run_sequences();
        run_vseq(qspi_irq_vseq::type_id::create("irq_vseq"));
    endtask

endclass

// Board delay and rx_delay
class qspi_delay_test extends qspi_base_test;

    `uvm_component_utils(qspi_delay_test)

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    virtual task run_sequences();
        run_vseq(qspi_delay_vseq::type_id::create("delay_vseq"));
    endtask

endclass

// Constrained random commands
class qspi_random_test extends qspi_base_test;

    `uvm_component_utils(qspi_random_test)

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    virtual task run_sequences();
        run_vseq(qspi_random_vseq::type_id::create("random_vseq"));
    endtask

endclass

// Reset during a command
class qspi_reset_test extends qspi_base_test;

    `uvm_component_utils(qspi_reset_test)

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    virtual task run_sequences();
        run_vseq(qspi_reset_vseq::type_id::create("reset_vseq"));
    endtask

endclass

// Everything except the reset test, in one run
class qspi_full_test extends qspi_base_test;

    `uvm_component_utils(qspi_full_test)

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    virtual task run_sequences();
        run_vseq(qspi_reg_vseq::type_id::create("reg_vseq"));
        run_vseq(qspi_smoke_vseq::type_id::create("smoke_vseq"));
        run_vseq(qspi_flash_vseq::type_id::create("flash_vseq"));
        run_vseq(qspi_word_vseq::type_id::create("word_vseq"));
        run_vseq(qspi_error_vseq::type_id::create("error_vseq"));
        run_vseq(qspi_irq_vseq::type_id::create("irq_vseq"));
        run_vseq(qspi_delay_vseq::type_id::create("delay_vseq"));
        run_vseq(qspi_random_vseq::type_id::create("random_vseq"));
    endtask

endclass
