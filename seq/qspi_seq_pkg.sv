`timescale 1ns/1ps

package qspi_seq_pkg;

    import uvm_pkg::*;
    import apb_pkg::*;
    import spi_flash_pkg::*;
    import qspi_ral_pkg::*;
    import qspi_env_pkg::*;
    `include "uvm_macros.svh"

    `include "qspi_base_vseq.svh"
    `include "qspi_flash_base_vseq.svh"
    `include "qspi_reg_vseq.svh"
    `include "qspi_flash_vseq.svh"
    `include "qspi_error_vseq.svh"
    `include "qspi_irq_vseq.svh"
    `include "qspi_spi_vseq.svh"

endpackage
