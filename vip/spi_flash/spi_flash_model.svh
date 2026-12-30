typedef enum {
    FL_NONE, FL_WREN, FL_WRDI, FL_RDSR, FL_RDID, FL_READ, FL_PROG,
    FL_ERASE_4K, FL_ERASE_64K, FL_ERASE_ALL, FL_QPI_ON, FL_QPI_OFF
} flash_op_e;

typedef struct {
    flash_op_e   op;
    int unsigned addr_bytes;
    int unsigned addr_lanes;
    int unsigned data_lanes;
    int unsigned dummy;
} flash_cmd_t;

// Serial NOR flash that answers on the pins. It decodes the opcode from the bus
// and never looks at the registers of the controller.
class spi_flash_model extends uvm_component;

    `uvm_component_utils(spi_flash_model)

    localparam int unsigned PAGE = 256;

    virtual spi_flash_if vif;
    spi_flash_cfg        cfg;

    bit          qpi;
    bit          wel;
    realtime     busy_until;
    int unsigned num_commands;

    protected bit [7:0] mem [bit [31:0]];
    protected flash_op_e pending;       // done when chip select rises
    protected bit [31:0] pend_addr;
    protected bit [7:0]  pend_data[$];

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        if (!uvm_config_db #(virtual spi_flash_if)::get(this, "", "vif", vif))
            `uvm_fatal("FLASH", "virtual interface not set")
    endfunction

    // Direct access for tests
    function bit [7:0] peek(bit [31:0] addr);
        return mem.exists(addr) ? mem[addr] : 8'hFF;
    endfunction

    function void poke(bit [31:0] addr, bit [7:0] data);
        mem[addr] = data;
    endfunction

    function bit is_busy();
        return $realtime < busy_until;
    endfunction

    function flash_cmd_t decode(bit [7:0] opcode);
        flash_cmd_t c;
        case (opcode)             //  operation     addr addr data dummy
            8'h06: c = '{FL_WREN,       0, 1, 1, 0};
            8'h04: c = '{FL_WRDI,       0, 1, 1, 0};
            8'h05: c = '{FL_RDSR,       0, 1, 1, 0};
            8'h9F: c = '{FL_RDID,       0, 1, 1, 0};
            8'h03: c = '{FL_READ,       3, 1, 1, 0};
            8'h13: c = '{FL_READ,       4, 1, 1, 0};
            8'h0B: c = '{FL_READ,       3, 1, 1, 8};
            8'h0C: c = '{FL_READ,       4, 1, 1, 8};
            8'h3B: c = '{FL_READ,       3, 1, 2, 8};
            8'h3C: c = '{FL_READ,       4, 1, 2, 8};
            8'hBB: c = '{FL_READ,       3, 2, 2, 4};
            8'hBC: c = '{FL_READ,       4, 2, 2, 4};
            8'h6B: c = '{FL_READ,       3, 1, 4, 8};
            8'h6C: c = '{FL_READ,       4, 1, 4, 8};
            8'hEB: c = '{FL_READ,       3, 4, 4, 6};
            8'hEC: c = '{FL_READ,       4, 4, 4, 6};
            8'h02: c = '{FL_PROG,       3, 1, 1, 0};
            8'h12: c = '{FL_PROG,       4, 1, 1, 0};
            8'hA2: c = '{FL_PROG,       3, 1, 2, 0};
            8'hD2: c = '{FL_PROG,       3, 2, 2, 0};
            8'h32: c = '{FL_PROG,       3, 1, 4, 0};
            8'h34: c = '{FL_PROG,       4, 1, 4, 0};
            8'h38: c = '{FL_PROG,       3, 4, 4, 0};
            8'h3E: c = '{FL_PROG,       4, 4, 4, 0};
            8'h20: c = '{FL_ERASE_4K,   3, 1, 1, 0};
            8'h21: c = '{FL_ERASE_4K,   4, 1, 1, 0};
            8'hD8: c = '{FL_ERASE_64K,  3, 1, 1, 0};
            8'hC7: c = '{FL_ERASE_ALL,  0, 1, 1, 0};
            8'h35: c = '{FL_QPI_ON,     0, 1, 1, 0};
            8'hF5: c = '{FL_QPI_OFF,    0, 1, 1, 0};
            default: c = '{FL_NONE,     0, 1, 1, 0};
        endcase
        if (qpi) begin
            c.addr_lanes = 4;
            c.data_lanes = 4;
        end
        return c;
    endfunction

    virtual task run_phase(uvm_phase phase);
        release_bus();
        forever begin
            @(negedge vif.cs_n);
            pending = FL_NONE;
            pend_data.delete();
            fork
                begin
                    if (cfg.device == FLASH_MODEL)
                        serve_flash();
                    else
                        serve_generic();
                end
                @(posedge vif.cs_n);
            join_any
            disable fork;
            release_bus();
            commit();
        end
    endtask

    function void release_bus();
        vif.dev_oe <= 4'h0;
    endfunction

    // Pin level tasks. The sampling edge is the rising one when CPOL equals CPHA.
    task sample_edge();
        do @(vif.sclk);
        while (vif.sclk !== (cfg.cpol == cfg.cpha));
    endtask

    task shift_edge();
        do @(vif.sclk);
        while (vif.sclk !== (cfg.cpol != cfg.cpha));
    endtask

    task receive(int unsigned lanes, int unsigned bits, output bit [31:0] value);
        bit [3:0] beat;
        value = '0;
        for (int unsigned i = 0; i < bits; i += lanes) begin
            sample_edge();
            beat = vif.bus & ((1 << lanes) - 1);
            if (cfg.lsb_first)
                value |= 32'(beat) << i;
            else
                value = (value << lanes) | beat;
        end
    endtask

    task send_byte(int unsigned lanes, bit [7:0] value);
        bit [3:0] beat;
        for (int unsigned i = 0; i < 8; i += lanes) begin
            beat = cfg.lsb_first ? (value >> i) : (value >> (8 - lanes - i));
            beat &= (1 << lanes) - 1;
            shift_edge();
            if (lanes == 1) begin
                vif.dev_o  <= #(cfg.t_out) {2'b00, beat[0], 1'b0};
                vif.dev_oe <= #(cfg.t_out) 4'b0010;
            end else begin
                vif.dev_o  <= #(cfg.t_out) beat;
                vif.dev_oe <= #(cfg.t_out) (lanes == 2) ? 4'b0011 : 4'b1111;
            end
        end
    endtask

    task serve_flash();
        bit [31:0]  value, addr;
        flash_cmd_t c;
        receive(qpi ? 4 : 1, 8, value);
        num_commands++;
        c    = decode(value[7:0]);
        addr = '0;
        if (c.op == FL_NONE)
            `uvm_error("FLASH", $sformatf("unknown opcode %02h", value[7:0]))
        else if (is_busy() && c.op != FL_RDSR) begin
            `uvm_error("FLASH", $sformatf("opcode %02h while the flash is busy", value[7:0]))
            c.op = FL_NONE;
        end
        if (c.op != FL_NONE && c.addr_bytes != 0)
            receive(c.addr_lanes, 8 * c.addr_bytes, addr);
        repeat (c.dummy)
            sample_edge();

        case (c.op)
            FL_RDSR: forever
                send_byte(c.data_lanes, {6'b0, wel, is_busy()});
            FL_RDID:
                for (int i = 0; 1; i = (i + 1) % 3)
                    send_byte(c.data_lanes, cfg.jedec_id[8 * (2 - i) +: 8]);
            FL_READ: forever begin
                send_byte(c.data_lanes, peek(addr));
                addr++;
            end
            FL_PROG: begin
                pending   = FL_PROG;
                pend_addr = addr;
                forever begin
                    receive(c.data_lanes, 8, value);
                    pend_data.push_back(value[7:0]);
                end
            end
            default: begin
                pending   = c.op;
                pend_addr = addr;
            end
        endcase
        wait (0);                       // idle until chip select rises
    endtask

    task serve_generic();
        #(cfg.t_out);
        drive_random();
        forever begin
            shift_edge();
            #(cfg.t_out);
            drive_random();
        end
    endtask

    function void drive_random();
        vif.dev_o  <= $urandom();
        vif.dev_oe <= ~vif.ctl_oe;
    endfunction

    // Writes and erases start when chip select rises.
    function void commit();
        bit [31:0] base;
        case (pending)
            FL_WREN:    wel = 1;
            FL_WRDI:    wel = 0;
            FL_QPI_ON:  qpi = 1;
            FL_QPI_OFF: qpi = 0;
            FL_PROG, FL_ERASE_4K, FL_ERASE_64K, FL_ERASE_ALL: begin
                if (!wel) begin
                    `uvm_info("FLASH", "write ignored: write enable is not set", UVM_MEDIUM)
                    return;
                end
                wel = 0;
                if (pending == FL_PROG) begin
                    // The address wraps inside the page and only 1 -> 0 is possible.
                    foreach (pend_data[i]) begin
                        base = {pend_addr[31:8], 8'(pend_addr[7:0] + i)};
                        mem[base] = peek(base) & pend_data[i];
                    end
                    busy_until = $realtime + cfg.t_prog;
                end else begin
                    erase(pending, pend_addr);
                    busy_until = $realtime + cfg.t_erase;
                end
            end
            default: ;
        endcase
    endfunction

    function void erase(flash_op_e op, bit [31:0] addr);
        bit [31:0] size = (op == FL_ERASE_4K) ? 32'h1000 : 32'h1_0000;
        bit [31:0] gone[$];
        if (op == FL_ERASE_ALL) begin
            mem.delete();
            return;
        end
        foreach (mem[a])
            if ((a & ~(size - 1)) == (addr & ~(size - 1)))
                gone.push_back(a);
        foreach (gone[i])
            mem.delete(gone[i]);
    endfunction

endclass
