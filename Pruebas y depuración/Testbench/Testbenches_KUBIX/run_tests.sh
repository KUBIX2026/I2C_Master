#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
case "${1:-all}" in core|csr|wrapper|cpu|all) ;; *) echo 'Uso: bash run_tests.sh [core|csr|wrapper|cpu|all]' >&2; exit 2;; esac
sha256sum -c ORIGINAL.sha256
for tool in iverilog vvp; do
    command -v "$tool" >/dev/null || { echo "Falta $tool; activa OSS CAD Suite" >&2; exit 1; }
done
mkdir -p build
run_one() {
    local name="$1" pass="$2"
    shift 2
    iverilog -g2012 -s "${name}_tb" -o "build/${name}.out" "$@" "tests/eeprom_model.v" "tests/${name}_tb.v"
    vvp "build/${name}.out" | tee "build/${name}.log"
    grep -q "^PASS ${pass}:" "build/${name}.log"
    printf 'GTKWave: gtkwave build/%s.vcd %s.gtkw\n' "$name" "$name"
}
rtl=(rtl/i2c_master_core.v rtl/peripheral_i2c.v rtl/perip_i2c.v)
case "${1:-all}" in core|all) run_one i2c_core CORE "${rtl[0]}";; esac
case "${1:-all}" in csr|all) run_one i2c_csr CSR "${rtl[@]:0:2}";; esac
case "${1:-all}" in wrapper|all) run_one i2c_wrapper WRAPPER "${rtl[@]}";; esac
case "${1:-all}" in cpu|all) bash run.sh;; esac
