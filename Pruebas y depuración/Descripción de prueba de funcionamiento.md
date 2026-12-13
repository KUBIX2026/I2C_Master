# Demostración en FPGA Colorlight

## 1. Objetivo y alcance

Esta carpeta documenta la **prueba de integración I9**: la validación en hardware real del periférico **I²C Master** implementado en una FPGA **Colorlight 5A-75E V8.2**, comunicándose con una memoria EEPROM externa **FT24C256A**.

La prueba consiste en escribir y leer datos en la EEPROM mediante comandos enviados desde el computador, y verificar el comportamiento del bus con **dos medios independientes**: un monitor serial del nivel de la línea SDA y un osciloscopio sobre SDA y SCL.

### Organización

- `I9_CRIUS_definitivo/`: proyecto de síntesis, restricciones de pines, bitstream, herramienta host y evidencias de la prueba.
- Este README: describe el montaje, la instrumentación, el procedimiento y los resultados.

---

## 2. Plataforma y equipos

| Elemento | Descripción |
|---|---|
| Tarjeta FPGA | Colorlight 5A-75E V8.2 (Lattice ECP5-25K, CABGA256) |
| Reloj del sistema | 25 MHz |
| Adaptador UART/programación | **FT232RL**: programa la FPGA y envía los comandos de lectura y escritura desde el computador |
| Adaptador de monitoreo | **Crius FTDI Tool** (segundo USB-UART, en otro puerto USB del computador): registra los cambios de nivel de la línea SDA |
| Memoria | **FT24C256A** (EEPROM I²C de 256 Kbit) |
| Instrumento | Osciloscopio de dos canales: `[completar marca y modelo]` |

**Frecuencia de SCL esperada.** Con reloj de 25 MHz y prescaler de reset igual a 62:

$$f_{SCL} = \frac{f_{CLK}}{4\,(PRESCALER+1)} = \frac{25\,000\,000}{4\,(62+1)} \approx 99.2\ \text{kHz}$$

Es decir, una operación aproximada de 100 kHz, que se contrasta con la medición del osciloscopio (sección 6).

---

## 3. Montaje

### 3.1 Conexiones

| Conexión | Origen | Destino | Observación |
|---|---|---|---|
| SDA | Colorlight, `J1` pin 5 | Pin SDA de la EEPROM | Línea bidireccional *open-drain* |
| SCL | Colorlight, `J1` pin 6 | Pin SCL de la EEPROM | Reloj del bus |
| Monitor de SDA | Colorlight, `J1` pin 1 (misma señal SDA) | Pin RX del Crius FTDI Tool | Solo lectura del nivel de la línea |
| Programación y comandos | FT232RL ↔ Colorlight | Computador (USB) | Pines utilizados: `[completar]` |
| Medición | Osciloscopio, canales 1 y 2 | SDA y SCL en la EEPROM | Sondas conectadas donde llegan las líneas a la memoria |
| Referencia | GND común | FPGA, EEPROM, adaptadores y osciloscopio | — |



### 3.3 Esquema de conexión

```text
                          USB                                  USB
   ┌───────────────┐   ┌────────┐                          ┌──────────────┐
   │  Computador   │◄─►│ FT232RL│◄──── programación ──────►│              │
   │               │   └────────┘      + comandos           │  Colorlight  │
   │  Terminal de  │                                        │  5A-75E V8.2 │
   │  comandos     │                                        │              │
   │               │   ┌────────┐                           │  J1.5 = SDA ─┼──┬──────────┐
   │  Terminal de  │◄──│ Crius  │◄── RX ── J1.1 (SDA) ──────┤  J1.6 = SCL ─┼──┼──┐       │
   │  monitoreo    │   │ FTDI   │                           └──────────────┘  │  │       │
   └───────────────┘   └────────┘                                             ▼  ▼       │
                                                                       ┌───────────────┐ │
                                       ┌──────────────┐                │ FT24C256A     │ │
                                       │ Osciloscopio │◄── CH1 (SDA) ──┤ SDA       SCL │ │
                                       │              │◄── CH2 (SCL) ──┤               │ │
                                       └──────────────┘                └───────────────┘ │
                                                                                         │
                                                              pull-ups en SDA y SCL ◄────┘
```

### 5.2 conección de los elementos del montaje

<img width="1178" height="661" alt="image" src="https://github.com/user-attachments/assets/b66c13e0-5883-47a9-8a2a-aa01efe2f391" />

<img width="1178" height="652" alt="image" src="https://github.com/user-attachments/assets/cdfef2f6-f1ed-4602-8ab7-f98d1ecedc10" />

![Montaje para la prueba: Colorligth, FT232RL, Crius FTDI TOOL, EEPROM FT24C236A]
---

## 4. Instrumentación de verificación

La prueba se observa simultáneamente por tres canales:

