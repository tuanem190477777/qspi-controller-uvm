#!/usr/bin/env bash
# Fetches the design under test into ../rtl. It is not part of this repository.
# Author of the RTL: Nguyen Hung Quan (nguyenquanicd), Apache-2.0.
# RTL_BASE can point to local copies of the three repositories.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"

BASE="${RTL_BASE:-https://github.com/nguyenquanicd}"
OUT=../rtl

# fetch <repository> <commit> <folder in the repository> <folder in rtl>
fetch() {
  local tmp
  tmp="$(mktemp -d)"
  git -C "$tmp" init -q
  git -C "$tmp" fetch -q --depth 1 "$BASE/$1" "$2"
  git -C "$tmp" -c core.autocrlf=false checkout -q FETCH_HEAD
  mkdir -p "$OUT/$4"
  cp -r "$tmp/$3/." "$OUT/$4/"
  cp "$tmp/LICENSE" "$OUT/$4/LICENSE"
  rm -rf "$tmp"
  echo "$1 @ $2 -> rtl/$4"
}

fetch 017_QSPI_Controller  b99d076c7b95de89cef20715a72f25cf7ce44825 rtl        qspi
fetch 001_AsyncGrayFIFO    2bac4392cb94602ca4c3a3d1eb478b71a13cfb05 rtl        async_fifo
fetch VLSIT_OPEN_IP_CORE   d1256ad5818018479200169dda69f07ef2c10fb4 000_Common common
