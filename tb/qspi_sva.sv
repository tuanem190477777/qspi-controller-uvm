`timescale 1ns/1ps

// Assertions on the pins of the DUT. cpol and cpha are the mode of the next command.
module qspi_sva
    import uvm_pkg::*;
(
    input logic       clk_apb,
    input logic       clk_serial,
    input logic       rst_n,
    input logic       psel,
    input logic       penable,
    input logic       pwrite,
    input logic       pready,
    input logic       pslverr,
    input logic [31:0] prdata,
    input logic       irq,
    input logic       sclk,
    input logic       cs_n,
    input logic [3:0] io_o,
    input logic [3:0] io_oe,
    input logic       cpol,
    input logic       cpha
);
    `include "uvm_macros.svh"

    `define QSPI_ASSERT(NAME, CLK, PROP, MSG) \
        NAME: assert property (@(posedge CLK) disable iff (!rst_n) PROP) \
              else `uvm_error("SVA", {`"NAME: `", MSG}) \
        C_``NAME: cover property (@(posedge CLK) disable iff (!rst_n) PROP);

    // APB response
    `QSPI_ASSERT(A_APB_READY,  clk_apb, (psel && penable |-> ##[0:16] pready),
                 "no PREADY within 16 clocks")
    `QSPI_ASSERT(A_APB_KNOWN,  clk_apb, (psel && penable |-> !$isunknown({pready, pslverr})),
                 "PREADY or PSLVERR is unknown")
    `QSPI_ASSERT(A_APB_RDATA,  clk_apb,
                 (psel && penable && pready && !pwrite && !pslverr |-> !$isunknown(prdata)),
                 "read data is unknown")
    `QSPI_ASSERT(A_IRQ_KNOWN,  clk_apb, (1'b1 |-> !$isunknown(irq)), "the interrupt is unknown")

    // SPI pins, all driven from flops of clk_serial
    `QSPI_ASSERT(A_PIN_KNOWN,  clk_serial, (1'b1 |-> !$isunknown({sclk, cs_n, io_oe})),
                 "SCLK, chip select or output enable is unknown")
    `QSPI_ASSERT(A_OE_IDLE,    clk_serial, (cs_n |-> io_oe == 4'b0000),
                 "a line is driven while chip select is high")
    `QSPI_ASSERT(A_OE_LANES,   clk_serial,
                 (!cs_n |-> io_oe inside {4'b0000, 4'b0001, 4'b0011, 4'b1111}),
                 "the output enable is not 0, 1, 2 or 4 lanes")
    `QSPI_ASSERT(A_CS_FALL,    clk_serial, ($fell(cs_n) |-> sclk == cpol && $stable(sclk)),
                 "SCLK is not at CPOL when chip select falls")
    `QSPI_ASSERT(A_CS_RISE,    clk_serial, ($rose(cs_n) |-> sclk == cpol && $stable(sclk)),
                 "SCLK is not at CPOL when chip select rises")
    `QSPI_ASSERT(A_CS_HIGH,    clk_serial, ($rose(cs_n) |-> cs_n [*5]),
                 "chip select is high for less than 5 clocks")
    `QSPI_ASSERT(A_DATA_HOLD,  clk_serial,
                 (!cs_n && $changed(sclk) && sclk == (cpol == cpha) |-> $stable({io_o, io_oe})),
                 "data or output enable changes on the sampling edge")

    // Reset acts without a clock.
    always @(negedge rst_n)
        #1 if (!rst_n && (cs_n !== 1'b1 || io_oe !== 4'b0000 || irq !== 1'b0))
            `uvm_error("SVA", "chip select, output enable or interrupt is active in reset")

endmodule
