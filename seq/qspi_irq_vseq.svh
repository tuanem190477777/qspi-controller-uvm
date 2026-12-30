// Interrupt flags: injection, enable, write one to clear, FIFO levels.
class qspi_irq_vseq extends qspi_base_vseq;

    `uvm_object_utils(qspi_irq_vseq)

    function new(string name = "qspi_irq_vseq");
        super.new(name);
    endfunction

    // The scoreboard compares the flags, the enabled flags and the pin.
    task check_now(string what, bit [5:0] exp);
        bit [31:0] raw, sts;
        #250ns;
        read_reg(regs.qspi_irq_raw, raw);
        read_reg(regs.qspi_irq_sts, sts);
        if (raw[5:0] !== exp)
            `uvm_error("VSEQ", $sformatf("%s: flags %06b, expected %06b", what, raw[5:0], exp))
    endtask

    virtual task body();
        init();
        use_device(GENERIC_DEVICE);
        injection();
        levels();
        write_reg(regs.qspi_irq_en, 32'h0F);
    endtask

    task injection();
        for (int i = 0; i < 4; i++) begin
            bit [3:0] flag = 1 << i;
            write_reg(regs.qspi_irq_en, 0);
            write_reg(regs.qspi_irq_inj, flag);
            check_now("injected, masked", {2'b01, flag});
            write_reg(regs.qspi_irq_en, 32'h3F & ~(32'h10 | flag));
            check_now("other flags enabled", {2'b01, flag});
            write_reg(regs.qspi_irq_en, flag);
            check_now("enabled", {2'b01, flag});
            write_reg(regs.qspi_irq_raw, 32'h3F & ~flag);
            check_now("other flags cleared", {2'b01, flag});
            write_reg(regs.qspi_irq_raw, flag);     // clears although the injection bit is 1
            check_now("cleared", 6'b01_0000);
            write_reg(regs.qspi_irq_inj, 0);
            check_now("injection removed", 6'b01_0000);
        end
        write_reg(regs.qspi_irq_inj, 32'h3F);
        check_now("all injected", 6'b11_1111);
        write_reg(regs.qspi_irq_raw, 32'h3F);
        check_now("levels are not cleared by software", 6'b11_0000);
        write_reg(regs.qspi_irq_inj, 0);
        check_now("levels follow the injection", 6'b01_0000);
    endtask

    task levels();
        qspi_cmd_item c = new_command(3, 0, 0);
        word_q        none, rx;
        bit [31:0]    v;
        bit [3:0]     result;
        write_reg(regs.qspi_irq_en, 32'h30);
        write_reg(regs.qspi_fifo_thr, {16'd6, 16'd3});
        for (int i = 1; i <= 8; i++) begin
            bus_write(A_TX_FIFO, $urandom());
            check_now("TX level", {1'b0, i <= 3, 4'b0000});
        end
        write_reg(regs.qspi_irq_en, 32'h0F);
        c.no_opcode = 1;
        c.duplex    = 1;
        c.count     = 32;
        configure(c);
        write_start(c);
        wait_end(result);
        expect_result("duplex", result, R_DONE);
        write_reg(regs.qspi_irq_en, 32'h20);
        for (int i = 8; i >= 0; i--) begin
            check_now("RX level", {i >= 6, 5'b1_0000});
            if (i != 0)
                bus_read(A_RX_FIFO, v);
        end
        write_reg(regs.qspi_fifo_thr, 0);
        check_now("RX threshold 0", 6'b01_0000);
    endtask

endclass
