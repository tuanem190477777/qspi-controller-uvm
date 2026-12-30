// Registers of the QSPI controller, one class for each register.

class qspi_ctrl_reg extends uvm_reg;

    `uvm_object_utils(qspi_ctrl_reg)

    rand uvm_reg_field lsb_first;
    rand uvm_reg_field cpha;
    rand uvm_reg_field cpol;
    rand uvm_reg_field role;
    rand uvm_reg_field en;

    function new(string name = "qspi_ctrl_reg");
        super.new(name, 32, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();
        lsb_first = uvm_reg_field::type_id::create("lsb_first");
        lsb_first.configure(this, 1, 4, "RW", 0, 1'h0, 1, 1, 0);
        cpha      = uvm_reg_field::type_id::create("cpha");
        cpha.configure(this, 1, 3, "RW", 0, 1'h0, 1, 1, 0);
        cpol      = uvm_reg_field::type_id::create("cpol");
        cpol.configure(this, 1, 2, "RW", 0, 1'h0, 1, 1, 0);
        role      = uvm_reg_field::type_id::create("role");
        role.configure(this, 1, 1, "RW", 0, 1'h0, 1, 1, 0);
        en        = uvm_reg_field::type_id::create("en");
        en.configure(this, 1, 0, "RW", 0, 1'h0, 1, 1, 0);
    endfunction

endclass

class qspi_clkdiv_reg extends uvm_reg;

    `uvm_object_utils(qspi_clkdiv_reg)

    rand uvm_reg_field divisor;

    function new(string name = "qspi_clkdiv_reg");
        super.new(name, 32, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();
        divisor = uvm_reg_field::type_id::create("divisor");
        divisor.configure(this, 16, 0, "RW", 0, 16'hFFFF, 1, 1, 0);
    endfunction

endclass

class qspi_frame_reg extends uvm_reg;

    `uvm_object_utils(qspi_frame_reg)

    rand uvm_reg_field word_len_m1;

    function new(string name = "qspi_frame_reg");
        super.new(name, 32, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();
        word_len_m1 = uvm_reg_field::type_id::create("word_len_m1");
        word_len_m1.configure(this, 6, 0, "RW", 0, 6'h7, 1, 1, 0);
    endfunction

endclass

class qspi_xip_cfg_reg extends uvm_reg;

    `uvm_object_utils(qspi_xip_cfg_reg)

    rand uvm_reg_field dummy_cyc;
    rand uvm_reg_field format;
    rand uvm_reg_field addr_bytes;
    rand uvm_reg_field opcode;
    rand uvm_reg_field en;

    function new(string name = "qspi_xip_cfg_reg");
        super.new(name, 32, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();
        dummy_cyc  = uvm_reg_field::type_id::create("dummy_cyc");
        dummy_cyc.configure(this, 8, 21, "RW", 0, 8'h0, 1, 1, 0);
        format     = uvm_reg_field::type_id::create("format");
        format.configure(this, 3, 18, "RW", 0, 3'h0, 1, 1, 0);
        addr_bytes = uvm_reg_field::type_id::create("addr_bytes");
        addr_bytes.configure(this, 2, 16, "RW", 0, 2'h0, 1, 1, 0);
        opcode     = uvm_reg_field::type_id::create("opcode");
        opcode.configure(this, 8, 8, "RW", 0, 8'h3, 1, 1, 0);
        en         = uvm_reg_field::type_id::create("en");
        en.configure(this, 1, 0, "RW", 0, 1'h0, 1, 1, 0);
    endfunction

endclass

class qspi_xip_mode_reg extends uvm_reg;

    `uvm_object_utils(qspi_xip_mode_reg)

    rand uvm_reg_field mode_count;
    rand uvm_reg_field mode_value;

    function new(string name = "qspi_xip_mode_reg");
        super.new(name, 32, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();
        mode_count = uvm_reg_field::type_id::create("mode_count");
        mode_count.configure(this, 5, 8, "RW", 0, 5'h0, 1, 1, 0);
        mode_value = uvm_reg_field::type_id::create("mode_value");
        mode_value.configure(this, 8, 0, "RW", 0, 8'h0, 1, 1, 0);
    endfunction

endclass

class qspi_cmd_reg extends uvm_reg;

    `uvm_object_utils(qspi_cmd_reg)

    rand uvm_reg_field start;
    rand uvm_reg_field duplex;
    rand uvm_reg_field no_opcode;
    rand uvm_reg_field rd;
    rand uvm_reg_field dummy_cyc;
    rand uvm_reg_field addr_bytes;
    rand uvm_reg_field format;
    rand uvm_reg_field opcode;

    function new(string name = "qspi_cmd_reg");
        super.new(name, 32, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();
        start      = uvm_reg_field::type_id::create("start");
        start.configure(this, 1, 31, "RW", 1, 1'h0, 1, 1, 0);
        duplex     = uvm_reg_field::type_id::create("duplex");
        duplex.configure(this, 1, 23, "RW", 0, 1'h0, 1, 1, 0);
        no_opcode  = uvm_reg_field::type_id::create("no_opcode");
        no_opcode.configure(this, 1, 22, "RW", 0, 1'h0, 1, 1, 0);
        rd         = uvm_reg_field::type_id::create("rd");
        rd.configure(this, 1, 21, "RW", 0, 1'h0, 1, 1, 0);
        dummy_cyc  = uvm_reg_field::type_id::create("dummy_cyc");
        dummy_cyc.configure(this, 8, 13, "RW", 0, 8'h0, 1, 1, 0);
        addr_bytes = uvm_reg_field::type_id::create("addr_bytes");
        addr_bytes.configure(this, 2, 11, "RW", 0, 2'h0, 1, 1, 0);
        format     = uvm_reg_field::type_id::create("format");
        format.configure(this, 3, 8, "RW", 0, 3'h0, 1, 1, 0);
        opcode     = uvm_reg_field::type_id::create("opcode");
        opcode.configure(this, 8, 0, "RW", 0, 8'h0, 1, 1, 0);
    endfunction

endclass

class qspi_addr_reg extends uvm_reg;

    `uvm_object_utils(qspi_addr_reg)

    rand uvm_reg_field addr;

    function new(string name = "qspi_addr_reg");
        super.new(name, 32, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();
        addr = uvm_reg_field::type_id::create("addr");
        addr.configure(this, 32, 0, "RW", 0, 32'h0, 1, 1, 0);
    endfunction

endclass

class qspi_len_reg extends uvm_reg;

    `uvm_object_utils(qspi_len_reg)

    rand uvm_reg_field byte_count;

    function new(string name = "qspi_len_reg");
        super.new(name, 32, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();
        byte_count = uvm_reg_field::type_id::create("byte_count");
        byte_count.configure(this, 16, 0, "RW", 0, 16'h0, 1, 1, 0);
    endfunction

endclass

class qspi_sts_reg extends uvm_reg;

    `uvm_object_utils(qspi_sts_reg)

    rand uvm_reg_field err_code;
    rand uvm_reg_field rx_empty;
    rand uvm_reg_field rx_full;
    rand uvm_reg_field tx_empty;
    rand uvm_reg_field tx_full;
    rand uvm_reg_field busy;

    function new(string name = "qspi_sts_reg");
        super.new(name, 32, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();
        err_code = uvm_reg_field::type_id::create("err_code");
        err_code.configure(this, 3, 5, "RO", 1, 3'h0, 1, 0, 0);
        err_code.set_compare(UVM_CHECK);
        rx_empty = uvm_reg_field::type_id::create("rx_empty");
        rx_empty.configure(this, 1, 4, "RO", 1, 1'h1, 1, 0, 0);
        rx_empty.set_compare(UVM_CHECK);
        rx_full  = uvm_reg_field::type_id::create("rx_full");
        rx_full.configure(this, 1, 3, "RO", 1, 1'h0, 1, 0, 0);
        rx_full.set_compare(UVM_CHECK);
        tx_empty = uvm_reg_field::type_id::create("tx_empty");
        tx_empty.configure(this, 1, 2, "RO", 1, 1'h1, 1, 0, 0);
        tx_empty.set_compare(UVM_CHECK);
        tx_full  = uvm_reg_field::type_id::create("tx_full");
        tx_full.configure(this, 1, 1, "RO", 1, 1'h0, 1, 0, 0);
        tx_full.set_compare(UVM_CHECK);
        busy     = uvm_reg_field::type_id::create("busy");
        busy.configure(this, 1, 0, "RO", 1, 1'h0, 1, 0, 0);
        busy.set_compare(UVM_CHECK);
    endfunction

endclass

class qspi_irq_raw_reg extends uvm_reg;

    `uvm_object_utils(qspi_irq_raw_reg)

    rand uvm_reg_field rx_lvl;
    rand uvm_reg_field tx_lvl;
    rand uvm_reg_field fl_err;
    rand uvm_reg_field rx_err;
    rand uvm_reg_field tx_err;
    rand uvm_reg_field done;

    function new(string name = "qspi_irq_raw_reg");
        super.new(name, 32, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();
        rx_lvl = uvm_reg_field::type_id::create("rx_lvl");
        rx_lvl.configure(this, 1, 5, "RO", 1, 1'h0, 1, 0, 0);
        rx_lvl.set_compare(UVM_CHECK);
        tx_lvl = uvm_reg_field::type_id::create("tx_lvl");
        tx_lvl.configure(this, 1, 4, "RO", 1, 1'h1, 1, 0, 0);
        tx_lvl.set_compare(UVM_CHECK);
        fl_err = uvm_reg_field::type_id::create("fl_err");
        fl_err.configure(this, 1, 3, "W1C", 1, 1'h0, 1, 1, 0);
        fl_err.set_compare(UVM_CHECK);
        rx_err = uvm_reg_field::type_id::create("rx_err");
        rx_err.configure(this, 1, 2, "W1C", 1, 1'h0, 1, 1, 0);
        rx_err.set_compare(UVM_CHECK);
        tx_err = uvm_reg_field::type_id::create("tx_err");
        tx_err.configure(this, 1, 1, "W1C", 1, 1'h0, 1, 1, 0);
        tx_err.set_compare(UVM_CHECK);
        done   = uvm_reg_field::type_id::create("done");
        done.configure(this, 1, 0, "W1C", 1, 1'h0, 1, 1, 0);
        done.set_compare(UVM_CHECK);
    endfunction

endclass

class qspi_irq_en_reg extends uvm_reg;

    `uvm_object_utils(qspi_irq_en_reg)

    rand uvm_reg_field rx_lvl;
    rand uvm_reg_field tx_lvl;
    rand uvm_reg_field fl_err;
    rand uvm_reg_field rx_err;
    rand uvm_reg_field tx_err;
    rand uvm_reg_field done;

    function new(string name = "qspi_irq_en_reg");
        super.new(name, 32, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();
        rx_lvl = uvm_reg_field::type_id::create("rx_lvl");
        rx_lvl.configure(this, 1, 5, "RW", 0, 1'h0, 1, 1, 0);
        tx_lvl = uvm_reg_field::type_id::create("tx_lvl");
        tx_lvl.configure(this, 1, 4, "RW", 0, 1'h0, 1, 1, 0);
        fl_err = uvm_reg_field::type_id::create("fl_err");
        fl_err.configure(this, 1, 3, "RW", 0, 1'h0, 1, 1, 0);
        rx_err = uvm_reg_field::type_id::create("rx_err");
        rx_err.configure(this, 1, 2, "RW", 0, 1'h0, 1, 1, 0);
        tx_err = uvm_reg_field::type_id::create("tx_err");
        tx_err.configure(this, 1, 1, "RW", 0, 1'h0, 1, 1, 0);
        done   = uvm_reg_field::type_id::create("done");
        done.configure(this, 1, 0, "RW", 0, 1'h0, 1, 1, 0);
    endfunction

endclass

class qspi_irq_inj_reg extends uvm_reg;

    `uvm_object_utils(qspi_irq_inj_reg)

    rand uvm_reg_field rx_lvl;
    rand uvm_reg_field tx_lvl;
    rand uvm_reg_field fl_err;
    rand uvm_reg_field rx_err;
    rand uvm_reg_field tx_err;
    rand uvm_reg_field done;

    function new(string name = "qspi_irq_inj_reg");
        super.new(name, 32, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();
        rx_lvl = uvm_reg_field::type_id::create("rx_lvl");
        rx_lvl.configure(this, 1, 5, "RW", 0, 1'h0, 1, 1, 0);
        tx_lvl = uvm_reg_field::type_id::create("tx_lvl");
        tx_lvl.configure(this, 1, 4, "RW", 0, 1'h0, 1, 1, 0);
        fl_err = uvm_reg_field::type_id::create("fl_err");
        fl_err.configure(this, 1, 3, "RW", 0, 1'h0, 1, 1, 0);
        rx_err = uvm_reg_field::type_id::create("rx_err");
        rx_err.configure(this, 1, 2, "RW", 0, 1'h0, 1, 1, 0);
        tx_err = uvm_reg_field::type_id::create("tx_err");
        tx_err.configure(this, 1, 1, "RW", 0, 1'h0, 1, 1, 0);
        done   = uvm_reg_field::type_id::create("done");
        done.configure(this, 1, 0, "RW", 0, 1'h0, 1, 1, 0);
    endfunction

endclass

class qspi_irq_sts_reg extends uvm_reg;

    `uvm_object_utils(qspi_irq_sts_reg)

    rand uvm_reg_field rx_lvl;
    rand uvm_reg_field tx_lvl;
    rand uvm_reg_field fl_err;
    rand uvm_reg_field rx_err;
    rand uvm_reg_field tx_err;
    rand uvm_reg_field done;

    function new(string name = "qspi_irq_sts_reg");
        super.new(name, 32, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();
        rx_lvl = uvm_reg_field::type_id::create("rx_lvl");
        rx_lvl.configure(this, 1, 5, "RO", 1, 1'h0, 1, 0, 0);
        rx_lvl.set_compare(UVM_CHECK);
        tx_lvl = uvm_reg_field::type_id::create("tx_lvl");
        tx_lvl.configure(this, 1, 4, "RO", 1, 1'h0, 1, 0, 0);
        tx_lvl.set_compare(UVM_CHECK);
        fl_err = uvm_reg_field::type_id::create("fl_err");
        fl_err.configure(this, 1, 3, "RO", 1, 1'h0, 1, 0, 0);
        fl_err.set_compare(UVM_CHECK);
        rx_err = uvm_reg_field::type_id::create("rx_err");
        rx_err.configure(this, 1, 2, "RO", 1, 1'h0, 1, 0, 0);
        rx_err.set_compare(UVM_CHECK);
        tx_err = uvm_reg_field::type_id::create("tx_err");
        tx_err.configure(this, 1, 1, "RO", 1, 1'h0, 1, 0, 0);
        tx_err.set_compare(UVM_CHECK);
        done   = uvm_reg_field::type_id::create("done");
        done.configure(this, 1, 0, "RO", 1, 1'h0, 1, 0, 0);
        done.set_compare(UVM_CHECK);
    endfunction

endclass

class qspi_cs_cfg_reg extends uvm_reg;

    `uvm_object_utils(qspi_cs_cfg_reg)

    rand uvm_reg_field cs_high;
    rand uvm_reg_field cs_hold;
    rand uvm_reg_field cs_setup;
    rand uvm_reg_field cs_sel;

    function new(string name = "qspi_cs_cfg_reg");
        super.new(name, 32, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();
        cs_high  = uvm_reg_field::type_id::create("cs_high");
        cs_high.configure(this, 8, 20, "RW", 0, 8'h0, 1, 1, 0);
        cs_hold  = uvm_reg_field::type_id::create("cs_hold");
        cs_hold.configure(this, 8, 12, "RW", 0, 8'h0, 1, 1, 0);
        cs_setup = uvm_reg_field::type_id::create("cs_setup");
        cs_setup.configure(this, 8, 4, "RW", 0, 8'h0, 1, 1, 0);
        cs_sel   = uvm_reg_field::type_id::create("cs_sel");
        cs_sel.configure(this, 4, 0, "RW", 0, 4'h0, 1, 1, 0);
    endfunction

endclass

class qspi_id_reg extends uvm_reg;

    `uvm_object_utils(qspi_id_reg)

    rand uvm_reg_field ip_id;
    rand uvm_reg_field ver_major;
    rand uvm_reg_field ver_minor;

    function new(string name = "qspi_id_reg");
        super.new(name, 32, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();
        ip_id     = uvm_reg_field::type_id::create("ip_id");
        ip_id.configure(this, 16, 16, "RO", 0, 16'h5153, 1, 0, 0);
        ver_major = uvm_reg_field::type_id::create("ver_major");
        ver_major.configure(this, 8, 8, "RO", 0, 8'h1, 1, 0, 0);
        ver_minor = uvm_reg_field::type_id::create("ver_minor");
        ver_minor.configure(this, 8, 0, "RO", 0, 8'h1, 1, 0, 0);
    endfunction

endclass

class qspi_io_cfg_reg extends uvm_reg;

    `uvm_object_utils(qspi_io_cfg_reg)

    rand uvm_reg_field sclk_wait;
    rand uvm_reg_field rx_delay;

    function new(string name = "qspi_io_cfg_reg");
        super.new(name, 32, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();
        sclk_wait = uvm_reg_field::type_id::create("sclk_wait");
        sclk_wait.configure(this, 1, 8, "RW", 0, 1'h0, 1, 1, 0);
        rx_delay  = uvm_reg_field::type_id::create("rx_delay");
        rx_delay.configure(this, 4, 0, "RW", 0, 4'h0, 1, 1, 0);
    endfunction

endclass

class qspi_fifo_thr_reg extends uvm_reg;

    `uvm_object_utils(qspi_fifo_thr_reg)

    rand uvm_reg_field rx_thr;
    rand uvm_reg_field tx_thr;

    function new(string name = "qspi_fifo_thr_reg");
        super.new(name, 32, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();
        rx_thr = uvm_reg_field::type_id::create("rx_thr");
        rx_thr.configure(this, 16, 16, "RW", 0, 16'h0, 1, 1, 0);
        tx_thr = uvm_reg_field::type_id::create("tx_thr");
        tx_thr.configure(this, 16, 0, "RW", 0, 16'h0, 1, 1, 0);
    endfunction

endclass

class qspi_fifo_lvl_reg extends uvm_reg;

    `uvm_object_utils(qspi_fifo_lvl_reg)

    rand uvm_reg_field rx_lvl;
    rand uvm_reg_field tx_lvl;

    function new(string name = "qspi_fifo_lvl_reg");
        super.new(name, 32, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();
        rx_lvl = uvm_reg_field::type_id::create("rx_lvl");
        rx_lvl.configure(this, 16, 16, "RO", 1, 16'h0, 1, 0, 0);
        rx_lvl.set_compare(UVM_CHECK);
        tx_lvl = uvm_reg_field::type_id::create("tx_lvl");
        tx_lvl.configure(this, 16, 0, "RO", 1, 16'h0, 1, 0, 0);
        tx_lvl.set_compare(UVM_CHECK);
    endfunction

endclass

class qspi_dma_reg extends uvm_reg;

    `uvm_object_utils(qspi_dma_reg)

    rand uvm_reg_field rx_en;
    rand uvm_reg_field tx_en;

    function new(string name = "qspi_dma_reg");
        super.new(name, 32, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();
        rx_en = uvm_reg_field::type_id::create("rx_en");
        rx_en.configure(this, 1, 1, "RW", 0, 1'h0, 1, 1, 0);
        tx_en = uvm_reg_field::type_id::create("tx_en");
        tx_en.configure(this, 1, 0, "RW", 0, 1'h0, 1, 1, 0);
    endfunction

endclass
