# Maestro I²C para el SoC de la consola

El periférico parte de `I9_CRIUS_definitivo.zip`, la versión probada en la Colorlight 5A-75E V8.2. Los tres módulos Verilog del maestro coinciden byte por byte con el I9. El firmware de integración reúne las operaciones sobre la FT24C256A en funciones C que el juego puede llamar.

Para integrar, usa `soc/cores/i2c/` y compila `firmware/hwi2c.c` y `firmware/i2c_eeprom.c` con el firmware del juego. El **módulo superior del periférico** para el bus directo es [`perip_i2c.v`](soc/cores/i2c/perip_i2c.v). El **top físico de la prueba Colorlight** está en [`demo_colorlight/I9_CRIUS_definitivo/rtl/top.v`](demo_colorlight/I9_CRIUS_definitivo/rtl/top.v). El SoC colectivo instancia el periférico en su propio top.

- [Guía de archivos y sustentación](docs/GUIA_DE_ARCHIVOS.md)
- [Demo original con JTAG, UART y conexión al osciloscopio](demo_colorlight/I9_CRIUS_definitivo/README.md)

## Integración con LiteX

Copia `soc/cores/i2c/` en la plantilla del curso. Define en la plataforma un recurso `i2c_eeprom` con subpines bidireccionales `sda` y `scl`. Desde la construcción del SoC, con el bus y la plataforma ya creados, añade:

```python
from soc.cores.i2c.i2c_litex import add_i2c_eeprom

add_i2c_eeprom(self, platform.request("i2c_eeprom"))
```

`i2c_litex.py` registra una región MMIO sin caché en el bus del SoC y añade los cuatro archivos Verilog. La CPU lee y escribe los registros a través de Wishbone. El registro de la región hace que LiteX exporte `I2C_EEPROM_BASE` en `generated/mem.h`. Compila el driver con `-DI2C_EEPROM_LITEX` y con acceso a ese encabezado. Si el grupo asigna una base fija, pásala como `origin=` al instalar el periférico. Debe estar libre en el mapa común, alineada a 64 KiB y dentro de una región de E/S sin caché. El ejemplo se verificó con un bus Wishbone de 32 bits direccionado en palabras. Si la base está por encima de `0x00FFFFFF`, una instancia antigua de FemtoRV32 con `ADDR_WIDTH=24` recorta esa dirección. Usa una instancia de 32 bits o una región de E/S que la CPU pueda direccionar.

Como referencia para **la misma Colorlight y el cableado del I9**, la definición de plataforma es:

```python
from litex.build.generic_platform import IOStandard, Pins, Subsignal

platform.add_extension([
    ("i2c_eeprom", 0,
        Subsignal("sda", Pins("E3")),
        Subsignal("scl", Pins("D3")),
        IOStandard("LVCMOS33")),
])
```

En otra placa, usa los pines de su plataforma. Comparte GND y conserva los pull-ups a 3,3 V del módulo de EEPROM en la Colorlight. Para habilitar escritura, conecta WP a GND. Usa GND común con CRIUS y con el osciloscopio. En el I9 el TX de observación sale por `C4` (J1.1) hacia RX de CRIUS a 57600 8N1. En el pinout J1 del montaje, SDA está en J1.6 y SCL en J1.5. Los números de pin 5 y 6 del encapsulado de la EEPROM corresponden a SDA y SCL, respectivamente. El osciloscopio se conecta a SDA y SCL para observar las formas de onda. La UART del I9 muestra una decodificación posterior a cada transferencia.

## Integración con el bus directo de FemtoRV32

