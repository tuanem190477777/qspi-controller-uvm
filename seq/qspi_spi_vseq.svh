// Words of 4 to 32 bits, data-only and full-duplex commands.
class qspi_word_vseq extends qspi_base_vseq;

    `uvm_object_utils(qspi_word_vseq)

    function new(string name = "qspi_word_vseq");
        super.new(name);
    endfunction

    virtual task body();
        qspi_cmd_item c;
        word_q        rx;
        bit [3:0]     result;
        init();
        use_device(GENERIC_DEVICE);
        for (int bits = 4; bits <= 32; bits++)
            for (int kind = 0; kind < 5; kind++) begin
                c = new_command($urandom_range(3), $urandom_range(1), $urandom_range(2));
                c.word_len_m1 = bits - 1;
                c.count       = $urandom_range(FIFO_DEPTH, 1);
                c.opcode      = $urandom();
                c.no_opcode   = kind >= 2;
                c.duplex      = kind == 4;
                c.rd          = kind inside {1, 3};
                run_command(c, random_words(c.sends_data() ? c.fifo_words() : 0), rx, result);
                expect_result($sformatf("%0d-bit words, kind %0d", bits, kind), result, R_DONE);
            end
        back_to_back();
    endtask

    // The next command starts as soon as done is set, while the chip select high time still runs.
    task back_to_back();
        qspi_cmd_item c;
        bit [31:0]    v;
        bit [3:0]     result;
        for (int i = 0; i < 8; i++) begin
            c = new_command(0, 0, 0);
            c.count   = 0;
            c.opcode  = i;
            c.cs_high = 32 * i + 31;
            configure(c);
            for (int k = 0; k < 2; k++) begin
                write_start(c);
                while (p_sequencer.irq_vif.mon_cb.irq !== 1'b1)
                    @(p_sequencer.irq_vif.mon_cb);
                if (k == 0) begin
                    read_reg(regs.qspi_irq_raw, v);
                    write_reg(regs.qspi_irq_raw, v);
                end
            end
            wait_end(result);
            expect_result("back to back", result, R_DONE);
        end
    endtask

endclass

// Constrained random commands on a device that answers with random data.
class qspi_random_vseq extends qspi_base_vseq;

    `uvm_object_utils(qspi_random_vseq)

    int unsigned num_items = 400;

    function new(string name = "qspi_random_vseq");
        super.new(name);
    endfunction

    virtual task body();
        qspi_cmd_item c;
        word_q        tx, rx;
        bit [3:0]     result, exp;
        init();
        use_device(GENERIC_DEVICE);
        void'($value$plusargs("NUM_ITEMS=%d", num_items));
        repeat (num_items) begin
            c = qspi_cmd_item::type_id::create("c");
            randcase
                6: if (!c.randomize())
                       `uvm_error("VSEQ", "randomize failed")
                3: if (!c.randomize() with { sclk_wait == 1; count inside {[1:300]}; })
                       `uvm_error("VSEQ", "randomize failed")
                1: if (!c.randomize() with { divisor inside {[5:20]}; count inside {[0:8]};
                                             cs_setup inside {[16:255]}; cs_hold inside {[16:255]};
                                             cs_high inside {[16:255]}; })
                       `uvm_error("VSEQ", "randomize failed")
            endcase
            tx  = random_words(c.sends_data() ? c.fifo_words() : 0);
            exp = R_DONE;
            if (!c.sclk_wait) begin
                // Keep the words inside the FIFO, sometimes leave out the last ones.
                if (c.fifo_words() > FIFO_DEPTH) begin
                    c.count = FIFO_DEPTH;
                    tx      = random_words(c.sends_data() ? c.fifo_words() : 0);
                end
                if (tx.size() > 0 && $urandom_range(9) == 0) begin
                    repeat ($urandom_range(tx.size(), 1))
                        void'(tx.pop_back());
                    exp = R_TX_ERR;
                end
            end
            run_command(c, tx, rx, result);
            expect_result(c.convert2string(), result, exp);
        end
    endtask

endclass

// Reset at different points of a command.
class qspi_reset_vseq extends qspi_flash_base_vseq;

    `uvm_object_utils(qspi_reset_vseq)

    function new(string name = "qspi_reset_vseq");
        super.new(name);
    endfunction

    virtual task body();
        uvm_reg_hw_reset_seq reset_seq;
        qspi_cmd_item        c;
        for (int i = 0; i < 10; i++) begin
            init();
            use_device(GENERIC_DEVICE);
            c = new_command($urandom_range(3), 0, 1);
            c.no_opcode = 1;
            c.duplex    = 1;
            c.count     = 40;
            configure(c);
            repeat (10)
                bus_write(A_TX_FIFO, $urandom());
            write_start(c);
            #($urandom_range(3000, 20) * 1ns);
            p_sequencer.irq_vif.rst_n = 1'b0;
            #($urandom_range(100, 30) * 1ns);
            p_sequencer.irq_vif.rst_n = 1'b1;
            regs.reset();

            // All registers are back at their reset values and the FIFOs are empty.
            reset_seq = uvm_reg_hw_reset_seq::type_id::create("reset_seq");
            reset_seq.model = regs;
            reset_seq.start(null);
            init();
            use_device(FLASH_MODEL);
            check_program_read(0, 3, 0, 8);
        end
    endtask

endclass
