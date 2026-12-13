"""Genera un SoC mínimo con decodificador LiteX, MMIO y pines bidireccionales."""
import sys
from pathlib import Path
from types import SimpleNamespace

from migen import ClockDomain, Module, Signal
from migen.fhdl import verilog
from litex.soc.integration.export import get_mem_header
from litex.soc.integration.soc import SoCBusHandler, SoCIORegion, SoCRegion
from litex.soc.interconnect import wishbone

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "soc" / "cores" / "i2c"))
from i2c_litex import add_i2c_eeprom


class Sources:
    def __init__(self):
        self.files = []

    def add_source(self, path):
        self.files.append(Path(path))


def generate(build):
    soc = Module()
    cd = ClockDomain("sys")
    cd.clk.name_override = "clk"
    cd.rst.name_override = "reset"
    soc.clock_domains.cd_sys = cd
    soc.platform = Sources()
    soc.submodules.bus = SoCBusHandler()
    soc.bus.add_region("io", SoCIORegion(origin=0xe0000000, size=0x10000000, cached=False))

    master = wishbone.Interface(data_width=32)
    soc.bus.add_master(name="test_cpu", master=master)
    pads = SimpleNamespace(sda=Signal(name="sda"), scl=Signal(name="scl"))
    add_i2c_eeprom(soc, pads)
    # Un segundo esclavo obliga a LiteX a construir y usar su decodificador.
    soc.submodules.spare = wishbone.SRAM(16)
    soc.bus.add_slave("spare", soc.spare.bus, SoCRegion(origin=0xe0010000, size=16, cached=False))

    io = {cd.clk, cd.rst, pads.sda, pads.scl}
    for name in ("adr", "dat_w", "dat_r", "sel", "cyc", "stb", "we", "ack", "err"):
        port = getattr(master, name)
        port.name_override = f"wb_{name}"
        io.add(port)

    build.mkdir(parents=True, exist_ok=True)
    (build / "generated").mkdir(exist_ok=True)
    verilog.convert(soc, name="i2c_litex_top", ios=io).write(str(build / "i2c_litex_top.v"))
    (build / "generated" / "mem.h").write_text(get_mem_header(soc.bus.regions))
    assert len(soc.platform.files) == 4 and all(path.is_file() for path in soc.platform.files)


if __name__ == "__main__":
    generate(Path(sys.argv[1]))
