// Flash driver on top of the command tasks: write enable, program, erase, read.
class qspi_flash_base_vseq extends qspi_base_vseq;

    `uvm_object_utils(qspi_flash_base_vseq)

    bit [1:0]    mode;
    bit          lsb;
    int unsigned div;
    bit          qpi;
    bit [3:0]    rx_delay;

    function new(string name = "qspi_flash_base_vseq");
        super.new(name);
    endfunction

    function qspi_cmd_item flash_command(bit [7:0] opcode);
        flash_command = new_command(mode, lsb, div);
        flash_command.opcode   = opcode;
        flash_command.format   = qpi ? 5 : 0;
        flash_command.rx_delay = rx_delay;
    endfunction

    task run_flash(qspi_cmd_item c, byte_q tx, output byte_q rx);
        word_q     tx_words, rx_words;
        bit [31:0] w;
        bit [3:0]  result;
        for (int i = 0; i < tx.size(); i += 4) begin
            w = $urandom();                             // unused bytes are random
            for (int k = 0; k < 4 && i + k < tx.size(); k++)
                w[8 * k +: 8] = tx[i + k];
            tx_words.push_back(w);
        end
        c.sclk_wait = c.count > 4 * FIFO_DEPTH;
        run_command(c, tx_words, rx_words, result);
        expect_result("flash command", result, R_DONE);
        rx.delete();
        for (int i = 0; c.rd && i < c.count && i / 4 < rx_words.size(); i++)
            rx.push_back(rx_words[i / 4][8 * (i % 4) +: 8]);
    endtask

    task send_opcode(bit [7:0] opcode);
        byte_q none;
        run_flash(flash_command(opcode), none, none);
    endtask

    task read_status(output bit [7:0] status);
        byte_q        none, rx;
        qspi_cmd_item c = flash_command(8'h05);
        c.rd    = 1;
        c.count = 1;
        run_flash(c, none, rx);
        status = rx[0];
    endtask

    task wait_ready();
        bit [7:0]    status;
        int unsigned n = 0;
        do begin
            read_status(status);
            if (++n > 1000)
                `uvm_fatal("VSEQ", "the flash stays busy")
        end while (status[0]);
        if (status[1])
            `uvm_error("VSEQ", "write enable is still set after a write")
    endtask

    task write_enable();
        bit [7:0] status;
        send_opcode(8'h06);
        read_status(status);
        if (status != 8'h02)
            `uvm_error("VSEQ", $sformatf("status %02h after write enable, expected 02", status))
    endtask

    task erase_sector(bit [31:0] addr, bit four_bytes);
        byte_q        none;
        qspi_cmd_item c;
        write_enable();
        c = flash_command(four_bytes ? 8'h21 : 8'h20);
        c.addr       = addr;
        c.addr_bytes = four_bytes ? 2 : 1;
        run_flash(c, none, none);
        wait_ready();
    endtask

    // Opcode, format and dummy cycles for each lane configuration
    function qspi_cmd_item program_command(int unsigned format, bit four_bytes);
        bit [7:0] op;
        case (format)
            1:       op = 8'hA2;
            2:       op = 8'hD2;
            3:       op = four_bytes ? 8'h34 : 8'h32;
            4:       op = four_bytes ? 8'h3E : 8'h38;
            default: op = four_bytes ? 8'h12 : 8'h02;
        endcase
        program_command = flash_command(op);
        program_command.format     = format;
        program_command.addr_bytes = four_bytes ? 2 : 1;
    endfunction

    function qspi_cmd_item read_command(int unsigned format, bit four_bytes);
        bit [7:0] op;
        case (format)
            1:       op = 8'h3B;
            2:       op = 8'hBB;
            3:       op = 8'h6B;
            4, 5:    op = 8'hEB;
            default: op = 8'h0B;
        endcase
        read_command = flash_command(op + four_bytes);
        read_command.format     = format;
        read_command.addr_bytes = four_bytes ? 2 : 1;
        read_command.rd         = 1;
        read_command.dummy      = (format == 2) ? 4 : (format >= 4) ? 6 : 8;
    endfunction

    task program_page(int unsigned format, bit [31:0] addr, bit four_bytes, byte_q data);
        byte_q        none;
        qspi_cmd_item c;
        write_enable();
        c = program_command(format, four_bytes);
        c.addr  = addr;
        c.count = data.size();
        run_flash(c, data, none);
        wait_ready();
    endtask

    task read_data(int unsigned format, bit [31:0] addr, bit four_bytes, int unsigned n,
                   output byte_q data);
        byte_q        none;
        qspi_cmd_item c = read_command(format, four_bytes);
        c.addr  = addr;
        c.count = n;
        run_flash(c, none, data);
    endtask

    function void compare_bytes(string what, byte_q act, byte_q exp);
        if (act != exp)
            `uvm_error("VSEQ", $sformatf("%s: read data %p, expected %p", what, act, exp))
    endfunction

    function byte_q random_bytes(int unsigned n);
        random_bytes.delete();
        repeat (n)
            random_bytes.push_back($urandom());
    endfunction

    // Erase, program and read back. The read may use another lane configuration.
    task check_program_read(int unsigned prog_format, int unsigned read_format, bit four_bytes,
                            int unsigned n);
        byte_q     data, back;
        bit [31:0] addr = $urandom();
        addr[7:0] = $urandom_range(256 - n);
        if (!four_bytes)
            addr[31:24] = 0;
        data = random_bytes(n);
        erase_sector(addr, four_bytes);
        program_page(prog_format, addr, four_bytes, data);
        read_data(read_format, addr, four_bytes, n, back);
        compare_bytes($sformatf("program format %0d, read format %0d, mode %0d",
                                prog_format, read_format, mode), back, data);
    endtask

endclass
