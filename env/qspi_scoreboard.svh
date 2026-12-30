`uvm_analysis_imp_decl(_apb)
`uvm_analysis_imp_decl(_spi)

// Reference model and checks. The model sees only the APB transfers and the SPI
// pins. From the APB writes it works out the frame that must appear on the bus,
// the FIFO contents, the interrupt flags and the APB error response.
class qspi_scoreboard extends uvm_scoreboard;

    `uvm_component_utils(qspi_scoreboard)

    uvm_analysis_imp_apb #(apb_item, qspi_scoreboard)       apb_imp;
    uvm_analysis_imp_spi #(spi_frame_item, qspi_scoreboard) spi_imp;
    uvm_analysis_port #(qspi_cmd_item)                      cmd_ap;     // finished commands

    virtual qspi_irq_if irq_vif;

    typedef enum {CMD_IDLE, CMD_RUN, CMD_TAIL} cmd_state_e;
    typedef enum {FLAG_DONE, FLAG_TX_ERR, FLAG_RX_ERR, FLAG_FL_ERR} flag_e;

    localparam realtime SETTLE = 200ns;     // clock crossing time of flags and FIFO levels

    // Register copy, written from the bus
    protected bit [31:0] regs [bit [15:0]];

    protected bit [31:0]    tx_fifo[$];
    protected bit [31:0]    rx_expected[$];
    protected bit [31:0]    rx_early[$];    // read before the frame was complete
    protected realtime      fifo_time;

    protected cmd_state_e   state;
    protected qspi_cmd_item cmd;
    protected realtime      ready_time;     // software saw that the command is over
    protected bit [7:0]     last_cs_high;   // of the previous frame, it sets the gap after it

    // Sticky flags: seen by software, and expected but not seen yet
    protected bit [3:0]     flags;
    protected bit [3:0]     flags_due;
    protected realtime      due_time[4];

    int unsigned num_frames;
    int unsigned num_rejected;
    int unsigned num_words;
    int unsigned num_apb;
    int unsigned num_flag_checks;
    int unsigned num_level_checks;

    function new(string name, uvm_component parent);
        super.new(name, parent);
        apb_imp = new("apb_imp", this);
        spi_imp = new("spi_imp", this);
        cmd_ap  = new("cmd_ap", this);
    endfunction

    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        if (!uvm_config_db #(virtual qspi_irq_if)::get(this, "", "irq_vif", irq_vif))
            `uvm_fatal("SCB", "irq interface not set")
        reset_model();
    endfunction

    virtual task run_phase(uvm_phase phase);
        forever begin
            @(negedge irq_vif.rst_n);
            reset_model();
        end
    endtask

    function void reset_model();
        regs.delete();
        foreach (RW_MASK[a])
            regs[a] = '0;
        regs[A_CLKDIV]  = 32'h0000_FFFF;
        regs[A_FRAME]   = 32'h0000_0007;
        regs[A_XIP_CFG] = 32'h0000_0300;
        tx_fifo.delete();
        rx_expected.delete();
        rx_early.delete();
        state     = CMD_IDLE;
        cmd       = null;
        flags     = '0;
        flags_due = '0;
        fifo_time = $realtime;
        last_cs_high = '0;
    endfunction

    function bit is_target_role();
        return regs[A_CTRL][1];
    endfunction

    // Nothing is moving, so levels and flags have one exact value.
    function bit is_quiet();
        return state == CMD_IDLE && !is_target_role() && $realtime - fifo_time > SETTLE;
    endfunction

    function void expect_flag(flag_e f);
        flags_due[f] = 1;
        due_time[f]  = $realtime;
    endfunction

    // ------------------------------------------------------------------ APB

    virtual function void write_apb(apb_item item);
        num_apb++;
        check_response(item);
        if (item.slverr)
            return;
        if (item.write)
            apb_write(item.addr, item.data);
        else
            apb_read(item.addr, item.data);
    endfunction

    function void check_response(apb_item item);
        bit exp;
        case (item.addr) inside
            [16'h0000:16'h0FFF]: exp = item.addr[1:0] != 0 || (item.write && item.strb != 4'hF);
            A_TX_FIFO: begin
                exp = !item.write || item.strb != 4'hF;
                if (!exp) begin
                    if (is_target_role())
                        return;
                    // While a command runs, only a FIFO that cannot be full is certain.
                    if (state == CMD_RUN && tx_fifo.size() >= FIFO_DEPTH)
                        return;
                    exp = tx_fifo.size() >= FIFO_DEPTH;
                end
            end
            A_RX_FIFO: begin
                exp = item.write;
                if (!exp) begin
                    if (is_target_role() || state == CMD_RUN)
                        return;
                    exp = rx_expected.size() == 0;
                end
            end
            A_TGT_HEAD: exp = item.write && (!is_target_role() || item.strb != 4'hF);
            default:    exp = 1;
        endcase
        if (item.slverr !== exp)
            `uvm_error("SCB_APB", $sformatf("PSLVERR is %0b, expected %0b: %s",
                                            item.slverr, exp, item.convert2string()))
    endfunction

    function void apb_write(bit [15:0] addr, bit [31:0] data);
        case (addr)
            A_TX_FIFO: if (!is_target_role()) begin
                tx_fifo.push_back(data);
                fifo_time = $realtime;
            end
            A_CTRL: begin
                // The role cannot change while a command runs.
                if (state == CMD_RUN && data[1] != regs[A_CTRL][1]) begin
                    data[1] = regs[A_CTRL][1];
                    expect_flag(FLAG_FL_ERR);
                end
                if (data[1] != regs[A_CTRL][1])
                    fifo_time = $realtime;
                regs[A_CTRL] = data & RW_MASK[A_CTRL];
            end
            A_CMD: begin
                regs[A_CMD] = data & RW_MASK[A_CMD];
                if (data[31])
                    start_command();
            end
            A_IRQ_RAW: flags &= ~data[3:0];
            A_IRQ_INJ: begin
                for (int i = 0; i < 4; i++)
                    if (data[i] && !regs[A_IRQ_INJ][i])
                        expect_flag(flag_e'(i));
                regs[A_IRQ_INJ] = data & RW_MASK[A_IRQ_INJ];
            end
            default:
                if (RW_MASK.exists(addr))
                    regs[addr] = data & RW_MASK[addr];
        endcase
    endfunction

    function void apb_read(bit [15:0] addr, bit [31:0] data);
        case (addr)
            A_RX_FIFO:  if (!is_target_role()) read_rx(data);
            A_STS:      check_status(data);
            A_IRQ_RAW:  check_flags(data, 6'h3F, "qspi_irq_raw");
            A_IRQ_STS:  check_flags(data, regs[A_IRQ_EN][5:0], "qspi_irq_sts");
            A_FIFO_LVL: if (is_quiet()) begin
                num_level_checks++;
                compare("qspi_fifo_lvl", data, {16'(rx_expected.size()), 16'(tx_fifo.size())});
            end
            A_ID:       compare("qspi_id", data, 32'h5153_0101);
            A_TGT_HEAD: ;
            default:    compare($sformatf("register %04h", addr), data,
                                RW_MASK.exists(addr) ? regs[addr] : 32'h0);
        endcase
    endfunction

    function void compare(string what, bit [31:0] act, bit [31:0] exp);
        if (act !== exp)
            `uvm_error("SCB_REG", $sformatf("%s: read %08h, expected %08h", what, act, exp))
    endfunction

    function void read_rx(bit [31:0] data);
        fifo_time = $realtime;
        if (state == CMD_RUN && rx_expected.size() == 0)
            rx_early.push_back(data);
        else
            compare_rx(data);
    endfunction

    function void compare_rx(bit [31:0] data);
        bit [31:0] exp = rx_expected.pop_front();
        num_words++;
        if (data !== exp)
            `uvm_error("SCB_RX", $sformatf("RX FIFO word %08h, expected %08h", data, exp))
    endfunction

    // ---------------------------------------------------------------- flags

    function bit [1:0] level_flags();
        bit [15:0] rx_thr = regs[A_FIFO_THR][31:16];
        bit [15:0] tx_thr = regs[A_FIFO_THR][15:0];
        level_flags[0] = tx_fifo.size() <= tx_thr;
        level_flags[1] = rx_thr != 0 && rx_expected.size() >= rx_thr;
        level_flags |= regs[A_IRQ_INJ][5:4];
    endfunction

    // A flag that is due may appear at once, and must appear within SETTLE after
    // the command is over.
    function void check_flags(bit [31:0] data, bit [5:0] mask, string what);
        bit      must;
        realtime from;
        num_flag_checks++;
        for (int i = 0; i < 4; i++) begin
            if (!mask[i]) begin
                if (data[i])
                    `uvm_error("SCB_IRQ", $sformatf("%s: bit %0d is set but not enabled", what, i))
                continue;
            end
            from = (due_time[i] > ready_time) ? due_time[i] : ready_time;
            must = flags[i] || (flags_due[i] && state == CMD_IDLE && $realtime - from > SETTLE);
            if (must && !data[i])
                `uvm_error("SCB_IRQ", $sformatf("%s: %s is missing", what, flag_name(i)))
            if (data[i] && !flags[i] && !flags_due[i])
                `uvm_error("SCB_IRQ", $sformatf("%s: unexpected %s", what, flag_name(i)))
            if (data[i] || must) begin
                flags[i]     = 1;
                flags_due[i] = 0;
            end
        end
        if (data[FLAG_DONE] && state == CMD_TAIL)
            finish_command();
        if (is_quiet()) begin
            num_level_checks++;
            if (data[5:4] !== (level_flags() & mask[5:4]))
                `uvm_error("SCB_IRQ", $sformatf("%s: level flags %b, expected %b", what, data[5:4],
                                                level_flags() & mask[5:4]))
            if (irq_vif.mon_cb.irq !== |(data[5:0] & regs[A_IRQ_EN][5:0]))
                `uvm_error("SCB_IRQ", $sformatf("interrupt pin is %b with flags %b and enable %b",
                                                irq_vif.mon_cb.irq, data[5:0], regs[A_IRQ_EN][5:0]))
        end
        if (data[31:6] !== 0)
            `uvm_error("SCB_IRQ", $sformatf("%s: reserved bits are not 0", what))
    endfunction

    function string flag_name(int i);
        flag_e f = flag_e'(i);
        return f.name();
    endfunction

    function void check_status(bit [31:0] data);
        bit [3:0] all;
        bit [2:0] code;
        if (!data[0]) begin
            if (state == CMD_RUN)
                `uvm_error("SCB_STS", {"busy is 0 before the command is over: ",
                                       cmd.convert2string()})
            if (state == CMD_TAIL)
                finish_command();
        end else if (is_quiet() && $realtime - ready_time > 10us)
            `uvm_error("SCB_STS", "busy is 1 without a command")
        if (!is_quiet())
            return;
        num_level_checks++;
        compare("FIFO flags in qspi_sts", data[4:1],
                {rx_expected.size() == 0,  rx_expected.size() == FIFO_DEPTH,
                 tx_fifo.size() == 0,      tx_fifo.size() == FIFO_DEPTH});
        if (flags_due == 0) begin
            all  = flags;
            code = all[FLAG_FL_ERR] ? 1 : all[FLAG_TX_ERR] ? 2 : all[FLAG_RX_ERR] ? 3 : 0;
            compare("err_code", data[7:5], code);
        end
    endfunction

    // ------------------------------------------------------------- commands

    function void start_command();
        qspi_cmd_item c = qspi_cmd_item::type_id::create("cmd");
        bit [31:0] v = regs[A_CMD];
        c.opcode      = v[7:0];
        c.format      = v[10:8];
        c.addr_bytes  = v[12:11];
        c.dummy       = v[20:13];
        c.rd          = v[21];
        c.no_opcode   = v[22];
        c.duplex      = v[23];
        c.addr        = regs[A_ADDR];
        c.count       = regs[A_LEN][15:0];
        c.cpol        = regs[A_CTRL][2];
        c.cpha        = regs[A_CTRL][3];
        c.lsb_first   = regs[A_CTRL][4];
        c.divisor     = regs[A_CLKDIV][15:0];
        c.word_len_m1 = regs[A_FRAME][5:0];
        c.cs_sel      = regs[A_CS_CFG][3:0];
        c.cs_setup    = regs[A_CS_CFG][11:4];
        c.cs_hold     = regs[A_CS_CFG][19:12];
        c.cs_high     = regs[A_CS_CFG][27:20];
        c.rx_delay    = regs[A_IO_CFG][3:0];
        c.sclk_wait   = regs[A_IO_CFG][8];

        if (state != CMD_IDLE || !regs[A_CTRL][0] || is_target_role()) begin
            if (state == CMD_TAIL)
                `uvm_error("SCB", "the test started a command before it saw the previous one end")
            num_rejected++;
            expect_flag(FLAG_FL_ERR);
            c.fl_err = 1;
            cmd_ap.write(c);
            return;
        end
        cmd = c;
        if (c.is_illegal(NUM_CS)) begin
            num_rejected++;
            expect_flag(FLAG_FL_ERR);
            c.fl_err = 1;
            cmd_ap.write(c);
            state = CMD_TAIL;
        end else
            state = CMD_RUN;
    endfunction

    function void finish_command();
        state      = CMD_IDLE;
        ready_time = $realtime;
        fifo_time  = $realtime;
    endfunction

    // --------------------------------------------------------------- frames

    // Beats of the current frame, one for each sampling edge
    protected bit [3:0]     beat_bus[$];
    protected bit [3:0]     beat_oe[$];
    protected int unsigned  pos;

    virtual function void write_spi(spi_frame_item frame);
        if (irq_vif.rst_n !== 1'b1)
            return;                         // cut off by reset
        if (state != CMD_RUN) begin
            `uvm_error("SCB_SPI", {"no command allows this ", frame.convert2string()})
            return;
        end
        num_frames++;
        beat_bus.delete();
        beat_oe.delete();
        pos = 0;
        foreach (frame.edge_level[i])
            if (frame.edge_level[i] == (cmd.cpol == cmd.cpha)) begin
                beat_bus.push_back(frame.edge_bus[i]);
                beat_oe.push_back(frame.edge_oe[i]);
            end
        if (frame.edge_level.size() != 2 * beat_bus.size() || frame.idle_level != cmd.cpol)
            `uvm_error("SCB_SPI", $sformatf("SCLK does not start and end at CPOL: %0d edges, %s",
                                            frame.edge_level.size(), cmd.convert2string()))

        if (!cmd.no_opcode) begin
            check_bits("opcode", cmd.opcode, 8, cmd.opcode_lanes());
            if (cmd.addr_bytes != 0)
                check_bits("address", cmd.addr, (cmd.addr_bytes == 1) ? 24 : 32, cmd.addr_lanes());
            repeat (cmd.dummy)
                check_oe("dummy", 4'b0000);
        end
        if (cmd.count != 0)
            check_data();
        if (pos != beat_bus.size())
            `uvm_error("SCB_SPI", $sformatf("%0d SCLK cycles, expected %0d: %s",
                                            beat_bus.size(), pos, cmd.convert2string()))
        check_timing(frame);

        cmd.done = !cmd.tx_err && !cmd.rx_err;
        if (cmd.done)   expect_flag(FLAG_DONE);
        if (cmd.tx_err) expect_flag(FLAG_TX_ERR);
        if (cmd.rx_err) expect_flag(FLAG_RX_ERR);
        fifo_time = $realtime;
        state     = CMD_TAIL;
        cmd_ap.write(cmd);
    endfunction

    function bit [3:0] lane_mask(int unsigned lanes);
        return 4'((1 << lanes) - 1);
    endfunction

    function void check_oe(string what, bit [3:0] exp);
        if (pos < beat_oe.size() && beat_oe[pos] !== exp)
            `uvm_error("SCB_SPI", $sformatf("%s, SCLK cycle %0d: output enable %b, expected %b: %s",
                                            what, pos, beat_oe[pos], exp, cmd.convert2string()))
        pos++;
    endfunction

    // The highest line carries the highest bit of each group, in both bit orders.
    function void check_bits(string what, bit [31:0] value, int unsigned bits, int unsigned lanes);
        bit [3:0]  exp, act;
        bit [31:0] seen = '0;
        bit        bad  = 0;
        for (int unsigned i = 0; i < bits; i += lanes) begin
            if (pos >= beat_bus.size()) begin
                bad = 1;
                break;
            end
            exp = (cmd.lsb_first ? (value >> i) : (value >> (bits - lanes - i))) & lane_mask(lanes);
            act = beat_bus[pos] & lane_mask(lanes);
            if (cmd.lsb_first)
                seen |= 32'(act) << i;
            else
                seen = (seen << lanes) | act;
            if (act !== exp)
                bad = 1;
            check_oe(what, lane_mask(lanes));
        end
        if (bad)
            `uvm_error("SCB_SPI", $sformatf("%s: %0h on the bus, expected %0h: %s",
                                            what, seen, value, cmd.convert2string()))
    endfunction

    // Reads the next unit from the bus without moving the position.
    function bit [31:0] peek_unit(int unsigned lanes);
        bit [3:0]    beat;
        int unsigned p = pos;
        peek_unit = '0;
        for (int unsigned i = 0; i < cmd.unit_bits(); i += lanes) begin
            if (p >= beat_bus.size())
                return peek_unit;
            // A one-lane read uses IO1.
            beat = (lanes == 1) ? {3'b000, beat_bus[p][1]} : (beat_bus[p] & lane_mask(lanes));
            if (cmd.lsb_first)
                peek_unit |= 32'(beat) << i;
            else
                peek_unit = (peek_unit << lanes) | beat;
            p++;
        end
    endfunction

    function void check_data();
        int unsigned lanes = cmd.data_lanes();
        int unsigned upe   = cmd.units_per_entry();
        int unsigned words = cmd.fifo_words();
        int unsigned units = cmd.count;
        int unsigned space = FIFO_DEPTH - rx_expected.size();
        bit          tx    = cmd.sends_data();
        bit          rx    = cmd.receives_data();
        bit [31:0]   tx_word, rx_word;

        // Without sclk_wait the command ends early on an empty TX or a full RX FIFO.
        if (tx && words > tx_fifo.size()) begin
            if (cmd.sclk_wait)
                `uvm_error("SCB_SPI", "the frame ended before all TX words were written")
            cmd.tx_err = 1;
            words      = tx_fifo.size();
        end
        if (rx && !cmd.sclk_wait && words > space) begin
            cmd.rx_err = 1;
            cmd.tx_err = 0;
            words      = space + 1;
        end
        if (words * upe < units)
            units = words * upe;

        for (int unsigned u = 0; u < units; u++) begin
            if (u % upe == 0) begin
                rx_word = '0;
                if (tx)
                    tx_word = tx_fifo.pop_front();
            end
            if (rx)
                rx_word |= peek_unit(lanes) << (8 * (u % upe));
            if (tx)
                check_bits("write data", cmd.word_mode() ? unit_mask(tx_word)
                                                         : 32'(tx_word[8 * (u % upe) +: 8]),
                           cmd.unit_bits(), lanes);
            else
                repeat (cmd.unit_bits() / lanes)
                    if (cmd.no_opcode) begin
                        // A data-only read keeps IO0 HIGH.
                        if (pos < beat_bus.size() && !beat_bus[pos][0])
                            `uvm_error("SCB_SPI", "IO0 is LOW in a data-only read")
                        check_oe("read data", 4'b0001);
                    end else
                        check_oe("read data", 4'b0000);
            if (rx && (u % upe == upe - 1 || u == units - 1) &&
                !(cmd.rx_err && u / upe == words - 1))
                rx_expected.push_back(rx_word);
        end
        while (rx_early.size() != 0 && rx_expected.size() != 0)
            compare_rx(rx_early.pop_front());
        if (rx_early.size() != 0) begin
            `uvm_error("SCB_RX", "more words were read than the frame carried")
            rx_early.delete();
        end
    endfunction

    function bit [31:0] unit_mask(bit [31:0] value);
        return value & (32'hFFFF_FFFF >> (31 - cmd.word_len_m1));
    endfunction

    function void check_timing(spi_frame_item f);
        realtime     half = (cmd.divisor + 1) * T_SERIAL;
        int unsigned hold = cmd.cs_hold;
        realtime     exp;
        int          n    = f.edge_time.size();
        if (f.t_high != 0 && f.t_high < (last_cs_high + 5) * T_SERIAL - T_TOL)
            `uvm_error("SCB_TIME", $sformatf("chip select was high for %0.2f ns, minimum %0.2f",
                                             f.t_high, (last_cs_high + 5) * T_SERIAL))
        last_cs_high = cmd.cs_high;
        if (n == 0)
            return;
        if (cmd.receives_data() && cmd.rx_delay > hold)
            hold = cmd.rx_delay;

        exp = (cmd.cs_setup + 1) * T_SERIAL + half;
        check_time("chip select setup", f.edge_time[0] - f.t_fall, exp, cmd.sclk_wait);
        exp = (hold + 1) * T_SERIAL + (cmd.cpha ? half : 0);
        check_time("chip select hold", f.t_rise - f.edge_time[n - 1], exp, 0);
        for (int i = 1; i < n; i++)
            if (!check_time("half period", f.edge_time[i] - f.edge_time[i - 1], half,
                            cmd.sclk_wait))
                break;
    endfunction

    // With sclk_wait the clock may stop, so the value is only a minimum.
    function bit check_time(string what, realtime act, realtime exp, bit minimum);
        if (act < exp - T_TOL || (!minimum && act > exp + T_TOL)) begin
            `uvm_error("SCB_TIME", $sformatf("%s is %0.2f ns, expected %0.2f: %s", what, act, exp,
                                             cmd.convert2string()))
            return 0;
        end
        return 1;
    endfunction

    // ------------------------------------------------------------------ end

    virtual function void check_phase(uvm_phase phase);
        super.check_phase(phase);
        if (state != CMD_IDLE)
            `uvm_error("SCB", "a command is still open at the end of the test")
        if (flags_due != 0)
            `uvm_error("SCB", $sformatf("expected flags were never read: %b", flags_due))
        if (rx_expected.size() != 0)
            `uvm_error("SCB", $sformatf("%0d received words were never read", rx_expected.size()))
        if (num_apb == 0)
            `uvm_error("SCB", "no APB transfer was seen")
    endfunction

    virtual function void report_phase(uvm_phase phase);
        super.report_phase(phase);
        `uvm_info("SCB", $sformatf({"%0d frames, %0d rejected commands, %0d RX words, ",
                                    "%0d APB transfers, %0d flag checks, %0d level checks"},
                                   num_frames, num_rejected, num_words, num_apb,
                                   num_flag_checks, num_level_checks), UVM_LOW)
    endfunction

endclass
