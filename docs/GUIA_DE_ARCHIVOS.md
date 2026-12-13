# Guía de archivos y sustentación

## Dónde está el top

| Si te piden abrir… | Archivo | Qué debes poder explicar |
| --- | --- | --- |
| Top del **periférico I²C** | [`soc/cores/i2c/perip_i2c.v`](../soc/cores/i2c/perip_i2c.v) | Recibe el bus del procesador, valida direcciones y máscaras, registra el dato leído y conecta el periférico con SDA y SCL. |
| Entrada Verilog del periférico en **LiteX** | [`soc/cores/i2c/i2c_wishbone.v`](../soc/cores/i2c/i2c_wishbone.v) | Recibe el ciclo Wishbone, convierte la dirección de palabras a bytes y genera el pulso y el ACK del bus. |
| Top **físico de la prueba I9** | [`demo_colorlight/I9_CRIUS_definitivo/rtl/top.v`](../demo_colorlight/I9_CRIUS_definitivo/rtl/top.v) | Define los puertos externos, sincroniza la liberación de reset e instancia la primitiva ECP5 `JTAGG` y el SoC de diagnóstico. |
| Top **de la consola completa** | Archivo de construcción del SoC en el repositorio común | Instancia CPU, memoria, buses y periféricos. En LiteX el archivo Python del SoC genera el top Verilog. En el banco docente de Digital 1, el módulo superior se llama `SOC` en `SOC.v`. |

## Qué contiene cada archivo de la entrega

| Ruta desde la raíz | Función |
| --- | --- |
| `README.md` | Instalación en el SoC, cableado, ejemplo de código y comandos para verificar. |
| `docs/GUIA_DE_ARCHIVOS.md` | Esta guía. Relaciona los archivos con el bus, la FSM y la EEPROM. |
| `Makefile` | Ejecuta las pruebas de integración, opcionalmente genera ondas VCD y verifica el RTL frente al original. |
| `soc/cores/i2c/perip_i2c.v` | Adaptador MMIO. Acepta cuatro offsets y escrituras de palabra con `wmask=1111`. Retiene `d_out` después del pulso de lectura. |
| `soc/cores/i2c/peripheral_i2c.v` | Banco de registros. Recibe `CTRL`, guarda el byte TX y el divisor, devuelve RX y estado y produce `cmd_strobe`. |
| `soc/cores/i2c/i2c_master_core.v` | FSM física. Genera START, START repetido, bits, ACK/NACK y STOP. Sincroniza SDA/SCL y divide el reloj en cuatro fases. |
| `soc/cores/i2c/i2c_wishbone.v` | Adaptador de la interfaz Wishbone clásica a `perip_i2c`. El ACK de Wishbone indica fin del acceso a registro. |
| `soc/cores/i2c/i2c_litex.py` | Añade al SoC las fuentes Verilog, los pines y la región MMIO. La FSM sigue en Verilog y el driver sigue en C. |
| `firmware/i2c_regs.h` | Base MMIO, offsets, bits de comando y de estado que deben coincidir con el RTL. |
| `firmware/hwi2c.h` | Declara la interfaz de bajo nivel y sus códigos de retorno. |
| `firmware/hwi2c.c` | Accede a los registros con `volatile`, calcula el divisor y espera a `READY` y `DONE`. Ejecuta órdenes individuales y libera las salidas del maestro por reset de software ante timeout. |
| `firmware/i2c_eeprom.h` | Declara la API para el juego, la dirección de esclavo y la capacidad de 32 KiB. |
| `firmware/i2c_eeprom.c` | Convierte una operación del juego en una secuencia I²C. Envía la dirección interna en dos bytes y administra el sondeo tras escritura. |
| `firmware/i2c_eeprom_example.c` | Función opcional `i2c_eeprom_prueba`. Escribe `HOLA` en `0x0200–0x0203`, lee y compara. Se llama explícitamente desde la aplicación. |
| `sim/firmware_tb.c` | Programa RV32 que somete a prueba al driver, comprueba datos y reporta al banco la línea de cualquier fallo. |
| `sim/integracion_tb.v` | Conecta CPU, RAM, bus, maestro y modelo EEPROM. Verifica que C y el RTL coincidan y genera la VCD si se pide. |
| `sim/ft24c256a_model.v` | Modelo de la EEPROM con páginas de 64 bytes y NACK mientras dura el ciclo de programación. |
| `sim/litex_gen.py` | Genera el interconector de prueba de LiteX y su encabezado de memoria a partir de la región registrada. |

