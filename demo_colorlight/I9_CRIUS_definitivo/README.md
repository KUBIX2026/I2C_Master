# Demostración en FPGA Colorlight

## 1. Objetivo y alcance

Esta carpeta documenta la integración física del periférico **I²C Master** en la plataforma FPGA **Colorlight 5A-75E V8.2**, basada en una FPGA **Lattice ECP5-25K**. La demostración conecta el sistema implementado en la FPGA con una memoria EEPROM externa **AT24C256**, utilizando el bus I²C.

La integración también contempla interfaces auxiliares para programar la FPGA y comunicarse con el computador. La documentación distingue la información que aparece en los archivos del repositorio de la configuración física indicada por el equipo.

### Organización

- `I9_CRIUS_definitivo/`: carpeta reservada para el proyecto de síntesis, restricciones físicas, bitstream, firmware/host y evidencias de ejecución.
- Este README: describe la plataforma, las conexiones conocidas, el flujo de integración y el estado de los artefactos recibidos.

## 2. Plataforma FPGA

| Parámetro | Configuración |
|---|---|
| Tarjeta | Colorlight 5A-75E V8.2 |
| FPGA | Lattice ECP5-25K |
| Encapsulado | CABGA256 |
| Reloj de entrada | 25 MHz |
| Pin de reloj | P6 |
| Reset | R7 |

La especificación del periférico también establece un reloj del sistema de 25 MHz y un valor de reset del prescaler igual a 62. Con la relación documentada:

\[
f_{SCL} = \frac{f_{CLK}}{4(PRESCALER+1)}
\]

se obtiene:

\[
f_{SCL} = \frac{25\,000\,000}{4(62+1)}
\approx 99.2\,\text{kHz}
\]

Por tanto, el valor predeterminado corresponde aproximadamente a una operación I²C de 100 kHz. El valor real depende del reloj que llegue al bloque y del prescaler efectivamente programado por el firmware.

## 3. Asignación de pines

La asignación indicada para esta plataforma es:

| Señal | Pin FPGA | Función |
|---|---:|---|
| `clk` | P6 | Reloj de referencia de 25 MHz. |
| `reset` | R7 | Entrada de reinicio de la plataforma. |
| `SDA` | E3 | Línea bidireccional de datos I²C. |
| `SCL` | D3 | Línea de reloj I²C. |
| UART TX de la placa | C4 | Transmisión serial desde la FPGA hacia el exterior. |
| UART RX de la placa | D4 | Recepción serial hacia la FPGA. |

Estas asignaciones deben quedar reflejadas en el archivo de restricciones de pines (`.lpf`) del proyecto de implementación. **El archivo `.lpf` no está incluido en el ZIP recibido**, por lo que en esta revisión no fue posible comprobar que las asignaciones de la tabla coincidan con las restricciones realmente utilizadas por la síntesis.

## 4. Distribución de componentes y adaptadores

| Componente | Función | Estado de la información |
|---|---|---|
| Colorlight 5A-75E V8.2 | FPGA principal que ejecuta el sistema y el periférico I²C Master. | Plataforma indicada por el equipo. |
| FT232RL azul | Interfaz JTAG para programación y acceso al TAP de la FPGA. | Uso indicado por el equipo; falta el archivo de configuración y evidencia del cableado en el ZIP. |
| FT232RL rojo | Adaptador previsto para comunicación UART con el computador. | La función se debe contrastar con el cableado real y el programa host. |
| AT24C256 | Memoria EEPROM esclava del bus I²C. | Dispositivo indicado para la demostración; no se incluyen fotografías ni registro de la conexión en el ZIP. |

### 4.1 JTAG

La distribución indicada por el equipo asigna el FT232RL azul a JTAG. Su función es permitir la comunicación con el TAP de la FPGA y realizar la programación del dispositivo.

Para reproducir esta etapa se necesita conservar el archivo de configuración JTAG, el procedimiento de conexión y el comando exacto de programación. Esos elementos no aparecen en el ZIP analizado.

### 4.2 UART

La asignación de la placa identifica:

- `J1.1` / `C4`: UART TX de la placa.
- `J1.2` / `D4`: UART RX de la placa.

La conexión del adaptador USB-UART debe cruzar TX y RX (TX del adaptador hacia RX de la placa, y TX de la placa hacia RX del adaptador) y compartir GND. La velocidad, paridad y demás parámetros seriales deben obtenerse del firmware y del programa host.

El ZIP recibido no contiene `host/control.py`, por lo que no es posible confirmar desde el código el puerto serie, el *baud rate*, el formato de mensajes ni el uso concreto del FT232RL rojo.

