#!/usr/bin/env python3
"""JTAG text commands using the known FT232RL connection; no automatic retries."""
import argparse,re,subprocess,tempfile,sys
from pathlib import Path
P=Path(__file__).resolve().parent
p=argparse.ArgumentParser(description=__doc__)
s=p.add_subparsers(dest='op',required=True)
s.add_parser('status')
w=s.add_parser('write');w.add_argument('address',type=lambda x:int(x,0));w.add_argument('text')
r=s.add_parser('read');r.add_argument('address',type=lambda x:int(x,0));r.add_argument('length',type=int)
a=p.parse_args(); cmds=[]
if a.op!='status':
    data=a.text.encode('utf-8') if a.op=='write' else None
    n=len(data) if data is not None else a.length
    if not 1<=n<=32768 or not 0<=a.address<32768 or a.address+n>32768: p.error('range must lie within 0x0000..0x7fff, nonempty')
    cmds=[((1 if data is not None else 2)<<16 | (a.address+i),data[i] if data is not None else 0) for i in range(n)]
tcl=r'''
proc scan9 {magic seq cmd value} {
    set r [capture "drscan ecp5.tap 32 $magic 32 $seq 32 $cmd 32 $value"]
    if {[llength $r] != 4} {error "Unexpected JTAG response: $r"}
    set out {}
    foreach x $r {
        if {[scan $x %x num] != 1} {error "Bad hexadecimal response: $x"}
        lappend out [expr {$num & 0xffffffff}]
    }
    if {[lindex $out 0] != 0x49394352} {error "I9 signature missing: $r"}
    return $out
}
proc command9 {cmd value} {
    set r [scan9 0 0 0 0]
    set state [lindex $r 2]
    if {$state != 1 && $state != 3} {error "FPGA not ready; state=$state"}
    set seq [expr {([lindex $r 1]+1)&0xffffffff}]
    if {$seq==0} {set seq 1}
    scan9 0x4939434d $seq $cmd $value
    for {set i 0} {$i<200} {incr i} {
        sleep 20
        set r [scan9 0 0 0 0]
        if {[lindex $r 1]==$seq && [lindex $r 2]==3} {
            set result [lindex $r 3]
            set rc [expr {($result>>8)&255}]
            set data [expr {$result&255}]
            echo [format "I9_RESULT %04X %02X %02X" [expr {$cmd&65535}] $rc $data]
            if {$rc!=0} {error "EEPROM or trace error; no retry"}
            return
        }
    }
    error "Command timeout; may have completed, do not blindly retry"
}
proc run9 {} {
    irscan ecp5.tap 0x32
    # Several zero scans let the system settle. They never submit a command.
    set r [scan9 0 0 0 0]
    echo [format "I9_STATUS %d %08X" [lindex $r 2] [lindex $r 1]]
'''
for c,v in cmds:tcl+=f'    command9 0x{c:08x} 0x{v:02x}\n'
tcl+='    echo "I9_SESSION_OK"\n}\ninit\nif {[catch {run9} msg]} {echo "I9_ERROR $msg"}\nshutdown\n'
with tempfile.TemporaryDirectory() as td:
    f=Path(td)/'control.tcl';f.write_text(tcl)
    proc=subprocess.run(['openocd','-f',str(P/'jtag.cfg'),'-f',str(f)],stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True)
    print(proc.stdout,end='')
    matches=re.findall(r'I9_RESULT ([0-9A-F]{4}) ([0-9A-F]{2}) ([0-9A-F]{2})',proc.stdout)
    if proc.returncode or 'I9_SESSION_OK' not in proc.stdout or 'I9_ERROR' in proc.stdout or len(matches)!=len(cmds):sys.exit('FAIL: no se confirma el comando completo; no se reintenta automaticamente')
    for (addr,rc,v),(cmd,expected) in zip(matches,cmds):
        if int(addr,16)!=(cmd&65535) or int(rc,16)!=0 or (a.op=='write' and int(v,16)!=expected):sys.exit('FAIL: respuesta inconsistente')
    if a.op=='read':
        received=bytes(int(v,16) for _,_,v in matches)
        print('HEX:',received.hex(' '));print('TEXTO:',received.decode('utf-8',errors='replace'))
    elif a.op=='write':print(f'OK: {len(cmds)} bytes escritos; ejecutar READ para comprobarlos')
