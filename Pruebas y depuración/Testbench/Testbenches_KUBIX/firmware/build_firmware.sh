#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build
flags=(-march=rv32i -mabi=ilp32 -Os -ffreestanding -fno-builtin -fno-stack-protector -fno-pic -msmall-data-limit=0 -mno-relax -Wall -Wextra -Werror)
if command -v riscv64-unknown-elf-gcc >/dev/null; then
    riscv64-unknown-elf-gcc "${flags[@]}" -nostdlib -Wl,--no-relax,-Map,build/firmware.map -T firmware/linker.ld firmware/start.S firmware/PROGRAMS/test_i2c.c -o build/firmware.elf
    riscv64-unknown-elf-objcopy -O binary build/firmware.elf build/firmware.bin
elif command -v clang >/dev/null && command -v ld.lld >/dev/null && command -v llvm-objcopy >/dev/null; then
    clang --target=riscv32-unknown-elf "${flags[@]}" -fuse-ld=lld -nostdlib -Wl,--no-relax,-Map,build/firmware.map -T firmware/linker.ld firmware/start.S firmware/PROGRAMS/test_i2c.c -o build/firmware.elf
    llvm-objcopy -O binary build/firmware.elf build/firmware.bin
else
    echo 'Falta toolchain RISC-V o Clang/LLD/llvm-objcopy.' >&2; exit 1
fi
# ROM de 16K palabras, rellena con NOP. Orden little-endian de RISC-V.
python3 - <<'PY'
from pathlib import Path
b=Path('build/firmware.bin').read_bytes()
assert len(b) <= 65536 and len(b)%4 == 0
words=[int.from_bytes(b[i:i+4],'little') for i in range(0,len(b),4)]
words += [0x00000013]*(16384-len(words))
Path('build/firmware.hex').write_text(''.join(f'{w:08x}\n' for w in words))
print('Firmware:',len(b),'bytes; ROM 0x00820000; 16384 palabras.')
PY
readelf -h build/firmware.elf