## 5. Conexión de la EEPROM AT24C256A

El periférico implementa las líneas I²C como señales **Open-Drain**: el maestro puede llevar SDA/SCL a nivel bajo o liberar la línea (`Z`); no debe forzar activamente el nivel alto. El nivel alto se obtiene mediante resistencias pull-up.

| Señal | Pin FPGA | Conexión |
|---|---:|---|
| SDA | E3 | Línea de datos de la AT24C256A. |
| SCL | D3 | Línea de reloj de la AT24C256A. |
| GND | GND común | Referencia eléctrica compartida. |
| VCC | Según especificación del componente y montaje | Alimentación de la EEPROM. |

### Requisitos de conexión que deben verificarse en el montaje

1. Alimentación de la AT24C256A dentro del rango permitido por la hoja de datos del componente utilizado.
2. Resistencias pull-up en SDA y SCL, conectadas a una tensión compatible con la FPGA y la EEPROM.
3. GND común entre la FPGA y la memoria.
4. Pines de dirección del dispositivo conectados de forma definida.
5. Continuidad entre los pines E3/D3 de la FPGA y las señales SDA/SCL de la memoria.
6. Ausencia de conexiones que hagan que dos dispositivos conduzcan activamente un nivel alto sobre el bus.

La documentación del firmware y del caso de uso utiliza `0x50` como dirección I²C de 7 bits de ejemplo para la EEPROM. La dirección efectiva depende de las conexiones de los pines de dirección del componente y debe verificarse en el montaje. No se debe confundir la dirección de 7 bits con el byte de dirección que incluye el bit R/W.

El ZIP no contiene un esquema eléctrico, fotografía del montaje ni valores de resistencias pull-up; por eso esos valores no se especifican como si hubieran sido medidos o comprobados.

## 6. Relación con los módulos del periférico

La demostración física debe utilizar la misma jerarquía funcional que se documenta en el RTL:

```text
Procesador / sistema SoC
        │
        ▼
    perip_i2c
Adaptación del bus del procesador
        │
        ▼
  peripheral_i2c
Registros de control, estado y datos
        │
        ▼
  i2c_master_core
FSM y temporización del protocolo
        │
        ├── SCL ──────────────┐
        └── SDA ──────────────┤
                              ▼
                         AT24C256
```

Los módulos disponibles en el ZIP principal están ubicados en `rtl/`:

| Archivo | Responsabilidad |
|---|---|
| `perip_i2c.v` | Adaptador de bus del procesador y decodificación de offsets. |
| `peripheral_i2c.v` | Registros MMIO y conexión con el núcleo I²C. |
| `i2c_master_core.v` | Máquina de estados, generación temporal y control de SCL/SDA. |

La carpeta de demostración debería conservar las copias exactas de los módulos utilizados en la compilación física, junto con su procedencia o hash. El Makefile de `rtl/` contempla una verificación de origen mediante `ORIGINAL.sha256` y comparación de fuentes, pero los archivos y rutas que espera no están presentes en el ZIP recibido.

## 7. Herramientas, síntesis y programación

### Información disponible

El `rtl/Makefile` del repositorio define un objetivo:

```bash
make synth-demo
```

Ese objetivo ejecuta:

```bash
cd demo_colorlight/I9_CRIUS_definitivo && bash build.sh
```

Por tanto, el procedimiento de síntesis de la demostración está delegado al script `build.sh` dentro de `I9_CRIUS_definitivo/`.

### Limitación de la copia recibida

En el ZIP analizado no están incluidos:

- `demo_colorlight/I9_CRIUS_definitivo/build.sh`;
- fuentes `top.v` y `i9_system.v`;
- restricciones `top.lpf`;
- configuración `host/jtag.cfg`;
- herramienta host `host/control.py`;
- archivo de bitstream;
- logs de síntesis o programación.

En consecuencia, se puede identificar el objetivo declarado por el Makefile, pero no reconstruir el comando interno de síntesis, la herramienta/versión, el dispositivo seleccionado en el script ni el nombre del bitstream generado. No debe afirmarse que `make synth-demo` se ejecutó correctamente con esta copia.

## 8. Bitstream y trazabilidad

No se encontró un bitstream (`.bit`, `.svf` u otro formato) dentro de `I2C_Master-main.zip`. Tampoco se recibió un log que permita identificar fecha de construcción, herramienta, dispositivo o hash del archivo programado.

Cuando se incorpore el artefacto, registrar:

