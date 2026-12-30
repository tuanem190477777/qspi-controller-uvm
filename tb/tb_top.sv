`timescale 1ns/1ps

module tb_top;

    import uvm_pkg::*;
    import qspi_env_pkg::*;
    import qspi_test_pkg::*;

    // Three unrelated clocks
    logic clk_apb    = 1'b0;
    logic clk_axi    = 1'b0;
    logic clk_serial = 1'b0;
    always #5     clk_apb    = ~clk_apb;            // 100 MHz
    always #3.1   clk_axi    = ~clk_axi;
    initial begin
        #1.3;
        forever #(T_SERIAL / 2) clk_serial = ~clk_serial;   // 250 MHz
    end

    qspi_irq_if  irq_if (.clk(clk_apb));
    apb_if       apb    (.clk(clk_apb), .rst_n(irq_if.rst_n));
    spi_flash_if spi    ();

    m_qspi #(
        .PARA_NUM_CS     (NUM_CS),
        .PARA_FIFO_DEPTH (FIFO_DEPTH)
    ) dut (
        .i_clk_apb       (clk_apb),
        .i_rst_n_apb     (irq_if.rst_n),
        .i_clk_axi       (clk_axi),
        .i_rst_n_axi     (irq_if.rst_n),
        .i_clk_serial    (clk_serial),
        .i_rst_n_serial  (irq_if.rst_n),
        .i_scan_mode     (1'b0),
        .i_clk_scan      (1'b0),
        .i_rst_n_scan    (1'b1),

        .i_apb_psel      (apb.psel),
        .i_apb_penable   (apb.penable),
        .i_apb_pwrite    (apb.pwrite),
        .i_apb_paddr     (apb.paddr),
        .i_apb_pwdata    (apb.pwdata),
        .i_apb_pstrb     (apb.pstrb),
        .i_apb_pprot     (apb.pprot),
        .o_apb_pready    (apb.pready),
        .o_apb_prdata    (apb.prdata),
        .o_apb_pslverr   (apb.pslverr),

        // The memory-mapped read port is not verified here.
        .i_axi_awaddr    ('0),
        .i_axi_awid      ('0),
        .i_axi_awlen     ('0),
        .i_axi_awsize    ('0),
        .i_axi_awburst   ('0),
        .i_axi_awlock    ('0),
        .i_axi_awcache   ('0),
        .i_axi_awprot    ('0),
        .i_axi_awqos     ('0),
        .i_axi_awregion  ('0),
        .i_axi_awvalid   (1'b0),
        .o_axi_awready   (),
        .i_axi_wdata     ('0),
        .i_axi_wstrb     ('0),
        .i_axi_wlast     (1'b0),
        .i_axi_wvalid    (1'b0),
        .o_axi_wready    (),
        .o_axi_bid       (),
        .o_axi_bresp     (),
        .o_axi_bvalid    (),
        .i_axi_bready    (1'b1),
        .i_axi_araddr    ('0),
        .i_axi_arid      ('0),
        .i_axi_arlen     ('0),
        .i_axi_arsize    ('0),
        .i_axi_arburst   ('0),
        .i_axi_arlock    ('0),
        .i_axi_arcache   ('0),
        .i_axi_arprot    ('0),
        .i_axi_arqos     ('0),
        .i_axi_arregion  ('0),
        .i_axi_arvalid   (1'b0),
        .o_axi_arready   (),
        .o_axi_rid       (),
        .o_axi_rdata     (),
        .o_axi_rresp     (),
        .o_axi_rlast     (),
        .o_axi_rvalid    (),
        .i_axi_rready    (1'b1),

        .o_clk_spi_ctrl  (spi.sclk),
        .o_spi_cs_ctrl_n (spi.cs_n),
        .i_spi_io_i      (spi.ctl_i),
        .o_spi_io_o      (spi.ctl_o),
        .o_spi_io_oe     (spi.ctl_oe),
        .i_clk_spi_tgt   (1'b0),
        .i_spi_cs_tgt_n  (1'b1),

        .o_dma_tx_req    (),
        .i_dma_tx_ack    (1'b0),
        .o_dma_rx_req    (),
        .i_dma_rx_ack    (1'b0),
        .o_int_qspi      (irq_if.irq)
    );

    qspi_sva u_sva (
        .clk_apb    (clk_apb),
        .clk_serial (clk_serial),
        .rst_n      (irq_if.rst_n),
        .psel       (apb.psel),
        .penable    (apb.penable),
        .pwrite     (apb.pwrite),
        .pready     (apb.pready),
        .pslverr    (apb.pslverr),
        .prdata     (apb.prdata),
        .irq        (irq_if.irq),
        .sclk       (spi.sclk),
        .cs_n       (spi.cs_n),
        .io_o       (spi.ctl_o),
        .io_oe      (spi.ctl_oe),
        .cpol       (spi.cpol),
        .cpha       (spi.cpha)
    );

    initial begin
        irq_if.rst_n = 1'b1;
        #2 irq_if.rst_n = 1'b0;
        #100 irq_if.rst_n = 1'b1;
    end

    initial
        if ($test$plusargs("DUMP")) begin
            $dumpfile("dump.vcd");
            $dumpvars(0, tb_top);
        end

    initial begin
        uvm_config_db #(virtual apb_if)::set(null, "*", "vif", apb);
        uvm_config_db #(virtual spi_flash_if)::set(null, "*", "vif", spi);
        uvm_config_db #(virtual qspi_irq_if)::set(null, "*", "irq_vif", irq_if);
        run_test("qspi_full_test");
    end

endmodule
