# C3. Implementación técnica — Maestro I²C

**Electrónica Digital I · Universidad Nacional de Colombia · 20 puntos**

Implementación de un periférico maestro I²C con direccionamiento de esclavos de 7 bits, control mediante registros CSR y adaptación al bus de FemtoRV32. Esta entrega conserva el RTL utilizado en la validación física I6; no incorpora el desarrollo experimental I8 ni versiones anteriores descartadas.

## 1. Criterio de evaluación y alcance

La [rúbrica del curso](https://github.com/cicamargoba/digital_UN/blob/main/rubrica_evaluacion_proyecto.md#c3-implementación-técnica--20-puntos) evalúa la implementación funcional de los módulos asignados, cumplimiento de interfaces, síntesis, organización del código y reutilización de bloques suministrados. El perfil Digital 1 exige RTL conectado al bus CSR sin modificar bloques ajenos a la tarea. La [plantilla de entrega](https://github.com/cicamargoba/digital_UN/tree/main/plantilla_entregas) exige código, bancos de prueba, configuración GTKWave, Makefile y SVG estructurales.

## 2. Código fuente final

| Archivo | Función |
|---|---|
| [`i2c_master_core.v`](codigo_verilog_testbench_waveform/i2c_master_core.v) | Motor de protocolo: FSM, temporización, transmisión y recepción, ACK/NACK, START, repeated START y STOP. |
| [`peripheral_i2c.v`](codigo_verilog_testbench_waveform/peripheral_i2c.v) | Banco de registros de control y estado; módulo superior de la prueba autónoma. Instancia el motor I²C. |
| [`perip_i2c.v`](codigo_verilog_testbench_waveform/perip_i2c.v) | Módulo superior del periférico integrado; adapta los accesos del bus FemtoRV32, valida offsets y registra las lecturas. |
| [`I2_soc.patch`](integracion_soc/I2_soc.patch) | Cambios acotados en SOC.v, SOC.lpf y Makefile del repositorio de referencia, correspondientes a I2. |

La jerarquía de integración es `SOC → perip_i2c → peripheral_i2c → i2c_master_core`. Se reutiliza FemtoRV32, la lógica de selección y las memorias de la plataforma. No se modifica el procesador ni se vuelve a implementar el bus. Los tres archivos RTL son idénticos byte a byte a los de `cores/i2c/` del respaldo validado I6.

## 3. Decisiones de implementación

- **Control:** nueve estados (`ST_IDLE`, `ST_START`, `ST_REP_START`, `ST_SEND_BYTE`, `ST_CHECK_ACK`, `ST_HOLD`, `ST_READ_BYTE`, `ST_SEND_ACK_NACK`, `ST_STOP`). `ST_HOLD` retiene SCL en bajo entre comandos; un NACK de esclavo provoca STOP automático.
- **Datapath:** registros de desplazamiento de 8 bits para TX/RX, contador de bits de 3 bits, prescaler de 16 bits y contador de subfases de 2 bits. Se envía primero el bit más significativo.
- **Interfaz física:** SDA y SCL de drenador abierto (`0` o `Z`); dos etapas de sincronización de entrada. El bus requiere pull-ups. La lógica contempla espera de SCL en Q2, sin certificar todos los escenarios de clock stretching.
- **Temporización:** reloj de 25 MHz; frecuencia nominal `fSCL = fclk / [4 × (prescaler + 1)]`. Valor por defecto 62 (99,2 kHz nominales); se usó 249 (25 kHz nominales) en las pruebas físicas. En los estados ordinarios de bits, SCL se libera en Q2 y baja en Q3; no se afirma un duty cycle del 50 % ni conformidad temporal completa a 100 kHz.
- **Adaptador de bus:** decodificación externa de la ventana `0x00460000–0x0046FFFF`, selección `cs[7]`, offsets exactos de 16 bits, escrituras completas (`wmask=0xF`) y lectura registrada. Se evita el alias de registros del módulo interno sin alterar el motor validado. El reset hardware es síncrono activo alto y se obtiene invirtiendo `resetn` del SoC.

| Registro | Dirección | Acceso | Función |
|---|---|---|---|
| CTRL | `0x00460000` | R/W | Bits 0 START, 1 STOP, 2 WRITE, 3 READ, 4 RW, 5 SW_RST; dirección de esclavo [14:8]. |
| STATUS | `0x00460004` | R | READY, BUS_HOLD, DONE, ACK_ERR (bits 0–3). |
| DATA | `0x00460008` | R/W | Escritura TX; lectura RX. |
| PRESCALER | `0x0046000C` | R/W | Divisor de 16 bits. |

El software debe esperar la aceptación y terminación de cada comando; no se encolan comandos durante una transacción. DONE permanece hasta el próximo comando aceptado o reset. SW_RST reinicia el motor, no el banco CSR. La explicación del driver y el firmware corresponde a C4.

## 4. Evidencia de síntesis

Se distinguen tres alcances; las cifras del SoC no representan el consumo aislado del periférico.

| Recurso | Periférico autónomo (`peripheral_i2c`) | SoC de referencia I2 | Prototipo diagnóstico I6 (post-P&R) |
|---|---:|---:|---:|
| LUT4 | 196 | 3347 | — |
| TRELLIS_FF | 98 | 968 | 1096 |
| TRELLIS_COMB | — | — | 2618 |
| DP16KD | 0 | 7 | 2 |
| Celdas totales Yosys | 354 | 5986 | — |
| `check` final de Yosys | 0 problemas | 0 problemas | 0 problemas |

La síntesis autónoma reporta dos buffers triestado, correspondientes al bus I²C. Los registros originales I2/I6 también muestran advertencias y comprobaciones intermedias de señales sin driver en periféricos inactivos del SoC; no equivalen a cero advertencias. El resultado final de nextpnr para I6 fue 71,98 MHz, aprobado para el reloj objetivo de 25 MHz. No es una medición de frecuencia SCL.

Evidencias: [extracto histórico de síntesis autónoma](evidencias/sintesis_peripheral_i2c_extracto.txt), [síntesis I2](evidencias/I2_synth.log), [síntesis I6](evidencias/I6_synth.log), [place & route I6](evidencias/I6_pnr.log). El primer archivo es una captura textual compartida por el estudiante; los otros tres son registros originales recuperados del respaldo. I6 es una variante diagnóstica de SoC, no la consola compartida completa.

## 5. Reproducción sin programar hardware

En OSS CAD Suite, desde esta carpeta:

```bash
cd codigo_verilog_testbench_waveform
make sim
make sim_post_syn
make sim_wrapper
make synth_wrapper
make svg
```

`make sim` y `make sim_post_syn` usan el banco original [`i2c_master_TB.v`](codigo_verilog_testbench_waveform/i2c_master_TB.v), que contiene el modelo de esclavo. `make sim_wrapper` usa [`perip_i2c_TB.v`](codigo_verilog_testbench_waveform/perip_i2c_TB.v) y el mismo modelo. `make synth_wrapper` verifica el módulo superior integrado por separado. La simulación RTL y post-síntesis histórica aprobaron ACK a 0x68, NACK a 0x50 y lectura 0x25 del registro 0x07; el banco I1 aprobó el contrato CSR y transacciones I²C. La cobertura detallada se documentará en C5.

La [captura VCD histórica](evidencias/i2c_master_TB.vcd) se puede inspeccionar con el [archivo GTKWave](codigo_verilog_testbench_waveform/i2c_master_TB_sim.gtkw):

```bash
gtkwave ../evidencias/i2c_master_TB.vcd i2c_master_TB_sim.gtkw
```

Los objetivos escriben exclusivamente en `resultados/`. `make svg` requiere Yosys y Graphviz y genera tres SVG estructurales en `resultados/svg/`. Una vez generados, copiar esos SVG al directorio de código, no subir las netlists JSON ni archivos ejecutables:

```bash
cp resultados/svg/*.svg .
```

El Makefile consolidado se preparó para esta entrega; no fue ejecutado aquí por falta de herramientas HDL. Los tres SVG estructurales fueron generados exitosamente por el estudiante. La prueba del núcleo está incluida en el banco integrado, no en un testbench unitario independiente; si se exige estrictamente un banco por módulo, queda pendiente añadirlo y validarlo. No es necesario repetir programación física para completar estos archivos.

### Diagramas estructurales generados

- [i2c_master_core.svg](codigo_verilog_testbench_waveform/i2c_master_core.svg)
- [peripheral_i2c.svg](codigo_verilog_testbench_waveform/peripheral_i2c.svg)
- [perip_i2c.svg](codigo_verilog_testbench_waveform/perip_i2c.svg)

Se sustituyó netlistsvg por Yosys y Graphviz debido a
la incompatibilidad con puertos inout y estados de
alta impedancia Z. La modificación se limita al
objetivo svg del Makefile y conserva intacto el RTL.

## 6. Integración con el repositorio del curso

Consultar [instrucciones del parche](integracion_soc/README.md). La conexión real, el firmware y la demostración física se documentan en C4 y C6, respectivamente. La entrega C3 conserva una sola copia de los tres módulos propios, de modo que los demás criterios pueden enlazarla sin duplicar código.

## 7. Correspondencia con la rúbrica

| Aspecto evaluado | Evidencia |
|---|---|
| Módulos asignados implementados | Tres archivos RTL finales de la sección 2. |
| Interfaz conforme al sistema | Adaptador `perip_i2c`, tabla CSR, parche I2. |
| Código sintetizable | Registros Yosys autónomo, I2 e I6; P&R I6. |
| Organización y reutilización | Jerarquía explícita, módulos separados, cambios localizados en el SoC suministrado. |
| Función demostrada | Simulación histórica y validación I6, con pruebas detalladas reservadas a C5/C6. |

**Límites:** no se certifican todas las condiciones eléctricas de I²C, clock stretching prolongado ni la consola completa. La prueba posterior I8 de persistencia quedó suspendida por comunicación JTAG; no se programó la flash y no altera el resultado histórico de I6. No se asigna una nota al propio trabajo. El banco unitario independiente permanece pendiente si la plantilla lo exige estrictamente.

## 8. Integridad

Desde la raíz de C3: `sha256sum -c SHA256SUMS`. El manifiesto cubre los archivos entregados inicialmente; actualizarlo si se incorporan SVG u otros archivos.
