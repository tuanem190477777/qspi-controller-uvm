# Verification Plan

Design: `m_qspi` of [017_QSPI_Controller](https://github.com/nguyenquanicd/017_QSPI_Controller), commit `b99d076`. The requirement numbers are those of its specification, `spec/VLSIT_QSPI_CONTROLLER_HDS.md`, section 3.

## Scope

The design is treated as a black box. It is driven through APB and observed at APB, the SPI pins and the interrupt pin.

| Area | Status |
|---|---|
| Controller role, commands started through APB | Verified |
| Registers, FIFOs, interrupts, errors, reset | Verified |
| AXI memory-mapped read (XIP) | Not covered; the AXI inputs are tied off |
| Target role | Not covered |
| DMA requests | Not covered |
| Clock domain crossing | Three unrelated clocks are used, but no metastability is modelled |

## Requirements

| Requirement | Feature | Test | Check | Coverage |
|---|---|---|---|---|
| REQ-MODE-001 | One-lane SPI | flash, word, random | Frame check, flash data compare | `cp_format` |
| REQ-MODE-003, 004, 005 | 1-1-2, 1-2-2, 1-1-4, 1-4-4 and 4-4-4 formats | flash, random | Lanes, output enable and bits in every SCLK cycle | `x_format_dir`, `x_format_order`, `x_format_addr` |
| REQ-MODE-006 | SPI modes 0 to 3 (controller) | word, random | Frame check, `A_CS_FALL`, `A_CS_RISE`, `A_DATA_HOLD` | `x_format_mode` |
| REQ-MODE-007 | Words of 4 to 32 bits, MSB or LSB first (controller) | word, random | Frame check, RX FIFO compare | `x_len_order` |
| REQ-MODE-008 | Settings are taken at the start; start while busy is refused | error | Frame check, `fl_err` | `cp_reason.not_ready` |
| REQ-MODE-012 | Delayed input sampling | delay, random | RX data with board delay, chip select hold time | `cp_delay` |
| REQ-MODE-013 | Data without opcode; illegal combinations refused | word, error, random | Frame check, no pin activity after a refusal | `cp_kind`, `cp_reason` |
| REQ-MODE-014 | Send and receive at the same time | word, error, random | Both directions of the frame | `x_kind_mode`, `cp_reason` |
| REQ-IF-001 | APB4 registers | reg, error | RAL reset and bit-bash sequences, PSLVERR prediction, `A_APB_*` | `cg_apb` |
| REQ-IF-003, REQ-FUNC-002 | Flash program and erase | smoke, flash | Read back from the flash model, status bits | `cp_dir`, `cp_addr` |
| REQ-IF-006 | FIFO levels and level interrupts | irq, all tests | FIFO model compared with every level read | `cp_tx_lvl`, `cp_rx_lvl` |
| REQ-IF-008 | SCLK waits for the FIFO, or the command ends with an error | flash, error, random | No lost word; `tx_err`, `rx_err` | `cp_wait`, `cp_result` |
| REQ-MODE-002, 009, 010, 011 | Target role | none | | |
| REQ-ARCH-001, 002, 003 | Two engines, role change, XIP routing | Only a role change while busy (error) | `fl_err` | |
| REQ-IF-002, 004, 005, REQ-FUNC-001 | AXI XIP | none | | |
| REQ-IF-007 | DMA | none | | |

## Checks

| Name in the log | What is compared |
|---|---|
| `SCB_SPI` | Every frame: number of SCLK cycles, opcode, address, mode, dummy and data bits, output enable |
| `SCB_TIME` | Chip select setup, hold and high time, against the register settings |
| `SCB_RX` | Words read from the RX FIFO against the bits seen on the pins |
| `SCB_APB` | PSLVERR of every transfer |
| `SCB_REG` | FIFO levels and FIFO flags |
| `SCB_IRQ` | Raw flags, enabled flags and the interrupt pin |
| `SCB_STS` | Busy flag |
| `SVA` | APB response, unknown values, idle pins, SCLK level at chip select edges, data hold |
| `VSEQ` | Data read back from the flash model, and the expected result of each error case |

## Exit Criteria

- Every test ends without a UVM error.
- 100% functional coverage in the full test.
- Every injected fault makes the full test fail.
