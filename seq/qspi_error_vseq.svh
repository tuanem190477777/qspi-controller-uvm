// Illegal APB accesses, FIFO errors, refused commands.
class qspi_error_vseq extends qspi_base_vseq;

    `uvm_object_utils(qspi_error_vseq)

    function new(string name = "qspi_error_vseq");
        super.new(name);
    endfunction

    virtual task body();
        init();
        use_device(GENERIC_DEVICE);
        apb_errors();
        fifo_limits();
        for (int m = 0; m < 4; m++) begin
            tx_underflow(m);
            rx_overflow(m);
        end
        illegal_commands();
        not_ready();
        change_while_busy();
    endtask

    // The scoreboard checks PSLVERR of every access.
    task apb_errors();
        bit [31:0] v;
        bit [15:0] bad_addr [6] = '{16'h0002, 16'h0009, 16'h1001, 16'h100C, 16'h2000, 16'hFFFC};
        foreach (bad_addr[i]) begin
            bus_write(bad_addr[i], $urandom());
            bus_read(bad_addr[i], v);
        end
        for (int s = 0; s < 15; s++) begin
            bus_write(A_CLKDIV, $urandom(), s);
            bus_write(A_TX_FIFO, $urandom(), s);
        end
        read_reg(regs.qspi_clkdiv, v);          // unchanged
        bus_read(A_TX_FIFO, v);
        bus_write(A_RX_FIFO, 0);
        bus_write(A_TGT_HEAD, 0);               // needs the target role
        bus_read(A_TGT_HEAD, v);
        bus_read(A_RX_FIFO, v);                 // empty
    endtask

    task fifo_limits();
        qspi_cmd_item c = new_command(0, 0, 0);
        word_q        rx, none;
        bit [31:0]    v;
        bit [3:0]     result;
        for (int i = 0; i < FIFO_DEPTH + 2; i++) begin
            bus_write(A_TX_FIFO, $urandom());   // the last two are refused
            #250ns;
            read_reg(regs.qspi_fifo_lvl, v);
            read_reg(regs.qspi_sts, v);
        end
        c.no_opcode = 1;
        c.duplex    = 1;
        c.count     = 4 * FIFO_DEPTH;
        run_command(c, none, rx, result);
        expect_result("full FIFO, duplex", result, R_DONE);
        bus_read(A_RX_FIFO, v);                 // empty again
    endtask

    task tx_underflow(bit [1:0] mode);
        qspi_cmd_item c;
        word_q        rx;
        bit [3:0]     result;
        for (int words = 0; words < 3; words++)
            for (int kind = 0; kind < 4; kind++) begin
                c = new_command(mode, 0, $urandom_range(2));
                c.count     = 13;
                c.opcode    = $urandom();
                c.no_opcode = kind inside {1, 2};
                c.duplex    = kind == 2;
                c.format    = (kind == 3) ? 3 : 0;
                run_command(c, random_words(words), rx, result);
                expect_result("TX underflow", result, R_TX_ERR);
            end
    endtask

    task rx_overflow(bit [1:0] mode);
        qspi_cmd_item c;
        word_q        rx, none;
        bit [31:0]    v;
        bit [3:0]     result;
        for (int kind = 0; kind < 3; kind++) begin
            c = new_command(mode, 0, $urandom_range(1));
            c.rd          = 1;
            c.count       = (kind == 1) ? FIFO_DEPTH + 2 : 4 * FIFO_DEPTH + 1 + $urandom_range(20);
            c.no_opcode   = kind == 1;
            c.word_len_m1 = (kind == 1) ? 11 : 7;
            c.format      = (kind == 2) ? 3 : 0;
            configure(c);
            write_start(c);
            wait_end(result);
            expect_result("RX overflow", result, R_RX_ERR);
            read_reg(regs.qspi_sts, v);         // rx_full
            rx.delete();
            read_rx_fifo(rx);
            if (rx.size() != FIFO_DEPTH)
                `uvm_error("VSEQ", $sformatf("%0d words after an overflow", rx.size()))
        end
        // The next command works.
        c.count = 8;
        run_command(c, none, rx, result);
        expect_result("after RX overflow", result, R_DONE);
    endtask

    task illegal_commands();
        qspi_cmd_item c;
        word_q        rx, none;
        bit [3:0]     result;
        for (int kind = 0; kind < 14; kind++) begin
            c = new_command($urandom_range(3), 0, 0);
            c.rd    = 1;
            c.count = 4;
            case (kind)
                0:  c.format = 6;
                1:  c.format = 7;
                2:  c.addr_bytes = 3;
                3:  c.word_len_m1 = 2;
                4:  c.word_len_m1 = 32;
                5:  begin c.word_len_m1 = 15; c.format = 4; end
                6:  c.cs_sel = 1;
                7:  begin c.no_opcode = 1; c.count = 0; end
                8:  begin c.no_opcode = 1; c.format = 1; end
                9:  begin c.no_opcode = 1; c.addr_bytes = 1; end
                10: begin c.no_opcode = 1; c.dummy = 1; end
                11: c.duplex = 1;
                12: c.word_len_m1 = 0;
                13: c.cs_sel = 15;
            endcase
            run_command(c, none, rx, result);
            expect_result($sformatf("illegal command %0d", kind), result, R_FL_ERR);
        end
        c = new_command(0, 0, 0);
        c.rd    = 1;
        c.count = 4;
        run_command(c, none, rx, result);
        expect_result("after illegal commands", result, R_DONE);
    endtask

    // Start while disabled and in the target role
    task not_ready();
        qspi_cmd_item c = new_command(0, 0, 0);
        bit [31:0]    v;
        bit [3:0]     result;
        c.count = 0;
        configure(c);
        for (int kind = 0; kind < 2; kind++) begin
            write_reg(regs.qspi_ctrl, (kind == 0) ? 32'h0 : 32'h3);
            write_start(c);
            wait_end(result);
            expect_result("start while not ready", result, R_FL_ERR);
        end
        read_reg(regs.qspi_ctrl, v);
        write_reg(regs.qspi_ctrl, 32'h1);
    endtask

    // A running command keeps its settings. A second start and a role change are refused.
    task change_while_busy();
        qspi_cmd_item c;
        word_q        rx;
        bit [31:0]    v;
        bit [3:0]     result;
        for (int kind = 0; kind < 3; kind++) begin
            c = new_command(2'b00, 0, 4);
            c.opcode     = 8'h5A;
            c.addr       = 32'h00C3_A55A;
            c.addr_bytes = 1;
            c.count      = 16;
            c.rd         = kind == 1;
            configure(c);
            if (!c.rd)
                repeat (4)
                    bus_write(A_TX_FIFO, $urandom());
            write_start(c);
            read_reg(regs.qspi_sts, v);
            if (!v[0])
                `uvm_error("VSEQ", "busy is 0 after start")
            case (kind)
                0: begin
                    write_reg(regs.qspi_ctrl,   32'h1D);
                    write_reg(regs.qspi_clkdiv, 32'h0);
                    write_reg(regs.qspi_frame,  32'h1F);
                    write_reg(regs.qspi_cs_cfg, 32'h0FFF_FFF0);
                    write_reg(regs.qspi_addr,   32'hFFFF_FFFF);
                    write_reg(regs.qspi_len,    32'h1);
                end
                1: write_start(c);
                2: begin
                    write_reg(regs.qspi_ctrl, 32'h3);
                    read_reg(regs.qspi_ctrl, v);
                    if (v[1])
                        `uvm_error("VSEQ", "the role changed while the IP was busy")
                end
            endcase
            // The second start already raised the interrupt, so wait for busy only.
            do read_reg(regs.qspi_sts, v);
            while (v[0]);
            wait_end(result);
            expect_result("change while busy", result, (kind == 0) ? R_DONE : R_DONE | R_FL_ERR);
            read_rx_fifo(rx);
            configure(c);
        end
    endtask

endclass
