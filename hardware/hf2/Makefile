YOSYS ?= yosys
PNR ?= nextpnr-ice40
PACK ?= icepack
PYTHON ?= python3
SCULTA ?= sculta
RTL = rtl/phase_input.sv rtl/theta_mu.sv rtl/hf2.sv
.PHONY: test fpga physical cad
build:
	mkdir -p build
test: | build
	iverilog -g2012 -s tb -s sweep -o build/tb $(RTL) verification/tb.sv
	vvp build/tb
build/hf2.json: $(RTL) | build
	$(YOSYS) -p 'read_verilog -sv $(RTL); synth_ice40 -top hf2 -json $@; check -assert; write_verilog -noattr build/gates.v' > build/yosys.log
build/hf2.asc: build/hf2.json fpga/icebreaker.pcf
	$(PNR) --up5k --package sg48 --pcf fpga/icebreaker.pcf --freq 12 --seed 42 --json $< --asc $@ --report build/timing.json > build/route.log 2>&1
fpga: build/hf2.asc
	$(PACK) $< build/hf2.bin
physical: | build
	$(PYTHON) process/electrodes.py
cad: physical
	$(SCULTA) eval --strict --scene -o process/HF2.glb --render process/HF2.png --size 1400 --view iso process/HF2.sculta
	$(SCULTA) eval --strict --scene -o process/HF2-stack.glb process/HF2-stack.sculta
CELLS ?= $(shell yosys-config --datdir)/ice40/cells_sim.v
.PHONY: gates spice
gates: build/hf2.json
	iverilog -g2012 -DGATES -DNO_ICE40_DEFAULT_ASSIGNMENTS -s tb -o build/gate_tb $(CELLS) build/gates.v verification/tb.sv
	vvp build/gate_tb
spice:
	ngspice -b process/driver.cir
