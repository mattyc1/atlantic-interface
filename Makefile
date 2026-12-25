# Verilator 5. Use make sim-fifo for the FIFO or make sim for integration.
# Override FIFO settings with make sim-fifo DATA_WIDTH=64 DEPTH=10.
VERILATOR ?= verilator
TOP ?= atlantic_if_tb
SIM_DIR := sim
RTL := rtl/fifo.sv
ifeq ($(TOP),fifo_tb)
PARAMS := $(if $(DATA_WIDTH),-GDATA_WIDTH=$(DATA_WIDTH)) $(if $(DEPTH),-GDEPTH=$(DEPTH))
else
RTL += rtl/atlantic_slave_source.sv rtl/atlantic_if.sv
endif
TB := tb/$(TOP).sv
BUILD := $(SIM_DIR)/$(TOP)$(if $(DATA_WIDTH),-w$(DATA_WIDTH))$(if $(DEPTH),-d$(DEPTH))
VCD := $(SIM_DIR)/$(TOP).vcd

COMMON_FLAGS := --language 1800-2017 -Wall -Wno-DECLFILENAME \
	--timing --timescale 1ns/1ps --top-module $(TOP) --Mdir $(BUILD) \
	$(PARAMS) $(RTL) $(TB)

.PHONY: all sim lint waves clean sim-fifo lint-fifo waves-fifo regression
all: sim

sim-fifo lint-fifo waves-fifo:
	$(MAKE) TOP=fifo_tb $(@:-fifo=)

regression: sim-fifo sim

sim: $(BUILD)/V$(TOP)
	./$<

$(BUILD)/V$(TOP): $(RTL) $(TB) Makefile
	mkdir -p $(BUILD)
	$(VERILATOR) --binary --trace $(COMMON_FLAGS)

lint:
	$(VERILATOR) --lint-only $(COMMON_FLAGS)

waves:
	@if [ ! -f "$(VCD)" ]; then \
		echo "No $(VCD) found. Run the corresponding simulation first."; exit 1; \
	fi
	@if command -v surfer >/dev/null 2>&1; then \
		surfer $(VCD); \
	else \
		gtkwave $(VCD); \
	fi

clean:
	rm -rf $(SIM_DIR)
	rm -f *.vcd *.fst
