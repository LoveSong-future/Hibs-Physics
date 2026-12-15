.PHONY: test gates map physical check-libs
YOSYS ?= yosys
PYTHON ?= python3
PLATFORM_URL := https://raw.githubusercontent.com/The-OpenROAD-Project/OpenROAD-flow-scripts/bc59811f9891c015e7e1e06a56385e7c12da950d/flow/platforms/sky130hd

build:
	mkdir -p build

test: | build
	iverilog -g2012 -s server_tb -o build/rtl ../rtl/plaquette.sv rtl/hf1s.sv rtl/server_tb.sv
	vvp build/rtl

gates: | build
	iverilog -g2012 -s server_tb -o build/gates verification/sim_cells.v asic/hf1s_mapped.v rtl/server_tb.sv
	vvp build/gates

build/hd.lib: | build
	curl -fLsS --retry 2 "$(PLATFORM_URL)/lib/sky130_fd_sc_hd__tt_025C_1v80.lib" -o $@
build/hd.lef: | build
	curl -fLsS --retry 2 "$(PLATFORM_URL)/lef/sky130_fd_sc_hd_merged.lef" -o $@
build/hd.gds: | build
	curl -fLsS --retry 2 "$(PLATFORM_URL)/gds/sky130_fd_sc_hd.gds" -o $@

check-libs: build/hd.lib build/hd.lef build/hd.gds
	shasum -a 256 -c asic/inputs.sha256

map: check-libs
	$(YOSYS) -s asic/synth.ys
	iverilog -g2012 -s server_tb -o build/remapped verification/sim_cells.v build/hf1s_mapped.v rtl/server_tb.sv
	vvp build/remapped

physical: map
	$(PYTHON) asic/preplace.py
	cp build/hf1s_mapped.v asic/hf1s_mapped.v