## Archivos de la prueba original con CRIUS

Las rutas de esta tabla empiezan dentro de `demo_colorlight/I9_CRIUS_definitivo/`. Su firmware y sus pines reproducen el montaje de diagnóstico. En esa placa, J1.1 corresponde al TX de trazas. El I9 usa SDA en `E3` y SCL en `D3`. Los pines del chip EEPROM son 5 para SDA y 6 para SCL.

| Archivo | Función |
| --- | --- |
| `README.md` | Guía original del banco, configuración del host y mapa privado del diagnóstico. |
| `ORIGINAL.sha256` | Huellas de integridad de los archivos base del banco. |
| `build.sh` | Compila el firmware, simula y compara la UART, sintetiza, enruta y empaqueta el bitstream. |
| `program_flash.sh` | Script original para grabar y verificar el bitstream en la flash de configuración de la FPGA. |
| `rtl/top.v` | Top físico de síntesis. Entrada de reloj y reset, puente a JTAG, UART y pines I²C. |
| `rtl/top.lpf` | Restricciones de reloj y asignación de pines LVCMOS33 de la Colorlight. |
| `rtl/i9_system.v` | Top lógico del diagnóstico. Une FemtoRV32, BRAM, selector de direcciones, I²C, UART, buzón y traza. |
| `rtl/perip_i2c.v` | Adaptador de bus del I9, idéntico al de integración. |
| `rtl/peripheral_i2c.v` | Banco de registros del I9, idéntico al de integración. |
| `rtl/i2c_master_core.v` | FSM del I9, idéntica a la de integración. |
| `rtl/i9_mailbox.v` | Buzón entre JTAG y el procesador que recibe solicitudes y publica respuestas con número de secuencia. |
| `rtl/i9_trace.v` | Observa los niveles de SDA y SCL y almacena hasta 32 eventos de START, bytes con ACK/NACK y STOP. |
| `rtl/perip_uart.v` | Expone los registros de datos, estado y control de la UART al procesador. |
| `rtl/uart.v` | Envía y recibe bits seriales con el reloj dividido a la velocidad configurada. |
| `rtl/bram.v` | Memoria de programa y datos inicializada desde `firmware.hex`. |
| `rtl/femtorv32_quark_un_irq.v` | Núcleo FemtoRV32 para síntesis. Ejecuta el firmware de diagnóstico. |
| `firmware/main.c` | Atiende órdenes del buzón, opera la EEPROM y formatea las trazas para TXD. |
| `firmware/hwi2c.c` | Driver de bajo nivel original, con base fija y prescaler de 249. |
| `firmware/ps2_start.S` | Carga la pila, borra BSS y llama a `main()`. El nombre viene del arranque reutilizado. |
| `firmware/i2c_linker.ld` | Distribuye el firmware y símbolos en la BRAM de 4 KiB. |
| `firmware/elf2hex.py` | Convierte segmentos del ELF RISC-V a palabras de 32 bits de `firmware.hex`. |
| `firmware/include/peripheral_registers.h` | Mapa de registros de la plataforma de origen, incluidos UART e I²C. |
| `firmware/include/femtorv32.h` | Declaraciones y macros bare metal del entorno FemtoRV32. |
| `firmware/include/HardwareConfig_bits.h` | Constantes de bits de configuración de hardware del entorno. |
| `firmware/include/femtostdlib.h` | Declaraciones de utilidades de biblioteca del entorno FemtoRV32. |
| `firmware/include/femto_elf.h` | Tipos y constantes ELF que acompaña al entorno histórico. |
| `host/jtag.cfg` | Ajustes de OpenOCD para los GPIO del FT232RL, la frecuencia JTAG y la identificación del TAP ECP5. |
| `host/control.py` | Envía las órdenes `status`, `read` y `write` por JTAG y verifica la respuesta del buzón. |
| `host/monitor.py` | Lee y muestra por USB la UART CRIUS a 57600 baudios. |
| `tests/system_tb.v` | Simula JTAG, SoC, EEPROM y recepción del TXD real, además de validar las órdenes. |
| `tests/eeprom_model.v` | Modelo conductual de la EEPROM del demo original. |
| `tests/expected_uart.bin` | Bytes exactos esperados al decodificar TXD durante la simulación. |
| `tests/cpu_compat.v` | Variante del FemtoRV32 con declaraciones preparadas para Icarus. El script de síntesis usa la CPU de `rtl/`. |

