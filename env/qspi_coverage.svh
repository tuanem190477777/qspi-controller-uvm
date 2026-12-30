`uvm_analysis_imp_decl(_cov_apb)
`uvm_analysis_imp_decl(_cov_cmd)

class qspi_coverage extends uvm_component;

    `uvm_component_utils(qspi_coverage)

    uvm_analysis_imp_cov_apb #(apb_item, qspi_coverage)      apb_imp;
    uvm_analysis_imp_cov_cmd #(qspi_cmd_item, qspi_coverage) cmd_imp;

    protected qspi_cmd_item cmd;
    protected apb_item      apb;

    // Accepted commands
    covergroup cg_command;
        cp_format: coverpoint cmd.format {
            bins f111 = {0};
            bins f112 = {1};
            bins f122 = {2};
            bins f114 = {3};
            bins f144 = {4};
            bins qpi  = {5};
        }
        cp_mode:  coverpoint {cmd.cpol, cmd.cpha};
        cp_order: coverpoint cmd.lsb_first;
        cp_dir:   coverpoint {cmd.count != 0, cmd.receives_data(), cmd.sends_data()} {
            bins none  = {3'b000};
            bins write = {3'b101};
            bins read  = {3'b110};
            bins both  = {3'b111};
        }
        cp_addr:  coverpoint cmd.addr_bytes {
            bins none    = {0};
            bins three   = {1};
            bins four    = {2};
        }
        cp_dummy: coverpoint cmd.dummy {
            bins none  = {0};
            bins low   = {[1:8]};
            bins high  = {[9:255]};
        }
        cp_div: coverpoint cmd.divisor {
            bins d0   = {0};
            bins d1   = {1};
            bins d2_4 = {[2:4]};
            bins more = {[5:65535]};
        }
        cp_count: coverpoint cmd.count {
            bins none      = {0};
            bins partial   = {[1:3]};
            bins word      = {4};
            bins some      = {[5:63]};
            bins fifo      = {64};
            bins over_fifo = {[65:65535]};
        }
        cp_plain:  coverpoint cmd.no_opcode;
        cp_wait:   coverpoint cmd.sclk_wait;
        cp_delay:  coverpoint cmd.rx_delay {
            bins none = {0};
            bins low  = {[1:3]};
            bins high = {[4:15]};
        }
        cp_result: coverpoint {cmd.done, cmd.tx_err, cmd.rx_err} {
            bins done   = {3'b100};
            bins tx_err = {3'b010};
            bins rx_err = {3'b001};
        }
        x_format_mode: cross cp_format, cp_mode;
        x_format_dir:  cross cp_format, cp_dir {
            ignore_bins duplex = binsof(cp_dir.both) && !binsof(cp_format.f111);
        }
        x_format_order: cross cp_format, cp_order;
        x_format_addr:  cross cp_format, cp_addr;
    endgroup

    // Word mode and data-only commands
    covergroup cg_word;
        cp_len: coverpoint cmd.unit_bits() {
            bins w4       = {4};
            bins w5_7     = {[5:7]};
            bins w9_15    = {[9:15]};
            bins w16      = {16};
            bins w17_31   = {[17:31]};
            bins w32      = {32};
        }
        cp_order: coverpoint cmd.lsb_first;
        cp_mode:  coverpoint {cmd.cpol, cmd.cpha};
        cp_kind:  coverpoint {cmd.no_opcode, cmd.duplex, cmd.rd} {
            bins cmd_write  = {3'b000};
            bins cmd_read   = {3'b001};
            bins data_write = {3'b100};
            bins data_read  = {3'b101};
            bins duplex     = {3'b110, 3'b111};
        }
        x_len_order: cross cp_len, cp_order;
        x_kind_mode: cross cp_kind, cp_mode;
    endgroup

    covergroup cg_reject;
        cp_reason: coverpoint reject_reason() {
            bins not_ready     = {0};       // busy, disabled or target role
            bins bad_format    = {1};
            bins bad_addr      = {2};
            bins bad_word      = {3};
            bins word_lanes    = {4};
            bins bad_cs        = {5};
            bins bad_plain     = {6};
            bins bad_duplex    = {7};
        }
    endgroup

    covergroup cg_cs_timing;
        cp_setup: coverpoint cmd.cs_setup { bins zero = {0}; bins low = {[1:15]}; bins high = {[16:255]}; }
        cp_hold:  coverpoint cmd.cs_hold  { bins zero = {0}; bins low = {[1:15]}; bins high = {[16:255]}; }
        cp_high:  coverpoint cmd.cs_high  { bins zero = {0}; bins low = {[1:15]}; bins high = {[16:255]}; }
        cp_cpha:  coverpoint cmd.cpha;
        x_hold_cpha: cross cp_hold, cp_cpha;
    endgroup

    covergroup cg_apb;
        cp_target: coverpoint apb.addr {
            bins csr[]   = {A_CTRL, A_CLKDIV, A_FRAME, A_XIP_CFG, A_XIP_MODE, A_CMD, A_ADDR, A_LEN,
                            A_STS, A_IRQ_RAW, A_IRQ_EN, A_IRQ_INJ, A_IRQ_STS, A_CS_CFG, A_ID,
                            A_IO_CFG, A_FIFO_THR, A_FIFO_LVL, A_DMA};
            bins tx_fifo = {A_TX_FIFO};
            bins rx_fifo = {A_RX_FIFO};
        }
        cp_write: coverpoint apb.write;
        cp_error: coverpoint {apb.slverr, apb.write} iff (apb.addr inside {A_TX_FIFO, A_RX_FIFO} ||
                                                          apb.slverr);
        x_target_write: cross cp_target, cp_write;
        cp_fifo_error: coverpoint {apb.addr == A_TX_FIFO, apb.strb == 4'hF}
                       iff (apb.slverr && ((apb.addr == A_TX_FIFO && apb.write) ||
                                           (apb.addr == A_RX_FIFO && !apb.write))) {
            bins tx_full    = {2'b11};
            bins tx_partial = {2'b10};
            bins rx_empty   = {2'b00};
        }
        cp_bad_access: coverpoint {apb.addr[1:0] != 0, apb.addr > A_TGT_HEAD, apb.strb != 4'hF}
                       iff (apb.slverr && apb.write) {
            bins misaligned = {3'b100};
            bins no_window  = {3'b010};
            bins partial    = {3'b001};
        }
    endgroup

    covergroup cg_flags;
        cp_done:   coverpoint apb.data[0];
        cp_tx_err: coverpoint apb.data[1];
        cp_rx_err: coverpoint apb.data[2];
        cp_fl_err: coverpoint apb.data[3];
        cp_tx_lvl: coverpoint apb.data[4];
        cp_rx_lvl: coverpoint apb.data[5];
    endgroup

    function new(string name, uvm_component parent);
        super.new(name, parent);
        apb_imp      = new("apb_imp", this);
        cmd_imp      = new("cmd_imp", this);
        cg_command   = new();
        cg_word      = new();
        cg_reject    = new();
        cg_cs_timing = new();
        cg_apb       = new();
        cg_flags     = new();
    endfunction

    function int unsigned reject_reason();
        if (!cmd.is_illegal(NUM_CS))            return 0;
        if (cmd.format > 5)                     return 1;
        if (cmd.addr_bytes == 3)                return 2;
        if (!(cmd.word_len_m1 inside {[3:31]})) return 3;
        if (cmd.word_mode() && cmd.format != 0) return 4;
        if (cmd.cs_sel >= NUM_CS)               return 5;
        return cmd.no_opcode ? 6 : 7;
    endfunction

    virtual function void write_cov_apb(apb_item t);
        apb = t;
        cg_apb.sample();
        if (!t.write && !t.slverr && t.addr == A_IRQ_RAW)
            cg_flags.sample();
    endfunction

    virtual function void write_cov_cmd(qspi_cmd_item t);
        cmd = t;
        if (t.fl_err) begin
            cg_reject.sample();
            return;
        end
        cg_command.sample();
        cg_cs_timing.sample();
        if (t.word_mode())
            cg_word.sample();
    endfunction

    function real total();
        return (cg_command.get_inst_coverage() + cg_word.get_inst_coverage() +
                cg_reject.get_inst_coverage() + cg_cs_timing.get_inst_coverage() +
                cg_apb.get_inst_coverage() + cg_flags.get_inst_coverage()) / 6.0;
    endfunction

    virtual function void report_phase(uvm_phase phase);
        super.report_phase(phase);
        `uvm_info("COV", $sformatf({"functional coverage %0.1f%%: command %0.1f, word %0.1f, ",
                                    "reject %0.1f, cs timing %0.1f, apb %0.1f, flags %0.1f"}, total(),
                                   cg_command.get_inst_coverage(), cg_word.get_inst_coverage(),
                                   cg_reject.get_inst_coverage(), cg_cs_timing.get_inst_coverage(),
                                   cg_apb.get_inst_coverage(), cg_flags.get_inst_coverage()),
                  UVM_LOW)
    endfunction

endclass
