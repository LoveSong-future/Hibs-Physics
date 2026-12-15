# Input to an independently installed OpenROAD-flow-scripts tree.
HF1S_DIR := $(abspath $(dir $(lastword $(MAKEFILE_LIST)))/..)
export PLATFORM = sky130hd
export DESIGN_NAME = hf1s
export VERILOG_FILES = $(HF1S_DIR)/../rtl/plaquette.sv $(HF1S_DIR)/rtl/hf1s.sv
export SDC_FILE = $(HF1S_DIR)/asic/hf1s.sdc
export DIE_AREA = 0 0 520 520
export CORE_AREA = 20 20 500 500
export PLACE_DENSITY = 0.50
