.PHONY: test synth drc
YOSYS ?= yosys
KICAD ?= kicad-cli
test:
	mkdir -p build
	iverilog -g2012 -s pocket_tb -o build/pocket ../rtl/plaquette.sv hf1p.sv tb.sv
	vvp build/pocket
synth:
	$(YOSYS) -p 'read_verilog -sv ../rtl/plaquette.sv hf1p.sv; synth -top hf1p -flatten -noabc; check -assert; stat'
drc:
	mkdir -p build
	$(KICAD) pcb drc --all-track-errors --severity-all --exit-code-violations -o build/base.rpt ../pcb/hf1.kicad_pcb
	$(KICAD) pcb drc --all-track-errors --severity-all --exit-code-violations -o build/pocket.rpt HF1P.kicad_pcb
