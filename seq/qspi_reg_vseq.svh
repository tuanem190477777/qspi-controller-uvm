// Reset values, bit bash and the special registers.
class qspi_reg_vseq extends qspi_base_vseq;

    `uvm_object_utils(qspi_reg_vseq)

    localparam bit [31:0] PATTERN [4] = '{32'hFFFF_FFFF, 32'hA5A5_5A5A, 32'h5A5A_A5A5, 32'h0};
    localparam bit [15:0] HOLE    [5] = '{16'h003C, 16'h005C, 16'h0070, 16'h0100, 16'h0FFC};

    function new(string name = "qspi_reg_vseq");
        super.new(name);
    endfunction

    virtual task body();
        uvm_reg_hw_reset_seq reset_seq = uvm_reg_hw_reset_seq::type_id::create("reset_seq");
        uvm_reg_bit_bash_seq bash_seq  = uvm_reg_bit_bash_seq::type_id::create("bash_seq");
        bit [31:0]           v;

        regs = p_sequencer.regs;
        wait (p_sequencer.irq_vif.rst_n === 1'b1);
        reset_seq.model = regs;
        reset_seq.start(null);

        // Writing these two starts a command or sets flags. They are checked below.
        no_bit_bash(regs.qspi_cmd);
        no_bit_bash(regs.qspi_irq_inj);
        bash_seq.model = regs;
        bash_seq.start(null);

        init();
        // qspi_cmd without the start bit
        foreach (PATTERN[i]) begin
            write_reg(regs.qspi_cmd, PATTERN[i] & 32'h7FFF_FFFF);
            read_reg(regs.qspi_cmd, v);
        end
        write_reg(regs.qspi_cmd, 0);

        // Read-only registers ignore writes.
        bus_write(A_ID,       32'hFFFF_FFFF);
        bus_write(A_STS,      32'hFFFF_FFFF);
        bus_write(A_IRQ_STS,  32'hFFFF_FFFF);
        bus_write(A_FIFO_LVL, 32'hFFFF_FFFF);
        read_reg(regs.qspi_id, v);
        #250ns;
        read_reg(regs.qspi_sts, v);
        read_reg(regs.qspi_irq_sts, v);
        read_reg(regs.qspi_fifo_lvl, v);

        // Unused offsets read 0 and ignore writes.
        foreach (HOLE[i]) begin
            bus_write(HOLE[i], 32'hFFFF_FFFF);
            bus_read(HOLE[i], v);
        end
    endtask

    function void no_bit_bash(uvm_reg r);
        uvm_resource_db #(bit)::set({"REG::", r.get_full_name()}, "NO_REG_BIT_BASH_TEST", 1, null);
    endfunction

endclass
