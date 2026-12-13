#!/usr/bin/env python3
"""ELF32 little-endian PT_LOAD -> 1024 little-endian BRAM words."""
import struct,sys
from pathlib import Path
b=Path(sys.argv[1]).read_bytes()
assert b[:6]==b'\x7fELF\x01\x01', 'ELF32 LE required'
h=struct.unpack_from('<16sHHIIIIIHHHHHH',b)
assert h[2]==243 and h[4]==0, 'RV32 entry 0 required'
mem=bytearray(4096)
for i in range(h[10]):
    t,o,v,p,fs,ms,flags,align=struct.unpack_from('<8I',b,h[5]+i*h[9])
    if t!=1:continue
    assert p==v and fs<=ms and p+ms<=0xe00 and o+fs<=len(b),'segment outside program region'
    mem[p:p+fs]=b[o:o+fs]
Path(sys.argv[2]).write_text(''.join(f'{int.from_bytes(mem[i:i+4],"little"):08x}\n' for i in range(0,4096,4)))
