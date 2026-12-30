`timescale 1ns/1ps

package qspi_env_pkg;

    import uvm_pkg::*;
    import apb_pkg::*;
    import spi_flash_pkg::*;
    import qspi_ral_pkg::*;
    `include "uvm_macros.svh"

    localparam int unsigned FIFO_DEPTH = 16;
    localparam int unsigned NUM_CS     = 1;
    localparam realtime     T_SERIAL   = 4ns;       // period of i_clk_serial in tb_top
    localparam realtime     T_TOL      = 0.05ns;

    localparam bit [15:0] A_CTRL     = 16'h0000;
    localparam bit [15:0] A_CLKDIV   = 16'h0004;
    localparam bit [15:0] A_FRAME    = 16'h0008;
    localparam bit [15:0] A_XIP_CFG  = 16'h000C;
    localparam bit [15:0] A_XIP_MODE = 16'h0010;
    localparam bit [15:0] A_CMD      = 16'h0014;
    localparam bit [15:0] A_ADDR     = 16'h0018;
    localparam bit [15:0] A_LEN      = 16'h001C;
    localparam bit [15:0] A_STS      = 16'h0020;
    localparam bit [15:0] A_IRQ_RAW  = 16'h0024;
    localparam bit [15:0] A_IRQ_EN   = 16'h0028;
    localparam bit [15:0] A_IRQ_INJ  = 16'h002C;
    localparam bit [15:0] A_IRQ_STS  = 16'h0030;
    localparam bit [15:0] A_CS_CFG   = 16'h0034;
    localparam bit [15:0] A_ID       = 16'h0038;
    localparam bit [15:0] A_IO_CFG   = 16'h0060;
    localparam bit [15:0] A_FIFO_THR = 16'h0064;
    localparam bit [15:0] A_FIFO_LVL = 16'h0068;
    localparam bit [15:0] A_DMA      = 16'h006C;
    localparam bit [15:0] A_TX_FIFO  = 16'h1000;
    localparam bit [15:0] A_RX_FIFO  = 16'h1004;
    localparam bit [15:0] A_TGT_HEAD = 16'h1008;

    // Bits that software can write and read back. qspi_cmd.start reads 0.
    const bit [31:0] RW_MASK [bit [15:0]] = '{
        A_CTRL:     32'h0000_001F,
        A_CLKDIV:   32'h0000_FFFF,
        A_FRAME:    32'h0000_003F,
        A_XIP_CFG:  32'h1FFF_FF01,
        A_XIP_MODE: 32'h0000_1FFF,
        A_CMD:      32'h00FF_FFFF,
        A_ADDR:     32'hFFFF_FFFF,
        A_LEN:      32'h0000_FFFF,
        A_IRQ_EN:   32'h0000_003F,
        A_IRQ_INJ:  32'h0000_003F,
        A_CS_CFG:   32'h0FFF_FFFF,
        A_IO_CFG:   32'h0000_010F,
        A_FIFO_THR: 32'hFFFF_FFFF,
        A_DMA:      32'h0000_0003
    };

    `include "qspi_cmd_item.svh"
    `include "qspi_scoreboard.svh"
    `include "qspi_coverage.svh"
    `include "qspi_vsequencer.svh"
    `include "qspi_env.svh"

endpackage
