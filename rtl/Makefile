# I2C Master — automatización de pruebas de la revisión KUBIX.
# Ubicación: rtl/Makefile. Ejecutar desde la raíz: make -C rtl <objetivo>.
SHELL := /bin/bash
.DEFAULT_GOAL := help
TEST_DIR ?= ../Pruebas y depuración/Testbench/Testbenches_KUBIX
GTKWAVE ?= gtkwave

.PHONY: help verify test core csr wrapper cpu firmware cpu-rebuild wave wave-core wave-csr wave-wrapper

help:
	@printf '%s\n' 'make test         Ejecutar los cuatro testbenches' \
	  'make core         Probar núcleo I2C' \
	  'make csr          Probar registros CSR' \
	  'make wrapper      Probar interfaz MMIO' \
	  'make cpu          Probar FemtoRV32 + driver + EEPROM' \
	  'make firmware     Reconstruir firmware RISC-V' \
	  'make cpu-rebuild  Reconstruir firmware y simular integración' \
	  'make wave         Abrir ondas de la integración' \
	  'make wave-core    Abrir ondas del núcleo' \
	  'make wave-csr     Abrir ondas de los CSR' \
	  'make wave-wrapper Abrir ondas del wrapper' \
	  'make verify       Comprobar hashes y RTL de la simulación'

# La simulación conserva sus fuentes originales. Comprobar además que las
# tres copias del periférico corresponden al RTL principal de la entrega.
verify:
	@test -f "$(TEST_DIR)/ORIGINAL.sha256" || { echo 'Falta el paquete completo de testbenches en Testbench/.' >&2; exit 1; }
	@for f in i2c_master_core.v peripheral_i2c.v perip_i2c.v; do \
	  cmp "$$f" "$(TEST_DIR)/rtl/$$f" || exit 1; \
	done
	cd "$(TEST_DIR)" && sha256sum -c ORIGINAL.sha256

test: verify
	cd "$(TEST_DIR)" && bash run_tests.sh all

core csr wrapper cpu: verify
	cd "$(TEST_DIR)" && bash run_tests.sh $@

firmware: verify
	cd "$(TEST_DIR)" && mkdir -p build && set -o pipefail && bash firmware/build_firmware.sh | tee build/compilacion.log

cpu-rebuild: verify
	cd "$(TEST_DIR)" && bash run.sh --rebuild

# Abrir una simulación existente no vuelve a ejecutar el banco de pruebas.
wave:
	cd "$(TEST_DIR)" && if test -s build/kubix_i2c.vcd; then \
	  $(GTKWAVE) build/kubix_i2c.vcd kubix_i2c.gtkw; \
	elif test -s kubix_i2c.vcd; then \
	  $(GTKWAVE) kubix_i2c.vcd kubix_i2c.gtkw; \
	else echo 'No hay VCD; ejecuta make cpu primero.' >&2; exit 1; fi

wave-core wave-csr wave-wrapper:
	cd "$(TEST_DIR)" && test -s "build/i2c_$(@:wave-%=%).vcd" && \
	  $(GTKWAVE) "build/i2c_$(@:wave-%=%).vcd" "i2c_$(@:wave-%=%).gtkw"
