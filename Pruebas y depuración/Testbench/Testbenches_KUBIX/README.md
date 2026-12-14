# Testbenches I2C — KUBIX

Bancos de prueba independientes para la revisión final del I2C Master y un cuarto banco de integración con FemtoRV32. Los tres RTL y las dos cabeceras C son copias exactas de KUBIX. No se modifica el protocolo. La simulación del CPU reutiliza el paquete anterior y su firmware compilado; no se sustituye la evidencia ya generada localmente.

## Ejecución

Con OSS CAD Suite activo, desde esta carpeta:

```bash
bash run_tests.sh core
bash run_tests.sh csr
bash run_tests.sh wrapper
bash run_tests.sh cpu
```

Para ejecutar las cuatro secuencialmente: `bash run_tests.sh all`. El script se detiene ante el primer fallo; cada prueba ejecutada deja su log y VCD en `build/`. Cada banco tiene timeout y comprobaciones `$fatal`, por lo que los mensajes PASS sólo se imprimen tras superar sus condiciones. No se incluye ningún VCD ni PASS nuevo prefabricado. No se pudo ejecutar Icarus en el entorno de preparación (no instalado); los nuevos bancos requieren validación local.

## Abrir GTKWave

| Banco | Comando |
|---|---|
| Núcleo | `gtkwave build/i2c_core.vcd i2c_core.gtkw` |
| CSR | `gtkwave build/i2c_csr.vcd i2c_csr.gtkw` |
| Wrapper | `gtkwave build/i2c_wrapper.vcd i2c_wrapper.gtkw` |
| CPU | `gtkwave build/kubix_i2c.vcd kubix_i2c.gtkw` |

## Qué mostrar al docente

| Archivo | Alcance y criterio esperado | Señales |
|---|---|---|
| `tests/i2c_core_tb.v` | Núcleo sin CPU: escribir A5/5A en 0123/0124 de la misma página, leer consecutivamente, repeated START, ACK del maestro intermedio, NACK final, NACK de dirección ausente, STOP automático, retener SCL durante STOP y reset por software. | step, scl, sda, cmd_bits, status, state, phase, bit_cnt, rx_data, waiting_stretch |
| `tests/i2c_csr_tb.v` | CSR interno: valores de reset, truncamiento TX y prescaler, DATA lee RX, STATUS no escribible, selección, pulso cmd_strobe, dirección retenida si no hay START, DONE/ACK_ERR no borrados al leer, reset por software y hardware. | addr, cs, rd, wmask, d_in, d_out, cmd_strobe, slave_addr, status |
| `tests/i2c_wrapper_tb.v` | Interfaz externa y decodificador/MUX reducido: 0x00450000/cs[3], escritura de palabra completa, bloqueo de máscara parcial, acceso ajeno (0x00460000), alias y desalineación rechazados, rd/wr simultáneos, STATUS protegido, lectura registrada y retenida, reset, ACK/NACK. | mem_addr, cs, rd, wr, mem_wmask, valid_addr, valid_read, valid_write, i2c_dout, mem_rdata |
| `tests/kubix_i2c_tb.v` | CPU real + firmware C con cabecera KUBIX + modelo de latencia ROM + MMIO + EEPROM: firma final 600D600D, 19 pasos, A5/5A, bloque 484F cruzando página mediante escrituras independientes, NACK 0D, STOP 05. | cpu.PC, mem_addr, cs, mem_rdata, result_signature, test_step, result_code, SDA/SCL |

Los números de paso se muestran en decimal/hexadecimal según la configuración de GTKWave. Los estados del núcleo: 0 IDLE, 1 START, 2 REP_START, 3 SEND_BYTE, 4 CHECK_ACK, 5 HOLD, 6 READ_BYTE, 7 SEND_ACK_NACK, 8 STOP. STATUS: 01 inicial, 07 ACK/retención, 0D NACK/STOP, 05 STOP satisfactorio. Prescaler de reset 62; prueba 269, 25 kHz nominales a 27 MHz.

El banco CSR verifica el contrato interno; el bloqueo de máscaras parciales y alias pertenece al wrapper, no al CSR. La prueba CPU reutiliza la simulación reducida anterior: no incluye todos los periféricos ni el controlador SPI físico. El modelo EEPROM es conductual, no certifica persistencia, rollover, ni tiempos eléctricos. El nuevo banco de núcleo añade una retención externa controlada de SCL durante STOP; no es una certificación exhaustiva de clock stretching.

## Incorporar al repositorio existente

Si ya subiste la simulación anterior, basta con agregar `tests/i2c_core_tb.v`, `tests/i2c_csr_tb.v`, `tests/i2c_wrapper_tb.v`, `run_tests.sh`, los tres nuevos `.gtkw` y este README (conservar el anterior como `README_integracion_CPU.md`). No sobrescribas tus VCD o logs reales. Tras ejecutar, puedes subir también los tres VCD y logs nuevos si superan las pruebas; si el tamaño lo exige, convierte a FST. El ZIP completo permite reproducir las pruebas sin depender de otras carpetas.

Para detalles del firmware y el banco de integración previo, ver [README_integracion_CPU.md](README_integracion_CPU.md).
