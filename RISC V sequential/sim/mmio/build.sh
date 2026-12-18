#!/usr/bin/env bash
# Build mmio.hex from mmio.S. Run inside WSL: wsl bash mmio/build.sh
set -euo pipefail
cd "$(dirname "$0")"
riscv64-unknown-elf-gcc -march=rv32i -mabi=ilp32 -nostdlib -nostartfiles -T ../env/link.ld -o ../build/mmio.elf mmio.S
riscv64-unknown-elf-objdump -d ../build/mmio.elf > ../build/mmio.dump
riscv64-unknown-elf-objcopy -O binary ../build/mmio.elf ../build/mmio.bin
python3 ../env/bin2hex.py ../build/mmio.bin mmio.hex 1024
