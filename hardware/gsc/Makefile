YOSYS ?= yosys
PNR ?= nextpnr-ice40
PACK ?= icepack
SCULTA ?= sculta
KICAD ?= kicad-cli
.PHONY: test full fpga check cad software
build:
	mkdir -p build
software: | build
	node --test test/link.test.mjs
	node host/gsc.mjs compile examples/locate.gsl build/check.gsa
	node host/gsc.mjs asm build/check.gsa build/check.gvm
	cmp build/check.gsa examples/locate.gsa
	cmp build/check.gvm examples/locate.gvm
test: software
	iverilog -g2012 -s tb -o build/tb rtl/gsc.sv test/modem.sv
	vvp build/tb
full: software
	iverilog -g2012 -s tb -Ptb.PERIOD=12000 -o build/full rtl/gsc.sv test/modem.sv
	vvp build/full
fpga: | build
	$(YOSYS) -p 'read_verilog -sv rtl/gsc.sv; synth_ice40 -top gsc -json build/gsc.json; check -assert'
	$(PNR) --up5k --package sg48 --pcf fpga/icebreaker.pcf --freq 12 --seed 42 --json build/gsc.json --asc build/gsc.asc --report build/timing.json
	$(PACK) build/gsc.asc build/gsc.bin
check: | build
	$(KICAD) pcb drc board/GSC-Coil.kicad_pcb --all-track-errors --severity-all --exit-code-violations --format json -o build/drc.json
cad: | build
	$(SCULTA) eval --strict --scene -o build/coil.glb --render build/coil.png --size 1050 --view iso board/coil.sculta
