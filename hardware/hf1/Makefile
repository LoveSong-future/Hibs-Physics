SHELL = /bin/sh
.PHONY: test firmware synth cad
build:
	mkdir -p build
test: lattice pair probe | build
	iverilog -g2012 -s tb -o build/tb rtl/hf1.v rtl/tb.sv
	vvp build/tb
	$(CC) -std=c99 -Wall -Wextra -Werror firmware/test.c -o build/test
	./build/test
firmware: | build
	avr-gcc -mmcu=attiny85 -Os -Wall -Wextra -Werror firmware/main.c -o build/hf1.elf
	avr-size build/hf1.elf
	avr-objcopy -O ihex -R .eeprom build/hf1.elf firmware/hf1.hex
YOSYS ?= yosys
synth: | build
	$(YOSYS) -p 'read_verilog rtl/hf1.v; synth -noabc -top hf1; check -assert; stat; write_verilog -noattr verification/hf1_synth.v'
	iverilog -g2012 -s tb -o build/gates verification/hf1_synth.v rtl/tb.sv
	vvp build/gates
	$(YOSYS) -p 'read_verilog -sv rtl/plaquette.sv rtl/field_node.sv; synth -top field_node -flatten -noabc; check -assert; stat; write_verilog -noattr verification/field_node_synth.v'
	iverilog -g2012 -s pair_tb -o build/node verification/field_node_synth.v rtl/pair_tb.sv
	vvp build/node
	$(YOSYS) -p 'read_verilog -sv rtl/null_probe.sv; synth -top null_probe -noabc; check -assert; stat'
SCULTA ?= ../../node_modules/.bin/sculta
cad:
	for p in tray cover rack spacer carrier; do $(SCULTA) eval --strict --scene -o mechanical/$$p.3mf mechanical/$$p.sculta || exit 1; done
	$(SCULTA) eval --strict --scene -o mechanical/hf1.glb --render mechanical/hf1.png --size 1400 --view iso mechanical/hf1.sculta
	$(SCULTA) eval --strict --scene -o mechanical/assembly.glb mechanical/assembly.sculta
.PHONY: pair
pair: | build
	iverilog -g2012 -s pair_tb -o build/pair rtl/plaquette.sv rtl/field_node.sv rtl/pair_tb.sv
	vvp build/pair
.PHONY: probe
probe: | build
	iverilog -g2012 -s null_tb -o build/probe rtl/null_probe.sv rtl/null_tb.sv
	vvp build/probe
.PHONY: lattice
lattice: | build
	iverilog -g2012 -s lattice_tb -o build/lattice rtl/plaquette.sv rtl/expanded.sv rtl/lattice_tb.sv
	vvp build/lattice
.PHONY: compare
compare:
	for top in plaquette expanded; do $(YOSYS) -p "read_verilog -sv rtl/$$top.sv; synth -top $$top -flatten -noabc; check -assert; stat" || exit 1; done
	$(YOSYS) -p 'read_verilog -sv rtl/plaquette.sv rtl/expanded.sv rtl/equivalence.sv; prep -top equivalence -flatten; sat -verify -prove mismatch 0'
