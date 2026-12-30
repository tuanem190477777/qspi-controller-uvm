typedef bit [31:0] word_q[$];
typedef bit [7:0]  byte_q[$];

// Driver level tasks: they do what the software driver of the IP would do.
class qspi_base_vseq extends uvm_sequence #(uvm_sequence_item);

    `uvm_object_utils(qspi_base_vseq)
    `uvm_declare_p_sequencer(qspi_vsequencer)

    localparam bit [3:0] R_DONE   = 4'b0001;
    localparam bit [3:0] R_TX_ERR = 4'b0010;
    localparam bit [3:0] R_RX_ERR = 4'b0100;
    localparam bit [3:0] R_FL_ERR = 4'b1000;

    qspi_reg_block regs;
    qspi_cmd_item  last;        // for messages

    function new(string name = "qspi_base_vseq");
        super.new(name);
    endfunction

    // ------------------------------------------------------- register access

    task init();
        regs = p_sequencer.regs;
        wait (p_sequencer.irq_vif.rst_n === 1'b1);
        @(p_sequencer.irq_vif.mon_cb);
        write_reg(regs.qspi_irq_en, 32'h0F);
    endtask

    task write_reg(uvm_reg r, bit [31:0] value);
        uvm_status_e status;
        r.write(status, value, .parent(this));
        if (status != UVM_IS_OK)
            `uvm_error("VSEQ", {"write failed: ", r.get_name()})
    endtask

    task read_reg(uvm_reg r, output bit [31:0] value);
        uvm_status_e   status;
        uvm_reg_data_t data;
        r.read(status, data, .parent(this));
        value = data[31:0];
        if (status != UVM_IS_OK)
            `uvm_error("VSEQ", {"read failed: ", r.get_name()})
    endtask

    // Saves the write when the register already has the value.
    task update_reg(uvm_reg r, bit [31:0] value);
        if (r.get_mirrored_value() != value)
            write_reg(r, value);
    endtask

    task bus_write(bit [15:0] addr, bit [31:0] data, bit [3:0] strb = 4'hF);
        apb_access_seq s = apb_access_seq::type_id::create("s");
        s.addr  = addr;
        s.write = 1;
        s.data  = data;
        s.strb  = strb;
        s.start(p_sequencer.apb_sqr);
    endtask

    task bus_read(bit [15:0] addr, output bit [31:0] data);
        apb_access_seq s = apb_access_seq::type_id::create("s");
        s.addr  = addr;
        s.write = 0;
        s.start(p_sequencer.apb_sqr);
        data = s.data;
    endtask

    // ------------------------------------------------------------- commands

    task configure(qspi_cmd_item c);
        bit [31:0] v;
        regs.qspi_ctrl.en.set(1);
        regs.qspi_ctrl.role.set(0);
        regs.qspi_ctrl.cpol.set(c.cpol);
        regs.qspi_ctrl.cpha.set(c.cpha);
        regs.qspi_ctrl.lsb_first.set(c.lsb_first);
        v = regs.qspi_ctrl.get();
        update_reg(regs.qspi_ctrl, v);
        update_reg(regs.qspi_clkdiv, c.divisor);
        update_reg(regs.qspi_frame, c.word_len_m1);
        update_reg(regs.qspi_cs_cfg, {4'h0, c.cs_high, c.cs_hold, c.cs_setup, c.cs_sel});
        update_reg(regs.qspi_io_cfg, {23'h0, c.sclk_wait, 4'h0, c.rx_delay});
        update_reg(regs.qspi_addr, c.addr);
        update_reg(regs.qspi_len, c.count);
        p_sequencer.flash_cfg.cpol      = c.cpol;
        p_sequencer.flash_cfg.cpha      = c.cpha;
        p_sequencer.flash_cfg.lsb_first = c.lsb_first;
        p_sequencer.spi_vif.cpol        = c.cpol;
        p_sequencer.spi_vif.cpha        = c.cpha;
    endtask

    task write_start(qspi_cmd_item c);
        last = c;
        regs.qspi_cmd.start.set(1);
        regs.qspi_cmd.duplex.set(c.duplex);
        regs.qspi_cmd.no_opcode.set(c.no_opcode);
        regs.qspi_cmd.rd.set(c.rd);
        regs.qspi_cmd.dummy_cyc.set(c.dummy);
        regs.qspi_cmd.addr_bytes.set(c.addr_bytes);
        regs.qspi_cmd.format.set(c.format);
        regs.qspi_cmd.opcode.set(c.opcode);
        write_reg(regs.qspi_cmd, regs.qspi_cmd.get());
    endtask

    task stuck(string what);
        bit [31:0] sts, raw, level;
        read_reg(regs.qspi_sts, sts);
        read_reg(regs.qspi_irq_raw, raw);
        read_reg(regs.qspi_fifo_lvl, level);
        `uvm_fatal("VSEQ", $sformatf("%s: sts=%08h irq_raw=%08h fifo_lvl=%08h: %s", what, sts, raw,
                                     level, last.convert2string()))
    endtask

    // Waits for the interrupt and for busy = 0, then reads and clears the flags.
    task wait_end(output bit [3:0] result);
        bit [31:0]   v;
        int unsigned n = 0;
        while (p_sequencer.irq_vif.mon_cb.irq !== 1'b1) begin
            @(p_sequencer.irq_vif.mon_cb);
            if (++n > 400_000)
                stuck("no interrupt");
        end
        n = 0;
        do begin
            read_reg(regs.qspi_sts, v);
            if (++n > 100_000)
                stuck("busy does not clear");
        end while (v[0]);
        #250ns;
        read_reg(regs.qspi_irq_raw, v);
        result = v[3:0];
        write_reg(regs.qspi_irq_raw, {28'h0, result});
    endtask

    // The level is valid 8 APB clocks after the last FIFO access.
    task read_level(output bit [31:0] level);
        repeat (8)
            @(p_sequencer.irq_vif.mon_cb);
        read_reg(regs.qspi_fifo_lvl, level);
    endtask

    task push_tx(bit [31:0] data);
        apb_access_seq s = apb_access_seq::type_id::create("s");
        s.addr  = A_TX_FIFO;
        s.write = 1;
        s.data  = data;
        s.start(p_sequencer.apb_sqr);
        if (s.slverr)
            `uvm_error("VSEQ", "TX FIFO write refused although there is room")
    endtask

    task pop_rx(int unsigned n, ref word_q rx);
        apb_access_seq s = apb_access_seq::type_id::create("s");
        s.addr = A_RX_FIFO;
        repeat (n) begin
            s.start(p_sequencer.apb_sqr);
            if (s.slverr)
                `uvm_error("VSEQ", "RX FIFO read refused although it holds data")
            rx.push_back(s.data);
        end
    endtask

    task read_rx_fifo(ref word_q rx);
        bit [31:0] level;
        read_level(level);
        pop_rx(level[31:16], rx);
    endtask

    // Runs one command. Words that do not fit in the FIFO are moved while it runs.
    task run_command(qspi_cmd_item c, word_q tx, output word_q rx, output bit [3:0] result);
        bit [31:0]   level;
        int unsigned sent = 0;
        int unsigned rx_words = c.receives_data() ? c.fifo_words() : 0;
        rx.delete();
        configure(c);
        while (sent < tx.size() && sent < FIFO_DEPTH)
            push_tx(tx[sent++]);
        write_start(c);
        if (c.sclk_wait)
            while (sent < tx.size() || rx.size() < rx_words) begin
                read_level(level);
                for (int i = level[15:0]; i < FIFO_DEPTH && sent < tx.size(); i++)
                    push_tx(tx[sent++]);
                pop_rx(level[31:16], rx);
            end
        wait_end(result);
        read_rx_fifo(rx);
    endtask

    function word_q random_words(int unsigned n);
        random_words.delete();
        repeat (n)
            random_words.push_back($urandom());
    endfunction

    function void expect_result(string what, bit [3:0] act, bit [3:0] exp);
        if (act !== exp)
            `uvm_error("VSEQ", $sformatf("%s: flags %04b, expected %04b", what, act, exp))
    endfunction

    function qspi_cmd_item new_command(bit [1:0] mode = 0, bit lsb = 0, int unsigned div = 0);
        qspi_cmd_item c = qspi_cmd_item::type_id::create("c");
        c.cpol        = mode[1];
        c.cpha        = mode[0];
        c.lsb_first   = lsb;
        c.divisor     = div;
        c.word_len_m1 = 7;
        c.cs_setup    = $urandom_range(4);
        c.cs_hold     = $urandom_range(4);
        c.cs_high     = $urandom_range(4);
        return c;
    endfunction

    task use_device(spi_device_e device);
        p_sequencer.flash_cfg.device = device;
    endtask

endclass
