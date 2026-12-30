// Short check: identification, one page, read back.
class qspi_smoke_vseq extends qspi_flash_base_vseq;

    `uvm_object_utils(qspi_smoke_vseq)

    function new(string name = "qspi_smoke_vseq");
        super.new(name);
    endfunction

    virtual task body();
        byte_q        none, id, data, back;
        qspi_cmd_item c;
        init();
        use_device(FLASH_MODEL);
        div = 1;
        c = flash_command(8'h9F);
        c.rd    = 1;
        c.count = 3;
        run_flash(c, none, id);
        compare_bytes("JEDEC ID", id, '{8'hC2, 8'h20, 8'h18});
        check_program_read(0, 0, 0, 16);

        // Data that is known before the test, read with the plain read opcode
        for (int i = 0; i < 8; i++) begin
            data.push_back(8'h10 + i);
            p_sequencer.flash.poke(32'h0012_3400 + i, 8'h10 + i);
        end
        c = flash_command(8'h03);
        c.rd         = 1;
        c.addr       = 32'h0012_3400;
        c.addr_bytes = 1;
        c.count      = 8;
        run_flash(c, none, back);
        compare_bytes("plain read", back, data);
    endtask

endclass

// Every lane format in every SPI mode, with three and four address bytes.
class qspi_flash_vseq extends qspi_flash_base_vseq;

    `uvm_object_utils(qspi_flash_vseq)

    function new(string name = "qspi_flash_vseq");
        super.new(name);
    endfunction

    virtual task body();
        init();
        use_device(FLASH_MODEL);
        for (int m = 0; m < 4; m++)
            for (int f = 0; f < 5; f++) begin
                mode = m;
                lsb  = $urandom_range(3) == 0;
                div  = $urandom_range(3);
                check_program_read(f, $urandom_range(4), 0, $urandom_range(80, 1));
                if (f inside {0, 3, 4})
                    check_program_read(f, f, 1, $urandom_range(80, 1));
                else
                    read_only(f);
            end
        lsb = 0;
        check_page_wrap();
        check_write_protect();
        check_program_read(4, 4, 0, 256);
        check_qpi();
    endtask

    // Four-byte read for the formats that have no four-byte program opcode
    task read_only(int unsigned format);
        byte_q     data, back;
        bit [31:0] addr = $urandom();
        data = random_bytes($urandom_range(40, 1));
        foreach (data[i])
            p_sequencer.flash.poke(addr + i, data[i]);
        read_data(format, addr, 1, data.size(), back);
        compare_bytes("four-byte read", back, data);
    endtask

    // The address of a program command wraps at the end of the page.
    task check_page_wrap();
        byte_q data, back, exp;
        erase_sector(32'h0005_0000, 0);
        data = random_bytes(32);
        program_page(0, 32'h0005_00F0, 0, data);
        read_data(0, 32'h0005_0000, 0, 16, back);
        exp = data[16:31];
        compare_bytes("page wrap", back, exp);
        read_data(0, 32'h0005_00F0, 0, 16, back);
        exp = data[0:15];
        compare_bytes("page end", back, exp);
    endtask

    // Without write enable the flash keeps its data, and the controller still reports done.
    task check_write_protect();
        byte_q        none, data, zero, back;
        qspi_cmd_item c;
        data = random_bytes(4);
        erase_sector(32'h0006_0000, 0);
        program_page(0, 32'h0006_0000, 0, data);
        c = program_command(0, 0);
        c.addr  = 32'h0006_0000;
        c.count = 4;
        zero    = '{0, 0, 0, 0};
        run_flash(c, zero, none);
        read_data(0, 32'h0006_0000, 0, 4, back);
        compare_bytes("write protect", back, data);
    endtask

    task check_qpi();
        for (int m = 0; m < 4; m++) begin
            mode = m;
            div  = $urandom_range(2);
            send_opcode(8'h35);
            qpi = 1;
            check_program_read(5, 5, 0, $urandom_range(80, 1));
            check_program_read(5, 5, 1, $urandom_range(80, 1));
            send_opcode(8'hF5);
            qpi = 0;
            check_program_read(0, 4, 0, 8);
        end
    endtask

endclass

// Board delay on the read data, compensated with rx_delay.
class qspi_delay_vseq extends qspi_flash_base_vseq;

    `uvm_object_utils(qspi_delay_vseq)

    function new(string name = "qspi_delay_vseq");
        super.new(name);
    endfunction

    virtual task body();
        realtime half, total;
        init();
        use_device(FLASH_MODEL);
        for (int d = 0; d < 16; d++)
            for (int edge_case = 0; edge_case < 3; edge_case++) begin
                mode     = $urandom_range(3);
                div      = $urandom_range(3);
                rx_delay = d;
                half     = (div + 1) * T_SERIAL;
                // The data is valid from (delay - half) to (delay + half) after the shift edge.
                case (edge_case)
                    0:       total = d * T_SERIAL - half + 1.5ns;
                    1:       total = d * T_SERIAL;
                    default: total = d * T_SERIAL + half - 1.5ns;
                endcase
                total -= p_sequencer.flash_cfg.t_out;
                p_sequencer.spi_vif.round_trip = (total > 0) ? total : 0;
                read_known($urandom_range(4));
            end
        rx_delay = 0;
        p_sequencer.spi_vif.round_trip = 0;
    endtask

    task read_known(int unsigned format);
        byte_q     data, back;
        bit [31:0] addr = {8'h00, 24'($urandom())};
        data = random_bytes($urandom_range(20, 1));
        foreach (data[i])
            p_sequencer.flash.poke(addr + i, data[i]);
        read_data(format, addr, 0, data.size(), back);
        compare_bytes($sformatf("rx_delay %0d, divisor %0d", rx_delay, div), back, data);
    endtask

endclass
