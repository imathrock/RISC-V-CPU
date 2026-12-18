# CPU test harness

Runs the official [riscv-tests](https://github.com/riscv-software-src/riscv-tests) (rv32ui + rv32um, 48 tests) against the CPU.

```bash
make test               # your CPU (sources in cpu.f)
make test T="add lw"    # only tests whose name contains add or lw
make ref                # behavioural reference model, should be 48/48
make trace T=add        # reference trace: pc, instr, rd write per instruction -> build/add.ref.trace
make tests              # rebuild tests/*.hex (WSL: gcc-riscv64-unknown-elf)
```

Add `+vcd` to a `vvp` run for a waveform (`tb_cpu.vcd`).

## Contract with the CPU

- Top module `cpu` with ports `clk` and `rst` (active high); the I/O bus ports can stay unconnected. PC resets to `0x0`.
- Word-wide memory (`logic [31:0] mem [0:N-1]`, N >= 1024) reachable at `dut.mem.mem`.
  Change `IMEM_PATH` in `cpu.f` if the instance has another name.
  For separate instruction and data memories, set `IMEM_PATH` and `DMEM_PATH` and add `+define+SPLIT_MEM`.
- The harness loads the hex image into memory before reset is released, so `memory.v` needs no init file for simulation.
- A test passes when the program stores `1` to address `0xFFC` (`tohost`), and fails with `(test_number << 1) | 1`.
  The failing test number maps to a `test_N` label in `build/<suite>-<name>.dump`.

## Layout

- `env/`: minimal test environment (no CSRs or traps), linker script at `0x0`, bin -> hex converter.
- `ref/rv32_ref.sv`: behavioural RV32IM model, one instruction per clock. Verification only.
- `tests/`: prebuilt hex images, compiled from riscv-tests (BSD-3-Clause, Copyright (c) 2012-2015, The Regents of the University of California).

## Memory-mapped I/O test

`make mmio` runs `mmio/mmio.S` on `soc` (CPU + `IO/io.v`), loading `mmio/mmio.hex` through the `INIT_FILE` parameter.
It checks LEDR/HEX writes, SW/KEY/CYCLE reads, `lb` sign extension on an I/O read, and that I/O stores leave RAM alone.
`make mmio-hex` rebuilds the hex (WSL toolchain).
