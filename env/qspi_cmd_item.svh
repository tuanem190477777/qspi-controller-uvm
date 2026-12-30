// One indirect command together with the settings that are captured with it.
// Sequences randomize it, the scoreboard rebuilds it from the APB writes.
class qspi_cmd_item extends uvm_sequence_item;

    `uvm_object_utils(qspi_cmd_item)

    // qspi_cmd, qspi_addr, qspi_len
    rand bit [2:0]  format;
    rand bit [7:0]  opcode;
    rand bit [1:0]  addr_bytes;         // 0 none, 1 three bytes, 2 four bytes
    rand bit [31:0] addr;
    rand bit [7:0]  dummy;
    rand bit        rd;
    rand bit        no_opcode;
    rand bit        duplex;
    rand bit [15:0] count;

    // qspi_ctrl, qspi_clkdiv, qspi_frame, qspi_cs_cfg, qspi_io_cfg
    rand bit        cpol;
    rand bit        cpha;
    rand bit        lsb_first;
    rand bit [15:0] divisor;
    rand bit [5:0]  word_len_m1;
    rand bit [7:0]  cs_setup;
    rand bit [7:0]  cs_hold;
    rand bit [7:0]  cs_high;
    rand bit [3:0]  cs_sel;
    rand bit        sclk_wait;
    rand bit [3:0]  rx_delay;

    // Result, filled in by the scoreboard
    bit             done;
    bit             tx_err;
    bit             rx_err;
    bit             fl_err;

    constraint c_format { format <= 5; }
    constraint c_plain  { no_opcode dist {0 := 3, 1 := 1};
                          no_opcode -> format == 0 && addr_bytes == 0 && dummy == 0 && count > 0;
                          !no_opcode -> !duplex; }
    constraint c_addr   { addr_bytes <= 2; }
    constraint c_word   { word_len_m1 inside {[3:31]};
                          format != 0 -> word_len_m1 == 7;
                          format == 0 -> word_len_m1 dist {7 := 1, [3:31] :/ 2}; }
    constraint c_cs     { cs_sel == 0; }
    constraint c_soft   { soft cs_setup inside {[0:12]};
                          soft cs_hold  inside {[0:12]};
                          soft cs_high  inside {[0:12]};
                          soft divisor  inside {[0:4]};
                          soft dummy    dist {0 := 2, [1:10] :/ 3, [11:32] :/ 1};
                          soft count    dist {0 := 1, [1:3] :/ 2, [4:64] :/ 9};
                          soft rx_delay == 0;
                          soft sclk_wait == 0; }

    function new(string name = "qspi_cmd_item");
        super.new(name);
    endfunction

    virtual function void do_copy(uvm_object rhs);
        qspi_cmd_item c;
        super.do_copy(rhs);
        if (!$cast(c, rhs))
            return;
        {format, opcode, addr_bytes, addr, dummy, rd, no_opcode, duplex, count} =
            {c.format, c.opcode, c.addr_bytes, c.addr, c.dummy, c.rd, c.no_opcode, c.duplex, c.count};
        {cpol, cpha, lsb_first, divisor, word_len_m1, cs_setup, cs_hold, cs_high, cs_sel} =
            {c.cpol, c.cpha, c.lsb_first, c.divisor, c.word_len_m1, c.cs_setup, c.cs_hold,
             c.cs_high, c.cs_sel};
        {sclk_wait, rx_delay, done, tx_err, rx_err, fl_err} =
            {c.sclk_wait, c.rx_delay, c.done, c.tx_err, c.rx_err, c.fl_err};
    endfunction

    function bit sends_data();
        return count != 0 && (duplex || !rd);
    endfunction

    function bit receives_data();
        return count != 0 && (duplex || rd);
    endfunction

    // A FIFO entry holds one word in word mode and four bytes otherwise.
    function bit word_mode();
        return word_len_m1 != 7;
    endfunction

    function int unsigned unit_bits();
        return word_len_m1 + 1;
    endfunction

    function int unsigned units_per_entry();
        return word_mode() ? 1 : 4;
    endfunction

    function int unsigned fifo_words();
        return (count + units_per_entry() - 1) / units_per_entry();
    endfunction

    function int unsigned opcode_lanes();
        return (format == 5) ? 4 : 1;
    endfunction

    function int unsigned addr_lanes();
        case (format)
            2:       return 2;
            4, 5:    return 4;
            default: return 1;
        endcase
    endfunction

    function int unsigned data_lanes();
        case (format)
            1, 2:    return 2;
            3, 4, 5: return 4;
            default: return 1;
        endcase
    endfunction

    // Commands that the controller must refuse before it touches the bus.
    function bit is_illegal(int unsigned num_cs);
        bit plain_error = no_opcode ? (format != 0 || addr_bytes != 0 || dummy != 0 || count == 0)
                                    : duplex;
        return plain_error || format > 5 || addr_bytes == 3 || cs_sel >= num_cs ||
               !(word_len_m1 inside {[3:31]}) || (word_mode() && format != 0);
    endfunction

    virtual function string convert2string();
        return $sformatf({"fmt=%0d op=%02h ab=%0d addr=%08h dummy=%0d rd=%0b plain=%0b duplex=%0b ",
                          "count=%0d mode=%0d%0b lsb=%0b div=%0d wl=%0d wait=%0b rxdly=%0d"},
                         format, opcode, addr_bytes, addr, dummy, rd, no_opcode, duplex, count,
                         cpol, cpha, lsb_first, divisor, unit_bits(), sclk_wait, rx_delay);
    endfunction

endclass