| Canal | Equipo | Qué registra |
|---|---|---|
| **Terminal de comandos** | FT232RL | Comandos de lectura y escritura enviados a la FPGA y respuestas recibidas |
| **Terminal de monitoreo** | Crius FTDI Tool (RX en `J1` pin 1) | Cambios de nivel de la línea SDA |
| **Osciloscopio** | Dos sondas en SDA y SCL (lado EEPROM) | Forma de onda de ambas líneas durante cada transacción |

El monitoreo con el Crius es independiente del camino de comandos: confirma que la actividad ocurre sobre la línea SDA real y no solo en el computador.

---

## 5. Prueba de integración I9

### 5.1 Procedimiento

1. Cargar el bitstream en la Colorlight a través del FT232RL.
2. Abrir las dos terminales (comandos y monitoreo) y preparar el osciloscopio sobre SDA y SCL.
3. Escribir un dato de prueba en una dirección interna conocida de la EEPROM mediante un comando de escritura.
4. Esperar a que la EEPROM termine su ciclo interno de escritura (t<sub>WR</sub> ≤ 5 ms).
5. Leer la misma dirección mediante un comando de lectura.
6. Comparar el dato leído con el dato escrito y revisar, en las tres vías de observación, la actividad del bus.


---

## 6. Resultados

### 6.1 Terminal de comandos

<img width="1366" height="728" alt="Captura de pantalla de 2026-12-11 15-49-22 (1)" src="https://github.com/user-attachments/assets/d6a15874-0dc5-41b6-b18b-ba34a1c9855c" />

<img width="654" height="476" alt="Captura de pantalla de 2026-12-11 15-44-05" src="https://github.com/user-attachments/assets/04afffbf-57c2-4856-846c-b0da5bc8f22a" />


![Terminal de comandos: escritura y lectura]
*Figura 3. Comandos de escritura y lectura enviados por el FT232RL y respuesta obtenida.*

### 6.2 Terminal de monitoreo (Crius FTDI Tool)

<img width="654" height="476" alt="Captura de pantalla de 2026-12-11 15-44-50" src="https://github.com/user-attachments/assets/9d48e671-43af-4cd6-a249-b1615b81ebc1" />

<img width="958" height="642" alt="image" src="https://github.com/user-attachments/assets/59fd823d-42f2-40d8-b122-e5930f447d19" />


![Terminal de monitoreo de SDA]
*Figura 4. Registro de los cambios de nivel de la línea SDA durante la transacción.*

### 6.3 Osciloscopio

<img width="1600" height="1200" alt="image" src="https://github.com/user-attachments/assets/4b700598-93a0-4bdc-bf4d-8010bbc0bb8b" />

![Osciloscopio: transacción de I2C a EEPROM]
*Figura 5. SDA y SCL durante la transacción a la EEPROM.*

<img width="1280" height="720" alt="image" src="https://github.com/user-attachments/assets/f86d9a04-f24b-4853-a358-08f157dbb603" />
<img width="1280" height="720" alt="image" src="https://github.com/user-attachments/assets/0a5115db-929d-432e-9bef-705c116024a4" />


![Osciloscopio: transacción de lectura]
*Figura 6. SDA y SCL durante una trama de comunicacón con la EEPROM.*



## 7. Trazabilidad de artefactos

| Artefacto | Estado / dato |
|---|---|
| Bitstream utilizado | `[nombre del archivo]` |
| SHA-256 del bitstream | `[completar]` |
| Herramienta de síntesis y versión | `[completar]` |
| Restricciones de pines (`.lpf`) | `[completar]`; confirmar que `J1.5`, `J1.6` y `J1.1` coincidan con los pines de FPGA asignados a SDA, SCL y al monitor |
| Fecha de generación | `[completar]` |

Estructura esperada de la carpeta:

```text
demo_colorlight/
├── README.md
└── I9_CRIUS_definitivo/
    ├── top.v · i9_system.v · top.lpf · build.sh
    ├── i2c_master_core.v · peripheral_i2c.v · perip_i2c.v
    ├── firmware/
    ├── host/
    ├── bitstream/
    └── evidencias/   (capturas de las secciones 3 y 6)
```

---

## 8. Relación con el resto del repositorio

- [`../README.md`](../README.md): descripción general del periférico y criterios del proyecto.
- [`../rtl/README.md`](../rtl/README.md): implementación Verilog.
- [`../firmware/README.md`](../firmware/README.md): driver C y operaciones sobre la EEPROM.
- [`../docs/Especificaciones_y_restricciones.md`](../docs/Especificaciones_y_restricciones.md): interfaces, mapa MMIO y restricciones.
- [`../diagramas/Modelo_y_arquitectura_I2C.md`](../diagramas/Modelo_y_arquitectura_I2C.md): modelo y arquitectura del controlador.
- [`../diagramas/Almacenamiento_y_visualizacion_de_puntajes.md`](../diagramas/Almacenamiento_y_visualizacion_de_puntajes.md): almacenamiento de puntajes en la EEPROM.
