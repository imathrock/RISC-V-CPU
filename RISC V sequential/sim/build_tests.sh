#!/usr/bin/env bash
# Build riscv-tests (rv32ui + rv32um) into tests/*.hex. Run inside WSL:
#   wsl bash build_tests.sh
set -euo pipefail
cd "$(dirname "$0")"

WORDS=1024
CC=riscv64-unknown-elf-gcc
CFLAGS="-mabi=ilp32 -nostdlib -nostartfiles -T env/link.ld -Ienv -Iriscv-tests/isa/macros/scalar"
SKIP="fence_i ma_data"

[ -d riscv-tests ] || git clone -q --depth 1 https://github.com/riscv-software-src/riscv-tests.git
mkdir -p build tests
rm -f tests/*.hex

for suite in rv32ui rv32um; do
    march=rv32i; [ $suite = rv32um ] && march=rv32im
    for src in riscv-tests/isa/$suite/*.S; do
        t=$(basename "$src" .S)
        [[ " $SKIP " == *" $t "* ]] && continue
        out=build/$suite-$t
        $CC -march=$march $CFLAGS -o $out.elf "$src"
        riscv64-unknown-elf-objdump -d $out.elf > $out.dump
        riscv64-unknown-elf-objcopy -O binary $out.elf $out.bin
        python3 env/bin2hex.py $out.bin tests/$suite-$t.hex $WORDS
    done
done
echo "built $(ls tests/*.hex | wc -l) tests"