## Registros y recorrido de una operación

| Offset en bytes | Registro | Contenido |
| --- | --- | --- |
| `0x00` | `CTRL` | Bit 0 START, 1 STOP, 2 WRITE, 3 READ, 4 sentido de START, 5 SW_RST, 14:8 dirección de esclavo. Escribir emite `cmd_strobe`. |
| `0x04` | `STATUS` | Bit 0 READY, 1 BUS_HOLD, 2 DONE, 3 ACK_ERR. Solo lectura. |
| `0x08` | `DATA` | Escritura carga TX. Lectura devuelve RX. |
| `0x0C` | `PRESCALER` | Divisor de 16 bits. La frecuencia nominal de SCL es `clk / (4 × (prescaler + 1))`. |

1. **Desde C a Verilog.** Para escribir `H` en `0x0200`, C envía START a `0x50`, pasa `02`, `00` y finalmente `48` por `DATA` con tres órdenes WRITE. STOP inicia la programación de la memoria. Una traza típica del I9 es `W 0200 START A0:A 02:A 00:A 48:A STOP RC=00`. `:A` significa ACK. Unos NACK en el sondeo de la versión de integración después de STOP son normales mientras la EEPROM programa.
2. **Del registro a los pines.** `peripheral_i2c` convierte la escritura de `CTRL` en un pulso. `i2c_master_core` ejecuta la orden, drena SDA/SCL a cero o las libera para que las resistencias las suban. El noveno pulso transporta el ACK/NACK por SDA.
3. **Para leer.** El maestro apunta a la misma dirección con `A0 02 00`. Hace START repetido y envía `A1`. La EEPROM entrega el dato. En el último byte el maestro envía NACK intencionalmente y STOP. En el I9 se ve `R 0200 START A0:A 02:A 00:A Sr A1:A 48:N STOP RC=00`.

## Qué reporta el driver en C

| Valor | Significado |
| --- | --- |
| `HW_I2C_OK` (0) | Terminó la operación. Para confirmar el contenido grabado, compara la lectura con el dato esperado. |
| `HW_I2C_TIMEOUT` (−1) | Se agotó el sondeo de estado o la espera de ACK después de la programación. |
| `HW_I2C_NACK` (−2) | El esclavo dejó SDA alta al confirmar su dirección o un byte de escritura. |
| `HW_I2C_ARG` (−3) | La dirección, el rango, el puntero, el reloj o el sentido de transferencia son inválidos. |
| `HW_I2C_STATE` (−4) | El estado del controlador o la lectura de configuración difiere de lo esperado. |

## Puntos para corregir en los diagramas

- La FT24C256A recibe dos bytes de dirección interna, primero el alto. `A0` y `A1` en la traza representan dirección de esclavo más sentido. Los pines físicos A0–A2 del chip seleccionan sus tres bits de dirección configurables.
- El índice de tres bits recorre las posiciones 7 a 0. Una fase de ACK separada ocupa el noveno pulso.
- Desde `HOLD`, START se convierte en START repetido. STOP termina la transacción y `READ|STOP` devuelve NACK en el último byte antes de STOP.
- `READY` significa que se puede emitir otra orden. `DONE` indica fin de esa orden, incluso con SCL bajo en `HOLD`. La escritura persistente empieza con STOP y se comprueba al recuperar el ACK y leer de vuelta.
- La EEPROM tiene páginas de 64 bytes. El driver de integración escribe un byte por STOP, de modo que un bloque puede cruzar un límite de página sin que la EEPROM vuelva al comienzo de la página anterior.
