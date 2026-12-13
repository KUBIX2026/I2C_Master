#!/usr/bin/env python3
import argparse,serial,sys
p=argparse.ArgumentParser();p.add_argument('port');a=p.parse_args()
with serial.Serial(a.port,57600,timeout=0.5) as s:
    print('Monitor I9: Ctrl+C para salir',file=sys.stderr)
    try:
        while True:
            b=s.read(s.in_waiting or 1)
            if b:sys.stdout.buffer.write(b);sys.stdout.buffer.flush()
    except KeyboardInterrupt:pass
