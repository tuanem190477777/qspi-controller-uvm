#!/usr/bin/env bash
# Usage: bash run_xrun.sh [smoke|reg|flash|word|error|irq|delay|random|reset|full] [seed] [more xrun options]
# Example: bash run_xrun.sh random 5 +NUM_ITEMS=2000
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"

TEST="${1:-full}"
SEED="${2:-1}"

xrun -64bit -sv -uvm -access +rwc -timescale 1ns/1ps -coverage all -covoverwrite \
  -seed "$SEED" -f filelist.f -top tb_top \
  +UVM_TESTNAME="qspi_${TEST}_test" \
  -l "${TEST}_${SEED}.log" "${@:3}"
