# Almacenamiento de Puntuaciones: Especificaciones de la EEPROM FT24C256A

Esta sección describe las **especificaciones de la memoria EEPROM externa** empleada para almacenar los puntajes mas altos obtenidos en los juegos de KIBIX: pines, diagrama de bloques, organización de memoria, direccionamiento de páginas y modos de operación. El detalle de las tramas y de la secuencia del protocolo I²C se explica en la sección del repositorio dedicada a dicho protocolo.

> **Referencia:** *Fremont Micro Devices FT24C256A – Two-Wire Serial EEPROM 256K (8-bit wide)*, DS24C256-A2. Las figuras y tablas citadas provienen de ese datasheet.

---

## Tabla de contenido

1. [Rol de la memoria en el sistema](#1-rol-de-la-memoria-en-el-sistema)
2. [Características generales](#2-características-generales)
3. [Descripción de pines](#3-descripción-de-pines)
4. [Diagrama de bloques interno](#4-diagrama-de-bloques-interno)
5. [Organización de la memoria y direccionamiento](#5-organización-de-la-memoria-y-direccionamiento)
6. [Modos de operación](#6-modos-de-operación)
7. [Estados de operación del dispositivo](#7-estados-de-operación-del-dispositivo)
8. [Especificaciones eléctricas y de temporización](#8-especificaciones-eléctricas-y-de-temporización)
9. [Encapsulados y referencias de pedido](#9-encapsulados-y-referencias-de-pedido)
10. [Aplicación al almacenamiento de puntajes](#10-aplicación-al-almacenamiento-de-puntajes)

---

## 1. Rol de la memoria en el sistema

El almacenamiento de las puntuaciones se divide en dos niveles dentro del sistema embebido (SoC en FPGA):

| Nivel | Elemento | Función |
|---|---|---|
| **No volátil** | EEPROM externa FT24C256A (dirección de esclavo `0x50`) | Conserva los *High Scores* aunque se apague el sistema |
| **Volátil** | RAM del SoC (p. ej. `uint16_t current_score`) | Guarda el puntaje de la partida en curso antes de volcarlo a la EEPROM |
| **Volátil** | Registros del periférico `I2C_CTRL`, `I2C_STATUS`, `I2C_DATA` (`I2C_TXDATA` / `I2C_RXDATA`) | Interfaz entre el procesador y el bus I²C |



---

## 2. Características generales

| Característica | Valor |
|---|---|
| Capacidad | 256 Kbit = 32 768 palabras × 8 bits |
| Interfaz | Serial de 2 hilos bidireccional (I²C) |
| Tensión de alimentación (V<sub>CC</sub>) | 1.8 V a 5.5 V |
| Frecuencia máxima de SCL | 400 kHz (1.8 V, 2.5 V, 2.7 V) / 1 MHz (5 V) |
| Tamaño de página | 64 bytes (se permite escritura parcial de página) |
| Ciclo de escritura | Autotemporizado, 5 ms máx. |
| Borrado | Automático antes de escribir |
| Resistencia (*endurance*) | 1 000 000 ciclos (típico) |
| Retención de datos | 100 años |
| Corriente máxima en *standby* | < 1 µA |
| Rango de temperatura | −40 °C a 85 °C (industrial) |
| Protección de entradas | Disparador Schmitt y filtrado de ruido |
| Protección de datos | Pin `WP` para protección de escritura por hardware |
| Encapsulados | 8 terminales DIP / SOP / MSOP / TSSOP / UDFN, libres de plomo |

---

## 3. Descripción de pines



### 3.1 Distribución de pines

| Pin | Nombre | Función |
|---|---|---|
| 1 | `A0` | Entrada de dirección del dispositivo |
| 2 | `A1` | Entrada de dirección del dispositivo |
| 3 | `A2` | Entrada de dirección del dispositivo |
| 4 | `GND` | Tierra |
| 5 | `SDA` | Datos seriales (entrada / salida en drenador abierto) |
| 6 | `SCL` | Reloj serial (entrada) |
| 7 | `WP` | Protección de escritura |
| 8 | `VCC` | Alimentación |


<img width="833" height="244" alt="image" src="https://github.com/user-attachments/assets/db801d8d-c240-4ab1-a694-2f276ce35348" />

*Figura 2. Distribución de pines de la FT24C256A.*

### 3.2 Función de cada pin

- **SCL (Serial Clock):** el flanco de subida captura el dato dentro de la EEPROM; el flanco de bajada hace que la EEPROM saque el dato.
- **A2, A1, A0 (selección de dispositivo):** se conectan de forma fija a V<sub>IH</sub> o V<sub>IL</sub>. Si se dejan sin conectar, se interpretan internamente como V<sub>IL</sub> (nivel bajo). Permiten compartir el bus con hasta **8 memorias** del mismo tipo.
- **SDA (Serial Data):** línea bidireccional de drenador abierto; puede conectarse en OR cableado con otros dispositivos de drenador abierto. Requiere una resistencia *pull-up* externa a V<sub>CC</sub>.
- **WP (Write Protect):** protege todo el arreglo de memoria contra programación.

| Estado de `WP` | Escritura | Lectura |
|---|---|---|
| Sin conectar o a V<sub>IL</sub> (`GND`) | Permitida | Permitida |
| A V<sub>IH</sub> (`VCC`) | **Deshabilitada** | Permitida |

> **Configuración del proyecto:** con `A2 = A1 = A0 = GND` la dirección de 7 bits del esclavo es `1010000` = `0x50`. Para poder guardar récords, `WP` debe ir a `GND` o quedar sin conectar.

---

## 4. Diagrama de bloques interno

<img width="585" height="464" alt="image" src="https://github.com/user-attachments/assets/d50ce472-0d7c-4c8e-8186-2ce677ad8833" />
![Diagrama de bloques interno de la FT24C256A](docs/img/03_bloques_internos_eeprom.png)
*Figura 3. Diagrama de bloques interno de la EEPROM.*

| Bloque | Función |
|---|---|
| **Start/Stop Control Logic** | Detecta las condiciones START y STOP sobre `SDA` y `SCL` |
| **Slave Address Monitor** | Compara el byte de dirección recibido con el código `1010` y con el estado de los pines `A2:A0` |
| **Serial Bus Control Logic** | Coordina la recepción y transmisión serial y atiende la señal `WP` |
| **Data Address Counter** | Contador de direcciones internas (el «puntero»). Se carga con la dirección recibida y se **autoincrementa** tras cada byte |
| **Row Decoder / Column Decoder** | Seleccionan la fila (página) y la columna (byte) dentro del arreglo |
| **EEPROM Array** | Arreglo de celdas de 32 768 × 8 bits |
| **Page Data Latch** | Retiene temporalmente los bytes de una página antes de programarlos |
| **Pgm High Voltage Generation** | Genera el alto voltaje interno requerido para programar las celdas |
| **Data Reg / Sense Amp** | Registro de datos y amplificador de sensado para la lectura |
| **Dataout / ACK** | Etapa de salida que maneja `SDA` para enviar datos y el bit de reconocimiento |

---

## 5. Organización de la memoria y direccionamiento

### 5.1 Estructura de páginas

- **512 páginas × 64 bytes = 32 768 bytes.**
- El direccionamiento aleatorio de palabra requiere **15 bits** de dirección interna, enviados en **dos bytes** (alto y bajo); el bit más significativo del byte alto es *don't care*.

```text
Dirección interna de 15 bits  →  [ A14 ........ A6 | A5 ...... A0 ]
                                   └─ 9 bits ─────┘ └─ 6 bits ──┘
                                   Número de página   Byte dentro
                                   (0 a 511)          de la página (0 a 63)
```

| Rango de direcciones | Página |
|---|---|
| `0x0000` – `0x003F` | 0 |
| `0x0040` – `0x007F` | 1 |
| `0x0080` – `0x00BF` | 2 |
| … | … |
| `0x7FC0` – `0x7FFF` | 511 |



### 5.2 Dirección del dispositivo

Cada acceso comienza con una palabra de 8 bits que identifica al dispositivo y el tipo de operación:

| Bit 7 – 4 | Bit 3 | Bit 2 | Bit 1 | Bit 0 |
|---|---|---|---|---|
| `1010` (fijo) | `A2` | `A1` | `A0` | `R/W` (1 = lectura, 0 = escritura) |

- Los 4 bits más significativos (`1010`) son comunes a todas las EEPROM seriales.
- Los bits `A2:A0` deben coincidir con el estado de los pines del chip; si hay coincidencia, la EEPROM responde con reconocimiento (ACK); si no, pasa a *standby*.
- Con `A2:A0 = 000`: byte de escritura `0xA0`, byte de lectura `0xA1` (dirección de 7 bits `0x50`).


---

## 6. Modos de operación

La EEPROM mantiene un **contador de dirección interno (puntero)**. Su comportamiento difiere según la operación: en **escritura** solo se incrementan los 6 bits bajos (el puntero «da la vuelta» dentro de la página), mientras que en **lectura** se incrementa el contador completo de 15 bits (recorre toda la memoria).

### 6.1 Modos de escritura

#### Byte Write (sin puntero autoincremental)

- Escribe **un único byte** en la dirección indicada.
- Cada byte exige enviar su propia dirección interna de dos bytes.
- Al finalizar, el maestro genera el STOP y la EEPROM inicia su ciclo interno de programación (t<sub>WR</sub> ≤ 5 ms), durante el cual **ignora todas las entradas**.

<img width="709" height="266" alt="image" src="https://github.com/user-attachments/assets/bcb8d697-686b-44f6-bdff-29c9d4fd6327" />


#### Page Write (con puntero autoincremental limitado a la página)

- Permite escribir hasta **64 bytes consecutivos** en una sola transacción: el primer byte más hasta 63 adicionales.
- Tras cada byte recibido, la EEPROM **incrementa los 6 bits bajos** de la dirección; los 9 bits altos (número de página) **no cambian**.
- Si se envían más de 64 bytes, el puntero **da la vuelta (*roll over*)** al inicio de la misma página y **sobrescribe** los datos anteriores.
- Se permite la **escritura parcial de página** (menos de 64 bytes).
- Si la ráfaga empieza en la mitad de una página, el *roll over* ocurre al llegar al final de **esa** página, no de la memoria.

```text
Ejemplo: inicio en 0x0078 (byte 56 de la página 1)

  0x0078 → 0x0079 → ... → 0x007F → [roll over] → 0x0040 → 0x0041 ...
  (byte 56)             (byte 63)                (byte 0 de la MISMA página)
```

<img width="759" height="273" alt="image" src="https://github.com/user-attachments/assets/48adb5dd-184a-45ae-9d6a-512de19d20e8" />

![Roll over en Page Write](docs/img/06_page_write_rollover.png)
*Figura 6. Autoincremento y *roll over* del puntero en una escritura por páginas.*

#### Acknowledge Polling (verificación de fin de escritura)

Mecanismo para saber cuándo terminó la programación interna sin esperar los 5 ms completos: mientras la EEPROM esté programando, **no responde ACK** a una nueva dirección de dispositivo; cuando termina y vuelve a *standby*, **responde ACK** y queda lista para otra operación.

<img width="494" height="271" alt="image" src="https://github.com/user-attachments/assets/f4efa61e-69e3-427f-b35f-3608266b6f99" />

![Flujo de Acknowledge Polling](docs/img/07_ack_polling.png)
*Figura 7. Diagrama de flujo del sondeo de ACK.*

### 6.2 Modos de lectura

#### Current Address Read (puntero autoincremental, sin cargar dirección)

- Lee el byte apuntado por el contador interno, que contiene **la última dirección leída o escrita más uno**.
- El contador **se conserva mientras no se corte la alimentación** del dispositivo.
- Entrega **un byte** y autoincrementa el contador.

#### Sequential Read (puntero autoincremental continuo)

- Lectura de **múltiples bytes consecutivos** sin reenviar direcciones: tras cada byte, el contador interno se incrementa automáticamente.
- Se puede iniciar desde una *Current Address Read* o desde una *Random Read*.
- Continúa mientras el maestro siga confirmando cada byte recibido.
- A diferencia de la escritura, **el contador cruza los límites de página**; al llegar a la última dirección válida (`0x7FFF`) **vuelve a `0x0000`**.

- <img width="792" height="273" alt="image" src="https://github.com/user-attachments/assets/d4ffe381-f457-4b17-8f43-cbd699381d2e" />


#### Random Read (carga del puntero con dirección arbitraria)

- Permite leer desde **cualquier dirección** de la memoria.
- Se realiza en dos pasos: primero se **carga el contador interno** con la dirección deseada mediante un *dummy write* (se envía la dirección sin escribir datos, por lo que no se modifica el contenido), y luego se ejecuta una *Current Address Read* (o *Sequential Read*) mediante un `Repeated START`.
- Una vez emitido el START de la lectura, la EEPROM aborta cualquier proceso de programación interno pendiente y ejecuta la nueva instrucción.

<img width="804" height="274" alt="image" src="https://github.com/user-attachments/assets/2126ebf5-3fbf-4396-aa00-df88c0a2e117" />

![Comportamiento del puntero en los modos de lectura](docs/img/08_puntero_lecturas.png)
*Figura 8. Comportamiento del contador de direcciones interno en cada modo de lectura.*


---

## 7. Estados de operación del dispositivo

| Estado | Cuándo ocurre | Comportamiento |
|---|---|---|
| **Standby** (bajo consumo) | Tras el encendido, tras un STOP en modo lectura o al terminar un ciclo de programación | Consumo < 1 µA; espera un START |
| **Activo** | Durante una transacción válida | Atiende lectura o escritura |
| **Ciclo de escritura interno** | Después del STOP de una escritura (byte o página) | Programación autotemporizada de hasta 5 ms; ignora las entradas y no responde ACK |

---

## 8. Especificaciones eléctricas y de temporización

### 8.1 Valores máximos absolutos

| Parámetro | Valor |
|---|---|
| Temperatura de operación (industrial) | −40 °C a 85 °C |
| Temperatura de almacenamiento | −50 °C a 125 °C |
| Tensión en cualquier pin respecto a tierra | −0.3 V a V<sub>CC</sub> + 0.3 V |
| Tensión máxima | 8 V |
| Protección ESD en todos los pines | > 2000 V |

> Superar estos valores puede causar daño permanente al dispositivo.

### 8.2 Características DC

| Símbolo | Parámetro | Condición de prueba | Mín. | Típ. | Máx. | Unidad |
|---|---|---|---|---|---|---|
| V<sub>CC</sub> | Tensión de alimentación | — | 1.8 | — | 5.5 | V |
| I<sub>CC1</sub> | Corriente de lectura | V<sub>CC</sub> = 5.0 V, SCL = 100 kHz | — | 0.4 | 1.0 | mA |
| I<sub>CC2</sub> | Corriente de escritura | V<sub>CC</sub> = 5.0 V, SCL = 100 kHz | — | 2.0 | 3.0 | mA |
| I<sub>SB1</sub> | Corriente en *standby* | V<sub>CC</sub> = 1.8 V | — | 0.02 | 1.0 | µA |
| I<sub>SB2</sub> | Corriente en *standby* | V<sub>CC</sub> = 2.5 V | — | — | 1.0 | µA |
| I<sub>SB3</sub> | Corriente en *standby* | V<sub>CC</sub> = 5.0 V | — | 0.07 | 1.0 | µA |
| I<sub>IL</sub> | Corriente de fuga de entrada | V<sub>IN</sub> = V<sub>CC</sub> o V<sub>SS</sub> | — | — | 3.0 | µA |
| I<sub>LO</sub> | Corriente de fuga de salida | V<sub>IN</sub> = V<sub>CC</sub> o V<sub>SS</sub> | — | — | 3.0 | µA |
| V<sub>IL</sub> | Nivel bajo de entrada | — | −0.6 | — | V<sub>CC</sub> × 0.3 | V |
| V<sub>IH</sub> | Nivel alto de entrada | — | V<sub>CC</sub> × 0.7 | — | V<sub>CC</sub> + 0.5 | V |
| V<sub>OL2</sub> | Nivel bajo de salida | V<sub>CC</sub> = 3.0 V, I<sub>OL</sub> = 2.1 mA | — | — | 0.4 | V |
| V<sub>OL1</sub> | Nivel bajo de salida | V<sub>CC</sub> = 1.8 V, I<sub>OL</sub> = 0.15 mA | — | — | 0.4 | V |

### 8.3 Características AC

| Símbolo | Parámetro | 1.8 V (mín / máx) | 2.5 – 5.0 V (mín / máx) | Unidad |
|---|---|---|---|---|
| f<sub>SCL</sub> | Frecuencia de reloj SCL | — / 400 | — / 1000 | kHz |
| t<sub>LOW</sub> | Ancho de pulso de SCL en bajo | 1.3 / — | 0.4 / — | µs |
| t<sub>HIGH</sub> | Ancho de pulso de SCL en alto | 0.6 / — | 0.4 / — | µs |
| t<sub>I</sub> | Tiempo de supresión de ruido | — / 100 | — / 50 | ns |
| t<sub>AA</sub> | SCL en bajo a dato de salida válido | — / 0.9 | — / 0.55 | µs |
| t<sub>BUF</sub> | Bus libre antes de una nueva transmisión | 1.3 / — | 0.5 / — | µs |
| t<sub>HD.STA</sub> | Retención de START | 0.6 / — | 0.25 / — | µs |
| t<sub>SU.STA</sub> | Preparación de START | 0.6 / — | 0.25 / — | µs |
| t<sub>HD.DAT</sub> | Retención del dato de entrada | 0 / — | 0 / — | µs |
| t<sub>SU.DAT</sub> | Preparación del dato de entrada | 100 / — | 100 / — | ns |
| t<sub>R</sub> | Tiempo de subida de entrada | — / 0.3 | — / 0.3 | µs |
| t<sub>F</sub> | Tiempo de bajada de entrada | — / 300 | — / 100 | ns |
| t<sub>SU.STO</sub> | Preparación de STOP | 0.6 / — | 0.25 / — | µs |
| t<sub>DH</sub> | Retención del dato de salida | 50 / — | 50 / — | ns |
| t<sub>WR</sub> | Tiempo del ciclo de escritura | — / 5 | — / 5 | ms |

**Condiciones de medición:** R<sub>L</sub> (a V<sub>CC</sub>) = 1.3 kΩ; pulsos de entrada de 0.3·V<sub>CC</sub> a 0.7·V<sub>CC</sub>; referencia de temporización de entrada y salida en 0.5·V<sub>CC</sub>.

<img width="789" height="317" alt="image" src="https://github.com/user-attachments/assets/87c6e4db-5319-461e-8811-5ff299451e42" />

![Temporización del bus SCL y SDA](docs/img/09_bus_timing.png)
*Figura 9. Diagrama de temporización del bus SCL y SDA.*

---

## 9. Encapsulados y referencias de pedido

| Encapsulado | Rango de temperatura | V<sub>CC</sub> | Referencias (RoHS / Green) |
|---|---|---|---|
| DIP8 | −40 °C a 85 °C | 1.8 – 5.5 V | `FT24C256A-EDR-B` / `FT24C256A-EDG-B` |
| SOP8 | −40 °C a 85 °C | 1.8 – 5.5 V | `FT24C256A-ESR-B/T` / `FT24C256A-ESG-B/T` |
| MSOP8 | −40 °C a 85 °C | 1.8 – 5.5 V | `FT24C256A-EMR-B/T` / `FT24C256A-EMG-B/T` |
| TSSOP8 | −40 °C a 85 °C | 1.8 – 5.5 V | `FT24C256A-ETR-B/T` / `FT24C256A-ETG-B/T` |
| UDFN8 | −40 °C a 85 °C | 1.8 – 5.5 V | `FT24C256A-ENR-T` / `FT24C256A-ENG-T` |

*Sufijo de empaque: `B` = tubo, `T` = cinta y carrete.*



---

## Referencias

- Fremont Micro Devices, *FT24C256A – Two-Wire Serial EEPROM 256K (8-bit wide)*, DS24C256-A2, 2016.