En el mapa de Digital 1 la ventana I²C es `0x00460000–0x0046FFFF`. El índice de `cs` depende del SoC. El banco del docente en `57dcdec` usa `cs[7]` para ese decodificador. Su mux todavía lo asigna al conversor BCD a binario comentado. En esa referencia hay que conectar el dato I²C a la rama `cs[7]`. [Mapa de Digital 1](https://github.com/cicamargoba/digital_UN/tree/main/2026_1) · [SoC de referencia del docente](https://github.com/cicamargoba/digital_UN/blob/57dcdec/basic_circuits/test_peripherals/rtl/SOC.v)

```verilog
wire i2c_sel = (mem_addr[31:16] == 16'h0046);
wire [31:0] i2c_dout;

perip_i2c u_i2c (
    .clk(clk), .reset(!resetn), .cs(i2c_sel),
    .addr(mem_addr[15:0]), .d_in(mem_wdata), .rd(mem_rstrb),
    .wr(|mem_wmask), .wmask(mem_wmask), .d_out(i2c_dout),
    .sda(sda), .scl(scl)
);
```

Declara `sda` y `scl` como `inout` en el top. Añade los tres archivos Verilog al flujo de síntesis y elige `i2c_dout` en el mux de lectura de esa ventana. La lectura se registra en el flanco positivo de `clk`. El firmware debe usar accesos alineados de 32 bits. Compila C con su base por defecto de `0x00460000` o define `I2C_BASE` si cambió el mapa.

Si el SoC ya tiene un `perip_i2c` del Grupo 1, la ventana `0x0046` y los pines deben tener un único propietario. Ambos I²C comparten la base histórica pero tienen distinto mapa de registros. Al integrar este I9, usa su RTL y su C juntos. El SPI del Grupo 1 puede permanecer como un periférico independiente bajo su dirección. [Referencia de memoria externa del Grupo 1](https://github.com/wwilchesc/Proyecto-Final-Digital-Grupo-10/tree/main/grupo1-memoria-externa/integracion)

## Uso desde C

Incluye `i2c_eeprom.h`. Llama `i2c_init` una vez al arrancar, con la frecuencia real del periférico en Hz. En LiteX esa frecuencia corresponde al reloj `sys`. El motor trabaja nominalmente a 25 kHz con prescaler 249 a 25 MHz o 269 a 27 MHz. La velocidad de UART y la de JTAG se configuran por separado.

```c
#include "i2c_eeprom.h"

/* Usar al arrancar con el valor real del reloj del SoC. */
int iniciar_memoria(uint32_t clk_hz)
{
    int rc = i2c_init(clk_hz);
    return rc == HW_I2C_OK ? eeprom_probe() : rc;
}

/* Ejecutar desde el juego una vez inicializado el periférico. */
int guardar_puntaje(uint16_t direccion, uint16_t puntaje)
{
    const uint8_t datos[] = { (uint8_t)puntaje, (uint8_t)(puntaje >> 8) };
    return eeprom_write_block(direccion, datos, sizeof datos);
}
```

`direccion` es una posición interna en el rango `0x0000–0x7FFF`. `EEPROM_ADDR` es la dirección del chip de siete bits, `0x50` por defecto con A2:A0 en cero. El equipo del juego debe acordar el rango de almacenamiento y el formato de los datos. Serializa las llamadas si hay varios contextos de ejecución. Una escritura de varios bytes puede dejar grabado un prefijo si falla a mitad del bloque.

`eeprom_write_block` realiza una operación de un byte por vez como el I9. Después de cada STOP, sondea el ACK hasta que termina el ciclo interno de escritura. En una lectura de bloque el maestro usa START repetido, confirma cada byte intermedio y emite NACK más STOP al leer el último. Reserva `0x0200–0x0203` si vas a ejecutar el ejemplo opcional que escribe y verifica `HOLA`.

## Pruebas reproducibles

Con GNU Make 4.3 o posterior, Python 3, Icarus Verilog y el compilador RISC-V en tu `PATH`, ejecuta desde la raíz:

```bash
make test VCD=1
gtkwave build/femto/integracion.vcd
```

Con LiteX y Migen disponibles en el Python activo, ejecuta también:

```bash
make test-litex VCD=1
gtkwave build/litex/integracion.vcd
```

Las pruebas compilan el C para RV32 y simulan FemtoRV32 con el modelo FT24C256A. Verifican los accesos MMIO, el NACK con la EEPROM ausente, el sondeo durante 5 ms de escritura, la recuperación al conectar la memoria, la escritura a través del límite `0x023F → 0x0240` y la lectura de vuelta. La prueba LiteX ejerce su decodificador generado y usa la base de su `generated/mem.h`.

`make synth-demo` vuelve a compilar, simular, sintetizar y empaquetar el I9 original con OSS CAD Suite. En esta revisión se comprobó el UART simulado contra su archivo de referencia y se construyó el bitstream de la demo con cierre de tiempos a 25 MHz. La validación física reportada corresponde al I9 original. La compilación del SoC colectivo y su verificación en placa quedan a cargo de la integración del equipo.
