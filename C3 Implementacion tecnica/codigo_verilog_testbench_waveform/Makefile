# Objetivos suplementarios para la versión final. No modifican el RTL.
TARGET = peripheral_i2c
OBJS = i2c_master_core.v peripheral_i2c.v
TB = i2c_master_TB.v
OUT = resultados
.PHONY: sim sim_post_syn sim_wrapper synth_wrapper svg
sim:
	mkdir -p $(OUT)/rtl
	iverilog -g2012 -s i2c_master_TB -o $(OUT)/rtl/test.out $(OBJS) $(TB)
	cd $(OUT)/rtl && bash -o pipefail -c 'timeout 30s vvp test.out | tee sim.log'
	grep -qi 'STATUS tras START 0x68 = 0x07' $(OUT)/rtl/sim.log
	grep -qi 'STATUS tras START 0x50 = 0x0d' $(OUT)/rtl/sim.log
	grep -qi 'Dato leido de reg 0x07 = 0x25' $(OUT)/rtl/sim.log
	grep -q 'SIMULACION EXITOSA' $(OUT)/rtl/sim.log
sim_post_syn:
	mkdir -p $(OUT)/post_syn
	yosys -l $(OUT)/post_syn/synth.log -p 'read_verilog $(OBJS); synth_ecp5 -top $(TARGET); check -assert; write_verilog -noattr $(OUT)/post_syn/peripheral_i2c_syn.v; stat'
	YOSYS_DATA="$$(yosys-config --datdir)"; iverilog -g2012 -DNO_INCLUDES -I "$$YOSYS_DATA/lattice" -s i2c_master_TB -o $(OUT)/post_syn/test.out "$$YOSYS_DATA/lattice/cells_sim_ecp5.v" "$$YOSYS_DATA/simcells.v" $(OUT)/post_syn/peripheral_i2c_syn.v $(TB)
	cd $(OUT)/post_syn && bash -o pipefail -c 'timeout 30s vvp test.out | tee sim.log'
	grep -qi 'STATUS tras START 0x68 = 0x07' $(OUT)/post_syn/sim.log
	grep -qi 'STATUS tras START 0x50 = 0x0d' $(OUT)/post_syn/sim.log
	grep -qi 'Dato leido de reg 0x07 = 0x25' $(OUT)/post_syn/sim.log
	grep -q 'SIMULACION EXITOSA' $(OUT)/post_syn/sim.log
sim_wrapper:
	mkdir -p $(OUT)/wrapper
	iverilog -g2012 -Wall -s perip_i2c_TB -o $(OUT)/wrapper/test.out $(OBJS) perip_i2c.v $(TB) perip_i2c_TB.v
	cd $(OUT)/wrapper && bash -o pipefail -c 'timeout 30s vvp test.out | tee sim.log'
	grep -q 'PASS I1: reset, mapa, cs, mascara, offsets y lectura registrada' $(OUT)/wrapper/sim.log
	grep -q 'PASS I1: NACK, ACK, escritura, repeated START, lectura 0x25 y STOP' $(OUT)/wrapper/sim.log
synth_wrapper:
	mkdir -p $(OUT)/wrapper
	yosys -l $(OUT)/wrapper/synth.log -p 'read_verilog $(OBJS) perip_i2c.v; synth_ecp5 -top perip_i2c; check -assert; stat'
svg:
	mkdir -p $(OUT)/svg
	@command -v dot >/dev/null || { echo 'Falta Graphviz'; exit 1; }
	@set -e; for top in i2c_master_core peripheral_i2c perip_i2c; do \
	  yosys -p "read_verilog $(OBJS) perip_i2c.v; hierarchy -check -top $$top; proc; opt; show -format dot -prefix $(OUT)/svg/$$top $$top"; \
	  dot -Tsvg $(OUT)/svg/$$top.dot -o $(OUT)/svg/$$top.svg; \
	done
