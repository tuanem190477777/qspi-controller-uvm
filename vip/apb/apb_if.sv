`timescale 1ns/1ps

interface apb_if (input logic clk, input logic rst_n);

    logic        psel;
    logic        penable;
    logic        pwrite;
    logic [15:0] paddr;
    logic [31:0] pwdata;
    logic [3:0]  pstrb;
    logic [2:0]  pprot;
    logic        pready;
    logic [31:0] prdata;
    logic        pslverr;

    clocking drv_cb @(posedge clk);
        default input #1step output #1ns;
        output psel, penable, pwrite, paddr, pwdata, pstrb, pprot;
        input  pready, prdata, pslverr;
    endclocking

    clocking mon_cb @(posedge clk);
        default input #1step;
        input psel, penable, pwrite, paddr, pwdata, pstrb, pprot;
        input pready, prdata, pslverr;
    endclocking

endinterface
