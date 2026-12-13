#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
for x in riscv64-unknown-elf-gcc riscv64-unknown-elf-ld iverilog vvp yosys nextpnr-ecp5 ecppack python3 timeout; do command -v "$x" >/dev/null || { echo "Falta $x"; exit 1; }; done
sha256sum -c ORIGINAL.sha256
mkdir -p build
rm -f build/top_i9.bit build/top_i9.svf build/BUILD_OK
flags=(-march=rv32i_zicsr -mabi=ilp32 -Os -ffreestanding -fno-builtin -fno-pic -fno-pie -fno-stack-protector -msmall-data-limit=0 -mno-relax -ffunction-sections -fdata-sections -Wall -Wextra -Werror -Ifirmware/include)
for f in main hwi2c; do riscv64-unknown-elf-gcc "${flags[@]}" -c "firmware/$f.c" -o "build/$f.o"; done
riscv64-unknown-elf-gcc -march=rv32i -mabi=ilp32 -mno-relax -c firmware/ps2_start.S -o build/start.o
riscv64-unknown-elf-ld -m elf32lriscv --no-relax --gc-sections --print-memory-usage -T firmware/i2c_linker.ld -Map build/i9.map -o build/i9.elf build/start.o build/main.o build/hwi2c.o
python3 firmware/elf2hex.py build/i9.elf build/firmware.hex
cd build
common=(../rtl/bram.v ../rtl/i2c_master_core.v ../rtl/peripheral_i2c.v ../rtl/perip_i2c.v ../rtl/uart.v ../rtl/perip_uart.v ../rtl/i9_mailbox.v ../rtl/i9_trace.v ../rtl/i9_system.v)
iverilog -g2012 -s system_tb -o sim.out "${common[@]}" ../tests/cpu_compat.v ../tests/eeprom_model.v ../tests/system_tb.v 2>&1 | tee compile.log
rm -f uart_sim.bin
timeout 600 vvp sim.out 2>&1 | tee sim.log
grep -q '^PASS I9:' sim.log
cmp uart_sim.bin ../tests/expected_uart.bin
cat uart_sim.bin
yosys -l synth.log -p 'synth_ecp5 -top top -json top_i9.json; check -assert; stat' "${common[@]}" ../rtl/femtorv32_quark_un_irq.v ../rtl/top.v
nextpnr-ecp5 --25k --package CABGA256 --speed 7 --freq 25 --json top_i9.json --lpf ../rtl/top.lpf --textcfg top_i9.config --log pnr.log 2>&1 | tee pnr_console.log
ecpack=ecppack
"$ecpack" --compress --svf top_i9.svf top_i9.config top_i9.bit
sha256sum top_i9.bit top_i9.svf > bitstreams.sha256
(cd ..; sha256sum -c ORIGINAL.sha256)
touch BUILD_OK
echo 'PASS I9 BUILD: FPGA NO PROGRAMADA'