| Dato | Información que debe consignarse |
|---|---|
| Nombre del bitstream | Nombre exacto generado por `build.sh`. |
| Formato | Extensión y formato de salida. |
| Herramienta | Nombre y versión de síntesis/implementación. |
| Dispositivo | Lattice ECP5-25K, encapsulado CABGA256 (confirmar selección en el proyecto). |
| Fecha de generación | Fecha de la construcción reproducible. |
| Hash SHA-256 | Identificador del archivo programado. |
| Resultado | Resultado del proceso de síntesis y programación, con log. |

## 9. Pruebas y resultados de hardware

La prueba funcional que corresponde a esta demostración debe verificar la comunicación real entre la FPGA y la EEPROM. Como mínimo:

1. Inicializar el periférico I²C y configurar el prescaler.
2. Verificar que la EEPROM responde a su dirección.
3. Escribir un dato o patrón de prueba en una dirección interna conocida.
4. Finalizar la transacción y esperar a que la EEPROM complete su ciclo de escritura.
5. Leer nuevamente la misma dirección.
6. Comparar el dato leído con el dato escrito.
7. Registrar el resultado y cualquier error ACK/NACK.

El firmware del repositorio incluye funciones orientadas a `probe`, escritura y lectura de EEPROM, además de un ejemplo de patrón de cuatro bytes. Sin embargo, el ZIP no contiene una evidencia de ejecución en la Colorlight: no hay captura UART, log de prueba, fotografía del montaje ni reporte de programación.

Por tanto, esta revisión documenta el procedimiento que debe comprobarse, pero **no declara aprobada ni ejecutada la prueba física**.

## 10. Archivos que deben incorporarse a `I9_CRIUS_definitivo/`

La estructura esperada para completar la demostración es:

```text
demo_colorlight/
├── README.md
└── I9_CRIUS_definitivo/
    ├── README.md
    ├── top.v
    ├── top.lpf
    ├── i9_system.v
    ├── i2c_master_core.v
    ├── peripheral_i2c.v
    ├── perip_i2c.v
    ├── build.sh
    ├── ORIGINAL.sha256
    ├── firmware/
    │   └── main.c
    ├── host/
    │   ├── control.py
    │   └── jtag.cfg
    ├── bitstream/
    └── evidencias/
        ├── sintesis.log
        ├── programacion_jtag.log
        ├── prueba_eeprom.log
        └── montaje_colorlight.jpg
```

Este árbol es una **organización objetivo**, no un inventario de archivos que ya estén presentes. Los nombres y ubicaciones definitivos deben ajustarse a los archivos originales que se incorporen.

## 11. Estado del material revisado

Se revisó el contenido del archivo `I2C_Master-main.zip`. En esa copia, `demo_colorlight/I9_CRIUS_definitivo/` contiene únicamente un README. Los módulos RTL generales están en `rtl/`, el firmware C está en `firmware/`, y el Makefile hace referencia a fuentes y scripts de demostración que no están incluidos en el ZIP.

### Resumen de verificación

| Requisito de la demostración | Estado en el ZIP revisado |
|---|---|
| Modelo de tarjeta y FPGA | Identificado mediante la información de plataforma indicada para el montaje; falta corroboración desde el proyecto de síntesis. |
| Frecuencia y pines | Valores documentados; no fue posible contrastarlos con un `.lpf` porque no está incluido. |
| Herramienta y versión | No verificable: falta `build.sh` y el log de síntesis. |
| Comando/procedimiento | El Makefile declara `make synth-demo`, que delega en `build.sh`; el script no está incluido. |
| Restricciones de pines | No verificable: falta `top.lpf`. |
| Conexiones SCL/SDA | Asignación indicada: SDA E3 y SCL D3; falta esquema/foto del cableado. |
| Bitstream | No incluido. |
| EEPROM | AT24C256 indicada para el montaje; faltan evidencia de alimentación y pull-ups. |
| Prueba física | No hay logs, capturas ni fotografías de ejecución en la copia revisada. |
| JTAG/UART | La distribución de adaptadores está indicada por el equipo; faltan configuración y evidencias de conexión. |

## 12. Relación con el resto del repositorio

- [`../README.md`](../README.md): descripción general del periférico y criterios del proyecto.
- [`../rtl/README.md`](../rtl/README.md): implementación Verilog.
- [`../firmware/README.md`](../firmware/README.md): driver C y operaciones EEPROM.
- [`../docs/Especificaciones_y_restricciones.md`](../docs/Especificaciones_y_restricciones.md): interfaces, mapa MMIO y restricciones.
- [`../diagramas/Modelo_y_arquitectura_I2C.md`](../diagramas/Modelo_y_arquitectura_I2C.md): modelo y arquitectura del controlador.
- [`../diagramas/Almacenamiento_y_visualizacion_de_puntajes.md`](../diagramas/Almacenamiento_y_v
