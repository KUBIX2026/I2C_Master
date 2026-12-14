#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
sha256sum -c ORIGINAL.sha256
for tool in iverilog vvp; do
    command -v "$tool" >/dev/null || { echo "Falta $tool; activa OSS CAD Suite" >&2; exit 1; }
done
mkdir -p build
if [[ ${1:-} == --rebuild ]]; then bash firmware/build_firmware.sh | tee build/compilacion.log; fi
[[ -s build/firmware.hex ]] || bash firmware/build_firmware.sh | tee build/compilacion.log
# CPU_compat es copia histórica del mismo CPU con declaraciones adelantadas para Icarus.
# No se altera ningún módulo I2C ni las cabeceras originales.
iverilog -g2012 -s kubix_i2c_tb -o build/kubix_i2c.out \
    tests/cpu_compat.v rtl/i2c_master_core.v rtl/peripheral_i2c.v rtl/perip_i2c.v \
    tests/eeprom_model.v tests/kubix_i2c_tb.v
vvp build/kubix_i2c.out | tee build/simulacion.log
grep -q '^PASS KUBIX I2C:' build/simulacion.log
printf '\nSimulación satisfactoria. Abre: gtkwave build/kubix_i2c.vcd kubix_i2c.gtkw\n'
