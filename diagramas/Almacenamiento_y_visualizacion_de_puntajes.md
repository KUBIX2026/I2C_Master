# Almacenamiento, Guardado y Recuperación de Puntuaciones en el Sistema I²C

Este documento detalla la arquitectura de memoria, los protocolos de transacción a nivel de registros y la partición hardware–software empleada para gestionar los puntajes (*High Scores*) mediante el controlador maestro $I^2C$ y una memoria EEPROM externa.

---

## 1. Mapa Físico y Jerarquía de Memoria

El almacenamiento de las puntuaciones se divide en dos niveles jerárquicos dentro del sistema embebido (SoC en FPGA):

### A. Almacenamiento No Volátil Permanente (Memoria Externa EEPROM $I^2C$)
* **Dispositivo Físico:** Memoria EEPROM externa (familia `24LCxx`, como `24LC64` o `24LC256`) conectada al bus compartido mediante los pines físicos **SDA** y **SCL** de la FPGA.
* **Direccionamiento del Esclavo:** Responde a la dirección base de 7 bits configurada por hardware (`SLAVE_ADDR = 0x50`, en binario `1010000`).
* **Organización Interna:** Los puntajes se almacenan de forma persistente en celdas de 8 bits (bytes). Cada récord ocupa un bloque consecutivo de memoria (ej. 2 o 4 bytes para puntajes de 16 o 32 bits, acompañados opcionalmente de iniciales del jugador y un byte de verificación o *checksum*).

### B. Almacenamiento Temporal Volátil (RAM del SoC y Registros del Periférico)
* **Memoria RAM del Procesador:** El firmware en C (`hwi2c.c` y aplicación principal) mantiene una variable en ejecución (ej. `uint16_t current_score`) mientras la partida está activa antes de volcarla a la EEPROM.
* **Registros del Controlador Maestro (`perip_i2c` / `i2c_master_core`):**
  * `I2C_CTRL`: Controla las señales de comando (`CMD_START`, `CMD_WRITE`, `CMD_READ`, `CMD_STOP`, `NACK_LAST`), dirección del esclavo (`SLAVE_ADDR`) y bit de operación (`RW`).
  * `I2C_STATUS`: Expone banderas de estado del bus como `BUS_HOLD` (`I2C_STATUS[1]`), `DONE` y errores de reconocimiento (`ACK_ERR`).
  * `I2C_DATA` (o registros dedicados `I2C_TXDATA` / `I2C_RXDATA`): Almacena temporalmente el byte en tránsito hacia el bus o el último byte capturado desde la EEPROM.

---

## 2. ¿Cómo se guarda el *Score*? (Secuencia de Escritura en EEPROM)

Al finalizar la partida, el firmware en C invoca al driver `hwi2c.c` para formatear el puntaje (ej. $1250_{10} \rightarrow$ `0x04` y `0xE2`) y ejecutar una transacción de escritura (*Byte Write* o *Page Write*) hacia la dirección `0x50`:

<img width="941" height="619" alt="Secuencia de escritura I2C EEPROM" src="https://github.com/user-attachments/assets/e30e214b-daa8-4b7f-8897-281087a25e0b" />

1. **Disparo `START` ($S$) y Direccionamiento:** La CPU carga en `I2C_CTRL` la dirección del esclavo (`SLAVE_ADDR = 0x50`), el bit de escritura (`RW = 0`) y activa `CMD_START = 1`. El maestro toma el bus bajando `SDA` con `SCL` en alto y recibe el pulso **ACK (`0`)** de la EEPROM en el 9.º ciclo de reloj.
2. **Envío de Dirección de Memoria Interna (*Word Address*):** Una vez el núcleo entra en `BUS_HOLD` (`I2C_STATUS[1] = 1`), el firmware escribe en el registro de datos la dirección de celda interna donde se alojará el puntaje (ej. `0x10`) y activa `CMD_WRITE = 1`, esperando `DONE = 1` y el **ACK** del esclavo.
3. **Envío de Bytes del Puntaje (*Byte Write* vs. *Page Write*):** El procesador transmite secuencialmente los bytes que componen el *Score* (byte alto seguido del byte bajo) depositándolos en el registro de transmisión (`I2C_DATA` / `I2C_TXDATA`):
   * **Modo *Byte Write*:** Escribe un byte por transacción, requiriendo reiniciar la trama con su dirección interna cada vez.
   * **Modo *Page Write*:** El maestro retiene el bus sin emitir `STOP` tras el primer dato; mientras la EEPROM responda **ACK**, escribe múltiples bytes consecutivos en una sola ráfaga (hasta el límite de página de 8 o 16 bytes según el modelo).
4. **Condición `STOP` ($P$) y Espera de Grabación ($t_{WR}$):** Al finalizar los bytes, el firmware ordena `CMD_STOP = 1` en `I2C_CTRL`, liberando el bus (`SDA` sube con `SCL` en alto). Tras emitirse el `STOP`, el software aguarda el tiempo de ciclo interno de escritura no volátil de la EEPROM ($t_{WR} \le 5\text{ ms}$).

---

## 3. ¿Cómo se recupera el *Score* para mostrarlo en pantalla?

Para desplegar la tabla de mejores puntajes (*High Scores*) en la interfaz gráfica (controlador VGA o display), el procesador ejecuta una **Transacción Combinada con `Repeated START` ($Sr$)**:

<img width="914" height="565" alt="Secuencia de lectura I2C EEPROM" src="https://github.com/user-attachments/assets/2a257fa0-b007-4cfc-ab24-818758ddbf05" />

1. **Fase de Apuntamiento (*Dummy Write*):** El maestro emite `START`, direcciona la EEPROM (`0x50`) en modo escritura (`RW = 0`) y envía el byte de dirección interna donde inicia el puntaje guardado, cargando así el puntero de direcciones del chip sin modificar su contenido.
2. **Cambio de Modo (`Repeated START` - $Sr$):** Sin liberar el bus (`BUS_HOLD = 1`), el maestro activa `CMD_START = 1` con `RW = 1` (Lectura) para generar un `Repeated START` y reenviar la dirección `0x50`. A partir de aquí puede ejecutar una lectura aleatoria (1 byte) o secuencial (múltiples bytes aprovechando el autoincremento interno de la EEPROM).
3. **Lectura de Datos y *Master NACK*:** La EEPROM toma control de `SDA` y envía los bytes almacenados. Por cada byte a leer, el firmware activa `CMD_READ = 1` y el hardware reconstruye el dato en `I2C_DATA[7:0]` / `I2C_RXDATA`. Para el último byte solicitado, el firmware activa `NACK_LAST = 1` para indicar el fin de la lectura y finalmente emite `CMD_STOP = 1`.
4. **Reconstrucción y Despliegue en Pantalla:** La CPU recombina los bytes leídos (ej. `(byte_alto << 8) | byte_bajo`), convierte el entero a caracteres ASCII o patrones gráficos y los envía al controlador de video del SoC para renderizarlos en pantalla.

---

## 4. Flujo de Datos del Sistema

```text
[ Fin de Partida / Récord ]
       │
       ▼
[ Procesador (SoC) ] ──(Escribe registros: CTRL, ADDR, DATA)──► [ Periférico I2C_Master ]
                                                                       │
                                                              (Protocolo I²C / SDA-SCL)
                                                                       ▼
                                                       [ Memoria EEPROM Externa (0x50) ]
                                                                       │
                                                           (Lectura vía Repeated START)
                                                                       ▼
[ Pantalla / Display ] ◄──(Recombinación de bytes leídos)────── [ Periférico I2C_Master ]


