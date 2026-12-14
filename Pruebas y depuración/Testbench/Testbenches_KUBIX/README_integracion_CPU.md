# Simulación GTKWave — I2C Master integrado en KUBIX

## Estado de la entrega

Firmware C **compilado y enlazado** para RV32I/ILP32 con Clang/LLD y verificación de las cuatro direcciones mediante `_Static_assert`. `build/compilacion.log` contiene la salida real, `firmware.elf` tiene entrada 0x00820000 y el binario ocupa 4032 bytes. El HEX incluido se derivó del binario. Los tres módulos I2C de `rtl/` y las dos cabeceras en `firmware/` se copiaron sin cambios desde KUBIX-main.zip; coinciden con los RTL del repositorio individual. `ORIGINAL.sha256` permite comprobar su integridad.

**Pendiente:** no se ha ejecutado Icarus Verilog ni GTKWave en el entorno de generación, porque no están instalados y no hubo acceso a la red para instalarlos. Por tanto, no se incluye ningún VCD ni log PASS de simulación artificial. El testbench y la configuración GTKWave están preparados para ejecutarlos localmente. No se programó ninguna FPGA.

## Cómo ejecutar

En Linux, con OSS CAD Suite activo, abre una terminal en esta carpeta:

```bash
bash run.sh
```

Se usa el HEX ya compilado; no se necesita GCC RISC-V para simular. Para regenerarlo a partir de `test_i2c.c` (requiere toolchain RISC-V o Clang/LLD/llvm-objcopy, además de Python 3):

```bash
bash run.sh --rebuild
```

Para observar el resultado, sea PASS o FAIL (si se generó un VCD):

```bash
gtkwave build/kubix_i2c.vcd kubix_i2c.gtkw
```

Si el VCD es grande, usa zoom fit y después amplía una transacción. Los resultados se guardan en `build/simulacion.log`. No interpretes el archivo `.gtkw` como una simulación: es únicamente la selección de señales. No subas un VCD a la entrega hasta haber comprobado que el log termina en PASS.

## Arquitectura de prueba

El firmware utiliza directamente `firmware/PROGRAMS/include/i2_eeprom.h`, que incluye `HardwareConfig_bits.h`. El banco instancia FemtoRV32 y los tres módulos I2C definitivos. Reproduce la selección de `cs[3]`, los offsets, el camino de datos y el multiplexor de retorno de KUBIX. La memoria de instrucciones se modela mediante ROM en 0x00820000, con latencia parametrizable (`FLASH_WAIT=32` ciclos); **no se simula el controlador SPI ni todos los periféricos del SoC grupal**. La RAM de prueba ocupa 4 KiB; pila desde 0x1000 y resultados en 0xE00–0xE24. El linker rechaza secciones `.data` y `.bss` no vacías. El reloj nominal de 27 MHz se aproxima a 1 ps (periodo 37,038 ns); el divisor esperado es 269 y SCL nominal 25 kHz.

Se conserva el CPU original de KUBIX en `rtl/`. Para Icarus se usa `tests/cpu_compat.v`, recuperado de I9: su diferencia con el original es únicamente el adelantamiento de declaraciones y sus asignaciones continuas equivalentes. No se cambia el núcleo I2C. `tests/eeprom_model.v` adapta el modelo de I9: EEPROM de 32 KiB a 0x50, START/STOP, dirección interna de 16 bits, ACK/NACK y lectura consecutiva; se añade un tiempo de ocupación simulado de 300 us y contadores de observación. No modela el ciclo de escritura físico exacto, rollover de escrituras de página ni clock stretching inducido por el esclavo. La escritura de bloques del driver usa transacciones de un byte; la prueba cruza un límite de página sin simular una escritura de página única.

## Mapa MMIO (versión grupal)

| Registro | Dirección | Permiso | Reset (lectura válida) |
|---|---|---|---|
| CTRL | 0x00450000 | R/W | 0 |
| STATUS | 0x00450004 | R | 0x01 |
| DATA | 0x00450008 | R/W | 0 |
| PRESCALER | 0x0045000C | R/W | 62 |

## Secuencia y criterios esperados (no resultados observados)

| Paso | Comprobación | Resultado esperado |
|---|---|---|
| 1–2 | Inicialización y prescaler | RC=0; 269 |
| 3–5 | Detección y probe | Único dispositivo 0x50; RC=0 |
| 6–8 | Escritura y lectura 0xA5 en 0x0123 | A5 |
| 9–11 | Escritura y lectura 0x5A en 0x0123 | 5A |
| 12–14 | Escribir 48/4F desde 0x023F y leer dos bytes consecutivos | 484F; ACK del maestro en primer byte, NACK final |
| 15–16 | Esclavo ausente 0x57 | RC=-2; STATUS=0x0D |
| 17 | Dirección EEPROM 0x8000 inválida | RC=-3 |
| 18–19 | Probe posterior a error | RC=0; STATUS=0x05 |

El monitor observa escrituras reales del procesador y el contenido del modelo EEPROM. Exige firma final 0x600D600D, paso 19, RC=0, cuatro escrituras de payload y datos correctos, al menos un ACK del maestro y tres NACK finales de lectura, estados 0x07/0x0D/0x05 y SDA/SCL libres. Si el firmware detecta un error, escribe 0xBAD00000 OR paso; el banco aborta y conserva las ondas. Timeout global: 100 ms simulados.

## Señales de interés en GTKWave

- `sda`, `scl`: START (SDA baja con SCL alto), STOP (SDA sube con SCL alto), bits y noveno pulso ACK/NACK.
- `mem_addr`, `cs`, `rd`, `wr`, `mem_wdata`, `mem_rdata`: selección MMIO de 0x0045, transferencia y retorno a CPU.
- `valid_read`, `valid_write`, `cmd_strobe`, `cmd_bits`, `tx_data`, `rx_data`: adaptación al CSR.
- `state`: 0 IDLE, 1 START, 2 REP_START, 3 SEND_BYTE, 4 CHECK_ACK, 5 HOLD, 6 READ_BYTE, 7 SEND_ACK_NACK, 8 STOP.
- `phase` (0–3), `tick_4x`, `bit_cnt`: temporización y recorrido de bits. El reloj completo no se vuelca para reducir el tamaño del VCD.
- `status`: 0x01 READY inicial, 0x07 READY/HOLD/DONE, 0x0D READY/DONE/ACK_ERR, 0x05 READY/DONE.
- `result_signature`, `test_step`, `result_code`, `result_a5`, `result_5a`, `result_block`: evidencia del programa C.

La prueba es de integración funcional en un SoC reducido, no validación eléctrica, física o de persistencia, ni certificación de todos los periféricos de KUBIX. Si aparece un fallo, conserva el VCD y el log para depurarlo; no alteres la cabecera o el núcleo sólo para conseguir PASS.
