`timescale 1ns/1ps

// Reset and interrupt pin.
interface qspi_irq_if (input logic clk);

    logic rst_n;
    logic irq;

    clocking mon_cb @(posedge clk);
        default input #1step;
        input irq;
    endclocking

endinterface
