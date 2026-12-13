"""Conecta el periférico Verilog al bus principal de LiteX."""
from pathlib import Path

from migen import ClockSignal, Instance, Module, ResetSignal
from litex.soc.integration.soc import SoCRegion
from litex.soc.interconnect import wishbone


class I2CEEPROM(Module):
    def __init__(self, platform, pads):
        self.bus = bus = wishbone.Interface(
            data_width=32, address_width=32, addressing="word"
        )
        rtl_dir = Path(__file__).resolve().parent
        for name in ("i2c_master_core", "peripheral_i2c", "perip_i2c", "i2c_wishbone"):
            platform.add_source(str(rtl_dir / f"{name}.v"))

        self.specials += Instance(
            "i2c_wishbone",
            i_clk=ClockSignal("sys"),
            i_reset=ResetSignal("sys"),
            i_wb_adr=bus.adr[:14],
            i_wb_dat_w=bus.dat_w,
            o_wb_dat_r=bus.dat_r,
            i_wb_sel=bus.sel,
            i_wb_cyc=bus.cyc,
            i_wb_stb=bus.stb,
            i_wb_we=bus.we,
            o_wb_ack=bus.ack,
            io_scl=pads.scl,
            io_sda=pads.sda,
        )
        self.comb += bus.err.eq(0)


def add_i2c_eeprom(soc, pads, origin=None):
    """Registra 64 KiB MMIO y exporta I2C_EEPROM_BASE en generated/mem.h."""
    if origin is not None and origin % 0x10000:
        raise ValueError("La base I2C debe alinearse a 64 KiB")
    core = I2CEEPROM(soc.platform, pads)
    soc.submodules.i2c_eeprom = core
    soc.bus.add_slave(
        name="i2c_eeprom",
        slave=core.bus,
        region=SoCRegion(origin=origin, size=0x10000, cached=False),
    )
