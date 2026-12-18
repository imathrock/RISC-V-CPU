#!/usr/bin/env bash
# Build demo.hex from demo.S. Run inside WSL: wsl bash demo/build.sh
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p build
riscv64-unknown-elf-gcc -march=rv32i -mabi=ilp32 -nostdlib -nostartfiles -T ../../sim/env/link.ld -o build/demo.elf demo.S
riscv64-unknown-elf-objdump -d build/demo.elf > build/demo.dump
riscv64-unknown-elf-objcopy -O binary build/demo.elf build/demo.bin
python3 ../../sim/env/bin2hex.py build/demo.bin demo.hex 1024
