# QSPI Controller Verification

A UVM 1.2 environment that verifies an open-source QSPI controller as a complete IP. Commands are programmed through APB, and a model of a serial flash answers on the SPI pins.

The design is [017_QSPI_Controller](https://github.com/nguyenquanicd/017_QSPI_Controller) by Nguyen Hung Quan (Apache License 2.0). It is not part of this repository; `sim/get_rtl.sh` downloads the verified version. This repository contains the testbench only.

Covered: the controller role with commands started through APB. Not covered: AXI memory-mapped read (XIP), the target role and DMA.

## What Is Checked

| Area | Checks |
|---|---|
| Registers | Reset values of 19 registers and bit-bash of the read/write registers, with a UVM register model (RAL) |
| SPI formats | 1-1-1, 1-1-2, 1-2-2, 1-1-4, 1-4-4 and 4-4-4, SPI modes 0 to 3, both bit orders |
| Commands | Opcode, 0, 3 or 4 address bytes, mode bits, dummy cycles, data; words of 4 to 32 bits; send and receive at the same time |
| Flash use | Erase, program, read, status, write protection, page wrap, QPI mode |
| Timing | Chip select setup, hold and high time, delayed input sampling |
| FIFO | Levels, flags, underflow, overflow, SCLK wait |
| Errors | Illegal commands, start while busy, wrong APB accesses |
| Interrupts | Flags, enable, write-one-to-clear, level conditions, injection |

The [verification plan](docs/VERIFICATION_PLAN.md) links the requirements of the specification to tests, checks and coverage.

## Architecture

```text
qspi_*_test
  virtual sequences -> virtual sequencer
  qspi_env
    register model (RAL) <- predictor <-+
    apb_agent                           |
      sequencer -> driver -> apb_if -> DUT -> spi_flash_if -> flash model
      monitor  <------------ apb_if           spi_flash_if -> SPI monitor
        +-> predictor, scoreboard, coverage                       |
    scoreboard (reference model) <- APB transfers, SPI frames  <--+
  qspi_sva
```

- The scoreboard sees only the APB transfers and the pins. It predicts each frame bit by bit from the register writes.
- The flash model has its own command table, so a wrong opcode, address or lane count also shows as wrong data.
- A second mode of the flash agent answers with random data, for commands that no flash has.

## Files

```text
vip/apb/        apb_if, item, driver, monitor, agent, access sequence
vip/spi_flash/  spi_flash_if, frame item, monitor, flash model, agent
ral/            registers, register block, APB adapter
env/            command item, scoreboard, coverage, virtual sequencer, environment
seq/            virtual sequences: registers, flash, words, errors, interrupts, random, reset
tests/          base test and ten tests
tb/             tb_top.sv, qspi_sva.sv
sim/            get_rtl.sh, filelist.f, run_xrun.sh, eda_testbench.sv
docs/           VERIFICATION_PLAN.md
```

## Tests

| Test | Purpose |
|---|---|
| `qspi_reg_test` | Reset values, bit-bash, and unused addresses |
| `qspi_smoke_test` | Flash ID, erase, program and read back |
| `qspi_flash_test` | Program and read in all formats, page wrap, write protection, QPI |
| `qspi_word_test` | Words of 4 to 32 bits in all SPI modes, back-to-back commands |
| `qspi_error_test` | APB errors, FIFO limits, underflow, overflow, illegal commands |
| `qspi_irq_test` | Interrupt enable, clear, injection and levels |
| `qspi_delay_test` | Board delay with delayed sampling |
| `qspi_random_test` | Random commands, number set by `+NUM_ITEMS=<n>` (400) |
| `qspi_reset_test` | Reset during commands |
| `qspi_full_test` | All of the above except reset, in one run (default) |

## Run

With Cadence Xcelium:

```bash
cd sim
bash get_rtl.sh
bash run_xrun.sh full 1
```

On EDA Playground: select UVM 1.2 and Xcelium, paste `sim/eda_testbench.sv` into `testbench.sv`, upload the other files as tabs, and use the run options `-access +rw -coverage functional +UVM_TESTNAME=qspi_full_test`. Without `-coverage functional` the coverage is reported as 0%.

## Results

Cadence Xcelium 25.03 on EDA Playground, December 30, 2026:

| Test | Seed | SPI frames | APB transfers | UVM errors | Functional coverage |
|---|---:|---:|---:|---:|---:|
| full | 1 | 1404 | 26999 | 0 | 100% |
| full | 2 | 1411 | 27115 | 0 | 100% |
| full | 3 | 1417 | 29538 | 0 | 100% |
| random, 2000 commands | 4 | 2000 | 57733 | 0 | 66.9% |
| reset | 1 | 159 | 1621 | 0 | 34.6% |

The random and reset tests do not aim at full coverage. The other tests ran as part of the full test. Code coverage was not collected.

### Injected Faults

Fourteen faults were put into a copy of the RTL, one at a time. The full test failed for each one.

| # | Fault | Found by |
|---:|---|---|
| 1 | Two-lane data bits swapped | Scoreboard (frame) |
| 2 | 4-byte address sent as 3 bytes | Scoreboard (frame), flash data |
| 3 | One dummy cycle missing | Scoreboard (frame, RX data) |
| 4 | Chip select hold time ignored | Scoreboard (timing) |
| 5 | Received bytes stored in the wrong order | Scoreboard (RX data), flash data |
| 6 | RX overflow not reported | Sequence timeout |
| 7 | Interrupt enable ignored | Scoreboard (interrupt) |
| 8 | Write to a full TX FIFO not refused | Scoreboard (PSLVERR, level) |
| 9 | Role change while busy not reported | Scoreboard (interrupt) |
| 10 | Start while busy not reported | Scoreboard (interrupt) |
| 11 | Chip select high time ignored | Scoreboard (timing) |
| 12 | Input delay limited to 7 clocks | Scoreboard (timing, RX data) |
| 13 | RX level interrupt one word late | Scoreboard (interrupt) |
| 14 | IO0 driven during dummy cycles | Scoreboard (output enable) |

No difference between the RTL and the specification was found in the covered features.
