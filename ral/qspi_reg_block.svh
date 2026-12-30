class qspi_reg_block extends uvm_reg_block;

    `uvm_object_utils(qspi_reg_block)

    rand qspi_ctrl_reg      qspi_ctrl;
    rand qspi_clkdiv_reg    qspi_clkdiv;
    rand qspi_frame_reg     qspi_frame;
    rand qspi_xip_cfg_reg   qspi_xip_cfg;
    rand qspi_xip_mode_reg  qspi_xip_mode;
    rand qspi_cmd_reg       qspi_cmd;
    rand qspi_addr_reg      qspi_addr;
    rand qspi_len_reg       qspi_len;
    rand qspi_sts_reg       qspi_sts;
    rand qspi_irq_raw_reg   qspi_irq_raw;
    rand qspi_irq_en_reg    qspi_irq_en;
    rand qspi_irq_inj_reg   qspi_irq_inj;
    rand qspi_irq_sts_reg   qspi_irq_sts;
    rand qspi_cs_cfg_reg    qspi_cs_cfg;
    rand qspi_id_reg        qspi_id;
    rand qspi_io_cfg_reg    qspi_io_cfg;
    rand qspi_fifo_thr_reg  qspi_fifo_thr;
    rand qspi_fifo_lvl_reg  qspi_fifo_lvl;
    rand qspi_dma_reg       qspi_dma;

    function new(string name = "qspi_reg_block");
        super.new(name, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();
        default_map = create_map("default_map", 'h0, 4, UVM_LITTLE_ENDIAN);

        qspi_ctrl = qspi_ctrl_reg::type_id::create("qspi_ctrl");
        qspi_ctrl.configure(this);
        qspi_ctrl.build();
        default_map.add_reg(qspi_ctrl, 'h00, "RW");

        qspi_clkdiv = qspi_clkdiv_reg::type_id::create("qspi_clkdiv");
        qspi_clkdiv.configure(this);
        qspi_clkdiv.build();
        default_map.add_reg(qspi_clkdiv, 'h04, "RW");

        qspi_frame = qspi_frame_reg::type_id::create("qspi_frame");
        qspi_frame.configure(this);
        qspi_frame.build();
        default_map.add_reg(qspi_frame, 'h08, "RW");

        qspi_xip_cfg = qspi_xip_cfg_reg::type_id::create("qspi_xip_cfg");
        qspi_xip_cfg.configure(this);
        qspi_xip_cfg.build();
        default_map.add_reg(qspi_xip_cfg, 'h0C, "RW");

        qspi_xip_mode = qspi_xip_mode_reg::type_id::create("qspi_xip_mode");
        qspi_xip_mode.configure(this);
        qspi_xip_mode.build();
        default_map.add_reg(qspi_xip_mode, 'h10, "RW");

        qspi_cmd = qspi_cmd_reg::type_id::create("qspi_cmd");
        qspi_cmd.configure(this);
        qspi_cmd.build();
        default_map.add_reg(qspi_cmd, 'h14, "RW");

        qspi_addr = qspi_addr_reg::type_id::create("qspi_addr");
        qspi_addr.configure(this);
        qspi_addr.build();
        default_map.add_reg(qspi_addr, 'h18, "RW");

        qspi_len = qspi_len_reg::type_id::create("qspi_len");
        qspi_len.configure(this);
        qspi_len.build();
        default_map.add_reg(qspi_len, 'h1C, "RW");

        qspi_sts = qspi_sts_reg::type_id::create("qspi_sts");
        qspi_sts.configure(this);
        qspi_sts.build();
        default_map.add_reg(qspi_sts, 'h20, "RO");

        qspi_irq_raw = qspi_irq_raw_reg::type_id::create("qspi_irq_raw");
        qspi_irq_raw.configure(this);
        qspi_irq_raw.build();
        default_map.add_reg(qspi_irq_raw, 'h24, "RW");

        qspi_irq_en = qspi_irq_en_reg::type_id::create("qspi_irq_en");
        qspi_irq_en.configure(this);
        qspi_irq_en.build();
        default_map.add_reg(qspi_irq_en, 'h28, "RW");

        qspi_irq_inj = qspi_irq_inj_reg::type_id::create("qspi_irq_inj");
        qspi_irq_inj.configure(this);
        qspi_irq_inj.build();
        default_map.add_reg(qspi_irq_inj, 'h2C, "RW");

        qspi_irq_sts = qspi_irq_sts_reg::type_id::create("qspi_irq_sts");
        qspi_irq_sts.configure(this);
        qspi_irq_sts.build();
        default_map.add_reg(qspi_irq_sts, 'h30, "RO");

        qspi_cs_cfg = qspi_cs_cfg_reg::type_id::create("qspi_cs_cfg");
        qspi_cs_cfg.configure(this);
        qspi_cs_cfg.build();
        default_map.add_reg(qspi_cs_cfg, 'h34, "RW");

        qspi_id = qspi_id_reg::type_id::create("qspi_id");
        qspi_id.configure(this);
        qspi_id.build();
        default_map.add_reg(qspi_id, 'h38, "RO");

        qspi_io_cfg = qspi_io_cfg_reg::type_id::create("qspi_io_cfg");
        qspi_io_cfg.configure(this);
        qspi_io_cfg.build();
        default_map.add_reg(qspi_io_cfg, 'h60, "RW");

        qspi_fifo_thr = qspi_fifo_thr_reg::type_id::create("qspi_fifo_thr");
        qspi_fifo_thr.configure(this);
        qspi_fifo_thr.build();
        default_map.add_reg(qspi_fifo_thr, 'h64, "RW");

        qspi_fifo_lvl = qspi_fifo_lvl_reg::type_id::create("qspi_fifo_lvl");
        qspi_fifo_lvl.configure(this);
        qspi_fifo_lvl.build();
        default_map.add_reg(qspi_fifo_lvl, 'h68, "RO");

        qspi_dma = qspi_dma_reg::type_id::create("qspi_dma");
        qspi_dma.configure(this);
        qspi_dma.build();
        default_map.add_reg(qspi_dma, 'h6C, "RW");

        lock_model();
    endfunction

endclass
