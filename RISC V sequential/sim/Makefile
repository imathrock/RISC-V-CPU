.PHONY: test ref tests trace mmio mmio-hex

test:            ## your CPU (cpu.f); filter with T="add lw"
	bash run_tests.sh cpu $(T)

ref:             ## reference model (ref.f)
	bash run_tests.sh ref $(T)

tests:           ## rebuild tests/*.hex from riscv-tests (needs WSL toolchain)
	wsl bash build_tests.sh

trace:           ## reference-model trace of one test: make trace T=add
	iverilog -g2012 -o build/sim_ref -c ref.f tb_cpu.sv
	vvp -n build/sim_ref +hex=tests/rv32ui-$(T).hex +trace > build/$(T).ref.trace; grep -E "^(PASS|FAIL|TIMEOUT)" build/$(T).ref.trace

mmio:            ## memory-mapped I/O test on soc (soc.f, mmio/mmio.hex)
	iverilog -g2012 -o build/sim_soc -c soc.f tb_soc.sv
	vvp -n build/sim_soc

mmio-hex:        ## rebuild mmio/mmio.hex from mmio/mmio.S (WSL toolchain)
	wsl bash mmio/build.sh
