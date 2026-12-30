`timescale 1ns/1ps

// SPI bus between the controller and the flash. The flash drives its own pins;
// round_trip delays the data on the way back to the controller.
interface spi_flash_if;

    logic       sclk;
    logic       cs_n;
    logic [3:0] ctl_o;
    logic [3:0] ctl_oe;
    logic [3:0] ctl_i;
    logic [3:0] dev_o  = 4'h0;
    logic [3:0] dev_oe = 4'h0;

    realtime    round_trip = 0;

    // Mode of the next command, set by the test for the assertions.
    bit         cpol;
    bit         cpha;

    logic [3:0] bus;                    // value on the board, 1 when nobody drives

    always_comb
        for (int i = 0; i < 4; i++)
            bus[i] = ctl_oe[i] ? ctl_o[i] : (dev_oe[i] ? dev_o[i] : 1'b1);

    always @(bus)
        ctl_i <= #(round_trip) bus;

endinterface
